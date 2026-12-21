import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:nominatim_geocoding/nominatim_geocoding.dart';

import 'storage_service.dart';
import '../core/location/country_names.dart';
import '../core/location/location_defaults.dart';
import '../core/location/place_clock.dart';
import '../core/location/timezone_resolver.dart';
import '../core/perf/startup_timeline.dart';

/// Location data model
class LocationData {
  final double latitude;
  final double longitude;
  final String? cityName;
  final DateTime timestamp;

  /// Height above mean sea level in metres, when known.
  ///
  /// A GPS fix supplies the platform's reported altitude (WGS84 ellipsoidal).
  /// Manually picked places leave this null until an elevation lookup exists.
  /// Consumers must treat null as 0 m, and Phase 1 must normalize ellipsoidal
  /// to orthometric height before passing it to `swe_set_topo`.
  final double? altitudeMeters;

  /// IANA zone identifier persisted for this place, e.g. `Asia/Kolkata`.
  ///
  /// Resolved from the coordinates when the place is set (see
  /// [resolvePlaceTimezone]); null means it has not been resolved yet and
  /// callers fall back to the device zone.
  final String? timezoneId;

  const LocationData({
    required this.latitude,
    required this.longitude,
    this.cityName,
    required this.timestamp,
    this.altitudeMeters,
    this.timezoneId,
  });

  /// Default location (Delhi, India) when location is not available
  static LocationData get defaultLocation => LocationData(
    latitude: kDefaultLatitude,
    longitude: kDefaultLongitude,
    cityName: 'Delhi',
    timestamp: DateTime.now(),
    altitudeMeters: kDefaultAltitudeMeters,
    timezoneId: kDefaultTimezoneId,
  );

  @override
  String toString() =>
      'LocationData($latitude, $longitude, $cityName, $timestamp, '
      'altitude: $altitudeMeters, tz: $timezoneId)';
}

/// Why a place lookup produced no results. Lets the UI say something true
/// instead of rendering an empty list for a request that actually failed.
enum PlaceSearchError {
  /// Device offline, or the request timed out.
  offline,

  /// Nominatim throttled the client (HTTP 429).
  rateLimited,

  /// Nominatim returned a non-success status (5xx, 403, ...).
  server,

  /// Unexpected payload, or a platform failure we did not classify.
  unknown,
}

/// Result of [LocationService.searchPlaces].
///
/// Sealed so callers must handle the failure variant.
sealed class PlaceSearchOutcome {
  const PlaceSearchOutcome();
}

/// Lookup succeeded; [results] may still be empty (a genuine "no match").
final class PlaceSearchSuccess extends PlaceSearchOutcome {
  const PlaceSearchSuccess(this.results);

  final List<PlaceSearchResult> results;
}

/// Lookup failed before producing a usable answer.
final class PlaceSearchFailure extends PlaceSearchOutcome {
  const PlaceSearchFailure(this.error);

  final PlaceSearchError error;
}

/// A place returned by a forward-geocoding (text) search.
class PlaceSearchResult {
  const PlaceSearchResult({
    required this.latitude,
    required this.longitude,
    required this.displayName,
  });

  final double latitude;
  final double longitude;

  /// Human-readable label, e.g. "Connaught Place, New Delhi, India".
  final String displayName;

  /// Parses one Nominatim `/search` row. Returns null for malformed rows or
  /// out-of-range coordinates so a single bad entry cannot break the list.
  static PlaceSearchResult? fromNominatim(Map<String, dynamic> json) {
    final lat = double.tryParse(json['lat']?.toString() ?? '');
    final lon = double.tryParse(json['lon']?.toString() ?? '');
    if (lat == null || lon == null) return null;
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;

    final displayName = (json['display_name'] as String?)?.trim();
    if (displayName == null || displayName.isEmpty) return null;

    return PlaceSearchResult(
      latitude: lat,
      longitude: lon,
      displayName: displayName,
    );
  }
}

/// Offline city entry for reverse-geocoding fallback (no network needed).
class _OfflineCity {
  _OfflineCity({
    required this.city,
    required this.admin,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.rank,
  }) : cityLower = city.toLowerCase(),
       adminLower = admin.toLowerCase();

  final String city;
  final String admin;
  final String country;
  final double latitude;
  final double longitude;
  final String cityLower;
  final String adminLower;

  /// Compact importance tier shipped instead of population data:
  /// 5 = national capital, 4 = first-order seat or major city,
  /// 3 = second-order seat or large city, 2 = town / third-order seat,
  /// 1 = small town, 0 = other qualifying settlement.
  final int rank;

  factory _OfflineCity.fromJson(Map<String, dynamic> json) {
    return _OfflineCity(
      city: json['city'] as String,
      admin: (json['admin'] as String?) ?? '',
      country: (json['country'] as String?) ?? 'IN',
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lng'] as num).toDouble(),
      rank: ((json['rank'] as num?)?.toInt() ?? 0).clamp(0, 5).toInt(),
    );
  }
}

/// Top-level isolate decoder for `assets/data/cities.json.gz`.
List<_OfflineCity> _decodeOfflineCities(Uint8List gzippedBytes) {
  final jsonBytes = gzip.decode(gzippedBytes);
  final decoded = jsonDecode(utf8.decode(jsonBytes)) as List<dynamic>;
  final cities = <_OfflineCity>[];
  for (final entry in decoded) {
    try {
      if (entry is Map<String, dynamic>) {
        final city = _OfflineCity.fromJson(entry);
        if (city.city.isNotEmpty) {
          cities.add(city);
        }
      }
    } catch (_) {
      // Skip malformed entries.
      continue;
    }
  }
  return cities;
}

/// Online reverse geocode seam: returns a place name for coordinates, or
/// null. Production uses Nominatim; tests inject a counting fake so no real
/// network call is needed to prove the offline-first/gating behaviour.
typedef OnlineReverseGeocoder = Future<String?> Function(
  double latitude,
  double longitude,
);

/// FOSS-compatible location service
/// Uses native Android LocationManager (not Google Play Services)
/// Place naming uses the bundled offline city index by default (no network).
/// When the user opts in to online place lookup, OpenStreetMap Nominatim is
/// tried first and the bundled offline city index is used as a fallback.
class LocationService {
  /// [httpClient] is for tests: production callers use the default lazily
  /// created client (see [_httpClient]). An injected client is owned by the
  /// caller and is never closed by [dispose].
  ///
  /// [onlineReverseGeocoder] is likewise a test seam for the Nominatim
  /// reverse-geocode call (see [OnlineReverseGeocoder]).
  ///
  /// [now] is a test seam for the manual-refresh reuse window.
  LocationService({
    http.Client? httpClient,
    this._onlineReverseGeocoder,
    DateTime Function()? now,
  }) : _injectedHttpClient = httpClient,
       _ownsHttpClient = httpClient == null,
       _now = now ?? DateTime.now;

  static const String _keyFirstLaunch = 'first_launch';
  static const String _keyLocationEnabled = 'location_enabled';
  static const String _keyOnlineLookupEnabled = 'online_place_lookup_enabled';
  static const String _keyCachedCity = 'cached_city';
  static const String _keyCachedCityVersion = 'cached_city_index_version';
  static const String _keyCachedLat = 'cached_lat';
  static const String _keyCachedLng = 'cached_lng';
  static const String _keyCachedAtMs = 'cached_at_ms';
  static const String _keyCachedAltitude = 'cached_altitude';
  static const String _keyCachedTimezone = 'cached_timezone';
  static const String _keyCachedTimezoneSource = 'cached_timezone_source';
  static const String _keyLastBackgroundAtMs = 'last_background_at_ms';
  // Home location keys
  static const String _keyHomeLat = 'home_lat';
  static const String _keyHomeLng = 'home_lng';
  static const String _keyHomeAddress = 'home_address';
  static const String _keyHomeAddressVersion = 'home_address_index_version';
  static const String _keyHomeAltitude = 'home_altitude';
  static const String _keyHomeTimezone = 'home_timezone';
  static const String _keyHomeTimezoneSource = 'home_timezone_source';

  /// Bumped whenever the bundled city index changes in a way that alters
  /// offline labels, so labels persisted by older datasets are re-resolved.
  static const int _offlineCityIndexVersion = 2;

  /// Contactable User-Agent required by the OSM Nominatim usage policy.
  /// Names the app and gives a contact point instead of a library default.
  static const String _nominatimUserAgent =
      'Tithi (app.tithi.pro; +https://tithiapp.netlify.app)';

  /// Nominatim rejects queries shorter than 3 characters; the picker gates on
  /// this too so no request is sent for a stray keystroke.
  static const int minSearchQueryLength = 3;

  /// Nominatim's usage policy: absolute maximum of 1 request per second.
  static const Duration _minSearchInterval = Duration(seconds: 1);

  /// Upper bound on a single place lookup.
  static const Duration _searchTimeout = Duration(seconds: 8);

  Box? _box;
  bool _isInitialized = false;
  List<_OfflineCity> _offlineCities = [];

  final http.Client? _injectedHttpClient;
  final OnlineReverseGeocoder? _onlineReverseGeocoder;
  final bool _ownsHttpClient;
  final DateTime Function() _now;
  http.Client? _ownedHttpClient;

  /// User opt-in for any place-service network use (Nominatim reverse
  /// geocode/search, OSM tiles are gated at the picker via the provider
  /// reading this same state). Loaded from the box in [init]; defaults to
  /// false so a fresh install never touches the network for places.
  bool _onlineLookupEnabled = false;

  /// Whether [NominatimGeocoding.init] has run for this instance. Deferred
  /// until the user opts in, so init() with the toggle off stays offline.
  bool _nominatimInitialized = false;

  /// Shared client so repeated searches reuse the keep-alive connection
  /// instead of paying a fresh TLS handshake per keystroke. Recreated after
  /// [dispose] so a late search cannot use a closed client.
  http.Client get _httpClient =>
      _injectedHttpClient ?? (_ownedHttpClient ??= http.Client());

  /// Start of the most recent Nominatim request, for [_respectNominatimRateLimit].
  DateTime? _lastSearchRequestAt;

  // In-memory cache for request deduplication and short-term caching
  Future<LocationData?>? _pendingLocationRequest;
  int _pendingGeneration = -1;
  LocationData? _memoryCachedLocation;
  DateTime? _lastFetchTime;
  int _memoryCacheGeneration = -1;

  /// Last successful forced refresh and the in-flight one, so a second pull
  /// right after the first reuses or joins it instead of starting another
  /// cold GPS fix. Cleared whenever the lookup rules or place cache change.
  Future<LocationData?>? _pendingManualRefresh;
  LocationData? _lastForcedFix;
  DateTime? _lastForcedFixAt;

  /// Generation whose resolution rules produced the persisted cache. Bumped
  /// whenever a lookup-affecting setting changes so the stale warm cache is
  /// bypassed and re-resolved with the new rules.
  int _lookupGeneration = 0;
  int _warmCacheGeneration = 0;
  int _homeLabelGeneration = -1;
  Future<LocationData?>? _pendingHomeLabelRequest;
  int _pendingHomeLabelGeneration = -1;
  static const Duration _cacheDuration = Duration(seconds: 10);
  static const Duration _manualRefreshReuseWindow = Duration(seconds: 15);
  static const Duration _backgroundRefreshThreshold = Duration(minutes: 15);

  /// Last fix written to storage, loaded once by [init].
  ///
  /// Kept separate from [_memoryCachedLocation] so the "fresh fix" paths keep
  /// their meaning: this is the place the previous session ended on, and it is
  /// what lets a cold start paint before GPS (and the geocoder) answer.
  LocationData? _persistedLocation;

  Future<void>? _initFuture;
  Future<void>? _offlineCitiesLoad;

  /// Full initialization: fast bootstrap plus the bundled city index.
  ///
  /// Kept for tests, background isolates and callers that need offline place
  /// naming immediately. The UI startup path uses [initFast] and lets the
  /// index load lazily on the first reverse geocode/search.
  Future<void> init() async {
    await initFast();
    await loadOfflineCities();
  }

  /// Fast bootstrap: Hive, settings, cached place and timezone metadata.
  ///
  /// Deliberately does **not** decode `assets/data/cities.json.gz`: that is a
  /// multi-megabyte isolate decode and used to hold the splash screen open on
  /// every launch. [getCityName] and [searchPlaces] call
  /// [loadOfflineCities] when they actually need the index.
  Future<void> initFast() {
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initFast();
    _initFuture = future;
    return future;
  }

  Future<void> _initFast() async {
    if (_isInitialized) return;

    try {
      // Initialize Hive box for settings persistence
      _box = await StorageService().openLocationSettingsBox();

      _onlineLookupEnabled =
          _box?.get(_keyOnlineLookupEnabled, defaultValue: false) == true;

      // Initialize Nominatim geocoding with cache — only when the user has
      // opted in to online lookup. With the toggle off (the default) the
      // service stays entirely offline: the bundled index below answers
      // place naming, and [_ensureNominatimInit] runs lazily if the user
      // enables the toggle mid-session.
      if (_onlineLookupEnabled) {
        await _ensureNominatimInit();
      }

      // Phase 0 migration: older boxes have coordinates but no zone. Resolve
      // and persist it once so locations become self-describing.
      await _backfillPlaceMetadata();

      // Seed the synchronous snapshot the first frame reads. Reading the box
      // is cheap and already warm here; without this, a launch with location
      // enabled answers null until a GPS fix + reverse geocode complete, and
      // every home card waits behind them (see resolvedCoordinatesProvider).
      try {
        _persistedLocation = await _getCachedLocation();
      } catch (error) {
        // A corrupt cache must not fail location init: the next fix rewrites it.
        debugPrint('Cached place unreadable ($error); starting without it.');
        _persistedLocation = null;
      }
      // Labels written by an older bundled city index must be re-resolved
      // instead of being served from the warm cache after an app update.
      if (_persistedLocation != null &&
          _box?.get(_keyCachedCityVersion) != _offlineCityIndexVersion) {
        _warmCacheGeneration = -1;
      }
      if (_box?.get(_keyHomeAddressVersion) == _offlineCityIndexVersion) {
        _homeLabelGeneration = _lookupGeneration;
      }
      StartupTimeline.mark('place-seeded', {
        'saved': _persistedLocation != null,
      });

      _isInitialized = true;

      if (kDebugMode) {
        print('LocationService initialized');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing LocationService: $e');
      }
      rethrow;
    }
  }

  /// Loads the bundled city index once, on first use.
  ///
  /// Safe to call repeatedly: concurrent callers share the same future, and a
  /// failed load leaves the index empty so place naming falls back to cached
  /// labels instead of failing startup.
  Future<void> loadOfflineCities() =>
      _offlineCitiesLoad ??= _loadOfflineCities();

  /// Check if this is the first app launch
  Future<bool> isFirstLaunch() async {
    _ensureInitialized();
    final isFirst = _box?.get(_keyFirstLaunch, defaultValue: true) ?? true;
    return isFirst;
  }

  /// Mark first launch as complete
  Future<void> markFirstLaunchComplete() async {
    _ensureInitialized();
    await _box?.put(_keyFirstLaunch, false);
  }

  /// Check if user has enabled location in app
  Future<bool> isLocationEnabled() async {
    _ensureInitialized();
    return _box?.get(_keyLocationEnabled, defaultValue: false) ?? false;
  }

  /// True once [init] completed; guards synchronous reads used by providers.
  bool get isInitialized => _isInitialized;

  /// Clock the app should use for "today" and reminder wall times.
  ///
  /// Live location -> device clock (the user is where the panchang is).
  /// A place picked on the map -> that place's clock. No location and no home
  /// -> the default place's clock (Delhi), matching the panchang already shown.
  /// Before [init] the device clock is the only safe answer.
  PlaceClock get placeClock {
    if (!_isInitialized) return kDeviceClock;
    final enabled =
        _box?.get(_keyLocationEnabled, defaultValue: false) as bool? ?? false;
    return resolvePlaceClock(
      locationEnabled: enabled,
      homeTimezoneId: _box?.get(_keyHomeTimezone) as String?,
    );
  }

  /// Save user's location preference
  Future<void> setLocationEnabled(bool enabled) async {
    _ensureInitialized();
    await _box?.put(_keyLocationEnabled, enabled);
    _invalidatePlaceCache();
  }

  /// Drops both memory and persisted-warm cache validity after a setting that
  /// changes how the place label is resolved (auto location on/off, online
  /// lookup on/off). In-flight requests keep their own generation and cannot
  /// overwrite the refreshed cache.
  void _invalidatePlaceCache() {
    _lookupGeneration++;
    _memoryCachedLocation = null;
    _lastFetchTime = null;
    _memoryCacheGeneration = -1;
    _pendingLocationRequest = null;
    _pendingGeneration = -1;
    _lastForcedFix = null;
    _lastForcedFixAt = null;
    _pendingHomeLabelRequest = null;
    _pendingHomeLabelGeneration = -1;
  }

  /// Whether the user opted in to online place lookup (Nominatim reverse
  /// geocoding and forward search; the picker gates OSM tiles on the same
  /// choice via `onlinePlaceLookupEnabledProvider`).
  ///
  /// Synchronous and safe before [init] (false), which is the privacy-safe
  /// default: no opt-in, no place-service network calls. [init] loads the
  /// persisted value; [setOnlinePlaceLookupEnabled] updates it immediately
  /// and persists when the box is open.
  bool get onlinePlaceLookupEnabled => _onlineLookupEnabled;

  /// Persists the online-lookup opt-in. Unlike most setters this does not
  /// require [init] first: settings and tests may set it before the box is
  /// open, in which case only the in-memory state changes (the next [init]
  /// would reload the persisted default, so production callers set it
  /// after init via the settings UI).
  Future<void> setOnlinePlaceLookupEnabled(bool enabled) async {
    _onlineLookupEnabled = enabled;
    await _box?.put(_keyOnlineLookupEnabled, enabled);
    _invalidatePlaceCache();
  }

  /// Runs [NominatimGeocoding.init] at most once per instance, lazily, so
  /// enabling the toggle mid-session works without an app restart.
  Future<void> _ensureNominatimInit() async {
    if (_nominatimInitialized) return;
    await NominatimGeocoding.init(reqCacheNum: 50);
    _nominatimInitialized = true;
  }

  /// Check location permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permission from user
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Check if location services are enabled on device
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Get current location with city name
  /// Uses forceLocationManager: true for FOSS compatibility (no Google Play Services)
  Future<LocationData?> getCurrentLocation() => _resolveLocation(force: false);

  /// Forces a fresh device fix for an explicit user refresh (pull-to-refresh).
  ///
  /// Supersedes any in-flight background fetch, then skips the 10 s memory
  /// cache, the 15 min warm-cache window and the OS last-known position: that
  /// cached place is exactly what the user is trying to replace. A second pull
  /// within [_manualRefreshReuseWindow] reuses the just-obtained fix (or joins
  /// the one still in flight), so a quick double pull does not pay for another
  /// cold GPS acquisition. Returns null when no fresh fix could be obtained;
  /// the persisted place stays in effect so callers can keep showing it.
  Future<LocationData?> refreshCurrentLocation() {
    _ensureInitialized();

    final pending = _pendingManualRefresh;
    if (pending != null) return pending;

    final recent = _lastForcedFix;
    final recentAt = _lastForcedFixAt;
    if (recent != null &&
        recentAt != null &&
        _now().difference(recentAt) < _manualRefreshReuseWindow) {
      if (kDebugMode) {
        print('Reusing fresh forced location fix');
      }
      return Future.value(recent);
    }

    // A new generation makes a slow background/launch fetch discard its
    // result instead of overwriting the user's explicit refresh.
    _invalidatePlaceCache();
    final request = _resolveLocation(force: true);
    late final Future<LocationData?> tracked;
    tracked = request.whenComplete(() {
      if (identical(_pendingManualRefresh, tracked)) {
        _pendingManualRefresh = null;
      }
    });
    _pendingManualRefresh = tracked;
    return tracked;
  }

  Future<LocationData?> _resolveLocation({required bool force}) async {
    _ensureInitialized();

    while (true) {
      final generation = _lookupGeneration;

      if (!force) {
        // Check short-term memory cache (deduplication) for the current rules.
        if (_memoryCacheGeneration == generation &&
            _memoryCachedLocation != null &&
            _lastFetchTime != null &&
            DateTime.now().difference(_lastFetchTime!) < _cacheDuration) {
          if (kDebugMode) {
            print(
              'Returning memory cached location (valid for ${_cacheDuration.inSeconds}s)',
            );
          }
          return _memoryCachedLocation;
        }

        // Join a pending request only when it was started under the same
        // lookup settings. A toggle while a fetch is in flight starts a fresh
        // request instead of returning the stale city label.
        final pending = _pendingLocationRequest;
        if (pending != null && _pendingGeneration == generation) {
          if (kDebugMode) {
            print('Joining pending location request');
          }
          return pending;
        }

        // Warm-cache strategy: use the persisted place immediately only if it
        // was not invalidated by a lookup-setting toggle and the app has not
        // been backgrounded for longer than threshold.
        if (_warmCacheGeneration == generation) {
          final cachedLocation = await _getCachedLocation();
          if (_lookupGeneration != generation) continue;
          if (cachedLocation != null &&
              !await _shouldRefreshAfterBackground()) {
            if (_lookupGeneration != generation) continue;
            if (kDebugMode) {
              print(
                'Returning persisted warm cache (background <= ${_backgroundRefreshThreshold.inMinutes}m)',
              );
            }
            _memoryCachedLocation = cachedLocation;
            _memoryCacheGeneration = generation;
            _lastFetchTime = DateTime.now();
            _persistedLocation = cachedLocation;
            return cachedLocation;
          }
          if (_lookupGeneration != generation) continue;
        }
      }

      // Create a fresh request tagged with the current generation.
      final request = _fetchLocation(generation, force: force);
      _pendingLocationRequest = request;
      _pendingGeneration = generation;
      try {
        final result = await request;
        // A toggle (or a manual refresh) while this fetch was in flight
        // invalidates its label: loop again so the caller gets a result
        // resolved under the new state.
        if (_lookupGeneration != generation) continue;
        if (result != null) {
          _memoryCachedLocation = result;
          _memoryCacheGeneration = generation;
          _lastFetchTime = _now();
          _persistedLocation = result;
          if (force) {
            _lastForcedFix = result;
            _lastForcedFixAt = _now();
          }
        }
        return result;
      } finally {
        if (identical(_pendingLocationRequest, request)) {
          _pendingLocationRequest = null;
          _pendingGeneration = -1;
        }
      }
    }
  }

  Future<LocationData?> _fetchLocation(
    int generation, {
    bool force = false,
  }) async {
    // An explicit refresh reports "unavailable" rather than handing back the
    // same persisted place the user wanted to replace.
    Future<LocationData?> fallback() async =>
        force ? null : _cachedPlaceForGeneration(generation);

    try {
      // Check if location services are enabled
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (kDebugMode) {
          print('Location services are disabled');
        }
        return await fallback();
      }

      // Check permission
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // SMELL-7: Do NOT auto-request permission here. Permission requests
        // should only originate from explicit user actions in the UI.
        // Return cached location instead so background refreshes don't
        // unexpectedly pop a system dialog.
        if (kDebugMode) {
          print('Location permission denied – skipping auto-request');
        }
        return await fallback();
      }

      if (permission == LocationPermission.deniedForever) {
        if (kDebugMode) {
          print('Location permission permanently denied');
        }
        return await fallback();
      }

      // Try to get last known position first (faster), except for an explicit
      // refresh: the OS cache may be the stale place the user is replacing.
      Position? position;
      if (!force) {
        position = await Geolocator.getLastKnownPosition();
      }

      // If no last known position, get current position.
      // Android uses LocationManager (FOSS), with a fused fallback. Manual
      // refresh fails fast instead of holding the pull indicator up to 50 s.
      position ??= await getCurrentPositionWithFallback(
        fossTimeout: force
            ? const Duration(seconds: 5)
            : const Duration(seconds: 30),
        fusedTimeout: force
            ? const Duration(seconds: 5)
            : const Duration(seconds: 20),
      );

      // Get city name via reverse geocoding (online-first when the user has
      // opted in, otherwise offline-only — see getCityName).
      var cityName = await getCityName(position.latitude, position.longitude);
      // Preserve last known label when both lookups fail.
      cityName ??= (await _getCachedLocation())?.cityName;

      // The platform reports ellipsoidal altitude in metres. The field is
      // non-nullable, so a device without an altitude component reports 0;
      // Phase 1 validates against SEI_ECL_GEOALT_MIN..MAX.
      final double altitudeMeters = position.altitude;
      final timezone = await resolvePlaceTimezone(
        position.latitude,
        position.longitude,
      );

      // Cache the location only if settings did not change while this fetch
      // was in flight.
      final result = LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        cityName: cityName,
        timestamp: DateTime.now(),
        altitudeMeters: altitudeMeters,
        timezoneId: timezone.id,
      );
      if (_lookupGeneration == generation) {
        await _cacheLocation(
          position.latitude,
          position.longitude,
          cityName,
          altitudeMeters: altitudeMeters,
          timezone: timezone,
        );
        // The toggle may have landed while the cache write was awaiting.
        if (_lookupGeneration == generation) {
          _warmCacheGeneration = generation;
          _persistedLocation = result;
        }
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting location: $e');
      }
      return await fallback();
    }
  }

  /// Returns the persisted place as a fallback when no fresh fix is available.
  ///
  /// If the lookup rules changed since that place was cached (online lookup
  /// toggled, auto location re-enabled), re-resolves its label from the same
  /// coordinates so city labelling still reflects the current settings even
  /// when GPS cannot provide a new fix.
  Future<LocationData?> _cachedPlaceForGeneration(int generation) async {
    final cached = await _getCachedLocation();
    if (cached == null || _warmCacheGeneration == generation) return cached;

    final label = await getCityName(cached.latitude, cached.longitude);
    if (_lookupGeneration != generation) return cached;
    _warmCacheGeneration = generation;
    if (label == null || label.isEmpty) return cached;

    await _box?.put(_keyCachedCityVersion, _offlineCityIndexVersion);
    if (label == cached.cityName) {
      _persistedLocation = cached;
      return cached;
    }

    await _box?.put(_keyCachedCity, label);
    final updated = LocationData(
      latitude: cached.latitude,
      longitude: cached.longitude,
      cityName: label,
      timestamp: cached.timestamp,
      altitudeMeters: cached.altitudeMeters,
      timezoneId: cached.timezoneId,
    );
    _persistedLocation = updated;
    return updated;
  }

  /// Resolves the current position, preferring the FOSS LocationManager
  /// (no Google Play Services) and falling back to the fused provider only
  /// when the GPS fix times out (indoors, emulators without mock location).
  ///
  /// The fallback keeps the FOSS-first behavior: outdoors/de-googled flows
  /// are unchanged, and where Play Services is absent the fused call throws
  /// immediately, degrading to the same cached fallback as before.
  ///
  /// This *forces a new fix*, so both attempts can time out — callers acting
  /// on a user tap should prefer [tryResolvePosition], which returns the OS's
  /// last known position without waiting for a fix at all.
  ///
  /// [fossTimeout] / [fusedTimeout] are overridable so interactive callers
  /// can fail fast instead of holding the UI for the full 30s + 20s.
  Future<Position> getCurrentPositionWithFallback({
    Duration fossTimeout = const Duration(seconds: 30),
    Duration fusedTimeout = const Duration(seconds: 20),
  }) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.medium,
          forceLocationManager: true, // FOSS: Use native LocationManager
          timeLimit: fossTimeout,
        ),
      );
    } on TimeoutException {
      if (kDebugMode) {
        print('GPS fix timed out, falling back to fused provider');
      }
      // forceLocationManager defaults to false: fused provider
      // (WiFi/cell), which fixes indoors where GPS cannot.
      return Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: fusedTimeout,
        ),
      );
    }
  }

  /// Best-effort one-shot position for interactive UI actions (e.g. the home
  /// location picker's "my location" button).
  ///
  /// Ordering mirrors [_fetchLocation]: the OS's **last known position**
  /// first, then a fresh fix. The last known position is served from the
  /// platform cache, so it returns instantly and needs no GPS fix — which is
  /// the whole point: on a stationary/indoor device a forced fix can burn the
  /// full timeout and still fail (see [getCurrentPositionWithFallback]).
  ///
  /// Never throws. Returns null when nothing resolves, so callers can show a
  /// single honest "could not get your location" state instead of an
  /// exception from deep inside a tap handler.
  Future<Position?> tryResolvePosition({
    Duration fossTimeout = const Duration(seconds: 10),
    Duration fusedTimeout = const Duration(seconds: 10),
  }) async {
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
    } catch (e) {
      if (kDebugMode) {
        print('Last known position unavailable: $e');
      }
    }

    try {
      return await getCurrentPositionWithFallback(
        fossTimeout: fossTimeout,
        fusedTimeout: fusedTimeout,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Could not resolve current position: $e');
      }
      return null;
    }
  }

  /// Dispose services.
  ///
  /// Closes the owned HTTP client so its keep-alive sockets and connection
  /// pool are released rather than being held for the app's lifetime. Callers
  /// that injected a client keep ownership of it.
  Future<void> dispose() async {
    if (_box != null && _box!.isOpen) {
      await _box!.close();
    }
    if (_ownsHttpClient) {
      _ownedHttpClient?.close();
      _ownedHttpClient = null;
    }
    _isInitialized = false;
    _initFuture = null;
    _nominatimInitialized = false;
  }

  /// Reverse geocode coordinates to a city name.
  ///
  /// Privacy-safe by default: with online place lookup off, only the bundled
  /// offline city index is consulted (never touches the network). When the
  /// user opts in to online place lookup, OpenStreetMap Nominatim is tried
  /// first so the user gets accurate locality labels, and the bundled offline
  /// city index acts as a fallback if online lookup fails or is unreachable.
  /// Callers keep their previous label when both return null.
  Future<String?> getCityName(double latitude, double longitude) async {
    // 1. Online reverse geocode when the user has opted in.
    if (_onlineLookupEnabled) {
      try {
        final city = await _onlineReverseGeocode(latitude, longitude);
        if (city != null && city.isNotEmpty) {
          if (kDebugMode) {
            print('Reverse geocoded: $latitude, $longitude -> $city');
          }
          return city;
        }
      } catch (e) {
        if (kDebugMode) {
          print('Online reverse geocoding unavailable: $e');
        }
      }
    }

    // 2. Offline bundled index (default when offline lookup only, or fallback
    // when online lookup fails/is unreachable). The index is decoded lazily so
    // app startup does not wait for it.
    if (_isInitialized) await loadOfflineCities();
    try {
      final offline = findNearestOfflineCity(latitude, longitude);
      if (offline != null && offline.isNotEmpty) {
        if (kDebugMode) {
          print('Offline reverse geocoded: $latitude, $longitude -> $offline');
        }
        return offline;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Offline reverse geocoding unavailable: $e');
      }
    }

    return null;
  }

  /// The Nominatim reverse-geocode call (or its test seam). Lazily
  /// initializes the geocoder so mid-session opt-in works.
  Future<String?> _onlineReverseGeocode(
    double latitude,
    double longitude,
  ) async {
    final override = _onlineReverseGeocoder;
    if (override != null) return override(latitude, longitude);

    await _ensureNominatimInit();
    final geocoding = await NominatimGeocoding.to
        .reverseGeoCoding(Coordinate(latitude: latitude, longitude: longitude))
        .timeout(const Duration(seconds: 5));

    // Prefer the most specific locality the address offers.
    final address = geocoding.address;
    for (final value in [
      address.city,
      address.district,
      address.suburb,
      address.state,
    ]) {
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  /// Forward geocode free-text [query] into place candidates via the
  /// OpenStreetMap Nominatim `/search` endpoint — but only when the user
  /// opted in to online place lookup. With the toggle off (default) the
  /// bundled city index is searched instead and no request is sent.
  ///
  /// Never throws: transport, status and payload failures come back as a
  /// [PlaceSearchFailure] so the caller can show an honest state (and offer a
  /// retry) rather than pretending the search merely matched nothing.
  ///
  /// Callers should debounce input; this method additionally enforces
  /// Nominatim's "at most 1 request/second" policy itself, because exceeding
  /// it gets the client IP blocked, which would take search down entirely.
  Future<PlaceSearchOutcome> searchPlaces(
    String query, {
    int limit = 6,
    String? languageCode,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < minSearchQueryLength) {
      return const PlaceSearchSuccess([]);
    }

    // Online lookup is opt-in (off by default): while disabled, search the
    // bundled city index instead and send nothing anywhere.
    if (!_onlineLookupEnabled) {
      if (_isInitialized) await loadOfflineCities();
      return PlaceSearchSuccess(_searchOfflineCities(trimmed, limit));
    }

    await _respectNominatimRateLimit();

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'limit': '$limit',
        'addressdetails': '1',
        if (languageCode != null && languageCode.isNotEmpty)
          'accept-language': languageCode,
      });

      final client = _httpClient;
      // Stamp the attempt (not the response) so the rate-limit window tracks
      // request starts, as the policy specifies.
      _lastSearchRequestAt = DateTime.now();
      final response = await client
          .get(uri, headers: {'User-Agent': _nominatimUserAgent})
          .timeout(_searchTimeout);

      if (response.statusCode == 429) {
        if (kDebugMode) {
          print('Place search throttled (HTTP 429)');
        }
        return await _offlineSearchOrFailure(
          trimmed,
          limit,
          const PlaceSearchFailure(PlaceSearchError.rateLimited),
        );
      }
      if (response.statusCode != 200) {
        if (kDebugMode) {
          print('Place search failed with status ${response.statusCode}');
        }
        return await _offlineSearchOrFailure(
          trimmed,
          limit,
          const PlaceSearchFailure(PlaceSearchError.server),
        );
      }

      // Decode the bytes ourselves: `Response.body` falls back to latin1 when
      // the response omits a charset, which mangles Indic place names.
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        return await _offlineSearchOrFailure(
          trimmed,
          limit,
          const PlaceSearchFailure(PlaceSearchError.unknown),
        );
      }

      final results = <PlaceSearchResult>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final place = PlaceSearchResult.fromNominatim(entry);
          if (place != null) results.add(place);
        }
      }
      return PlaceSearchSuccess(results);
    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('Place search timed out: $e');
      }
      return await _offlineSearchOrFailure(
        trimmed,
        limit,
        const PlaceSearchFailure(PlaceSearchError.offline),
      );
    } on http.ClientException catch (e) {
      // Covers socket failures, DNS errors and connection resets
      // (`package:http` wraps SocketException here).
      if (kDebugMode) {
        print('Place search network error: $e');
      }
      return await _offlineSearchOrFailure(
        trimmed,
        limit,
        const PlaceSearchFailure(PlaceSearchError.offline),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error searching places: $e');
      }
      return await _offlineSearchOrFailure(
        trimmed,
        limit,
        const PlaceSearchFailure(PlaceSearchError.unknown),
      );
    }
  }

  /// Uses the bundled index when an online search fails and it has matches.
  ///
  /// The settings copy promises the offline index as a fallback, so a
  /// transport/server failure must not hide places the app can still find
  /// locally. An empty offline result keeps the honest failure state.
  Future<PlaceSearchOutcome> _offlineSearchOrFailure(
    String query,
    int limit,
    PlaceSearchFailure failure,
  ) async {
    // Before init there is no offline index to fall back to; keep the honest
    // failure state (and the existing pre-init search contract).
    if (!_isInitialized) return failure;
    await loadOfflineCities();
    final offline = _searchOfflineCities(query, limit);
    return offline.isEmpty ? failure : PlaceSearchSuccess(offline);
  }

  /// Forward search over the bundled city index (the no-network path).
  ///
  /// Exact and prefix matches rank above substring matches, then the place's
  /// importance tier breaks ties — the same larger-city-first preference as
  /// [findNearestOfflineCity]. Display names mirror Nominatim's
  /// "City, Admin, India" shape so the picker renders both paths alike.
  List<PlaceSearchResult> _searchOfflineCities(String query, int limit) {
    if (_offlineCities.isEmpty || limit <= 0) return const [];
    final q = query.toLowerCase();
    final scored = <(int, _OfflineCity)>[];
    for (final city in _offlineCities) {
      final match = city.cityLower == q
          ? 0
          : city.cityLower.startsWith(q)
          ? 1
          : city.cityLower.contains(q)
          ? 2
          : city.adminLower.contains(q)
          ? 3
          : -1;
      if (match >= 0) scored.add((match, city));
    }
    scored.sort((a, b) {
      final byMatch = a.$1.compareTo(b.$1);
      if (byMatch != 0) return byMatch;
      final byRank = b.$2.rank.compareTo(a.$2.rank);
      if (byRank != 0) return byRank;
      final byLength = a.$2.cityLower.length.compareTo(b.$2.cityLower.length);
      if (byLength != 0) return byLength;
      return a.$2.cityLower.compareTo(b.$2.cityLower);
    });
    return [
      for (final (_, city) in scored.take(limit))
        PlaceSearchResult(
          latitude: city.latitude,
          longitude: city.longitude,
          displayName: _formatOfflineDisplayName(city),
        ),
    ];
  }

  static String _formatOfflineDisplayName(_OfflineCity city) {
    final countryLabel = countryNameForCode(city.country) ?? city.country;
    if (city.admin.isEmpty || city.admin == city.city) {
      return countryLabel.isEmpty ? city.city : '${city.city}, $countryLabel';
    }
    return countryLabel.isEmpty
        ? '${city.city}, ${city.admin}'
        : '${city.city}, ${city.admin}, $countryLabel';
  }

  /// Waits out the remainder of Nominatim's 1-request-per-second window.
  ///
  /// Only ever blocks when a request was sent very recently, so a single
  /// search (the common case) never waits.
  Future<void> _respectNominatimRateLimit() async {
    final last = _lastSearchRequestAt;
    if (last == null) return;

    final elapsed = DateTime.now().difference(last);
    final remaining = _minSearchInterval - elapsed;
    if (remaining <= Duration.zero) return;

    if (kDebugMode) {
      print('Throttling place search for ${remaining.inMilliseconds}ms');
    }
    await Future<void>.delayed(remaining);
  }

  /// Load bundled global city index for offline reverse geocoding.
  /// Best-effort: failures leave [_offlineCities] empty (callers fall back
  /// to cached/default labels).
  Future<void> _loadOfflineCities() async {
    try {
      final data = await rootBundle.load('assets/data/cities.json.gz');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      // Decompress + decode off the main thread: parsing the global index
      // inline would drop frames during startup (runs inside LocationService.init).
      _offlineCities = await compute(_decodeOfflineCities, bytes);
      if (kDebugMode) {
        print('Loaded ${_offlineCities.length} offline cities');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading offline cities: $e');
      }
      _offlineCities = [];
    }
  }

  static const double _maxOfflineCityDistanceKm = 100.0;

  /// Finds the most useful bundled place name for a coordinate.
  ///
  /// Strict nearest-distance selection labels a user with whatever hamlet or
  /// neighbourhood happens to be closest (Noida -> Jaitpur, Tokyo -> Eifuku).
  /// Instead, collect every place within [maxDistanceKm], then prefer the most
  /// important one that is still close to the nearest hit:
  /// - national capitals may be up to 10 km farther than the nearest place;
  /// - first-order seats / major cities up to 8 km;
  /// - everything else up to 4 km.
  ///
  /// Returns null when the offline index is empty or nothing lies within
  /// [maxDistanceKm].
  String? findNearestOfflineCity(
    double latitude,
    double longitude, {
    double maxDistanceKm = _maxOfflineCityDistanceKm,
  }) {
    if (_offlineCities.isEmpty) return null;
    // Bounding-box pre-filter skips >99% of the global index before trig math.
    final maxLatDelta = maxDistanceKm / 111.0;
    final cosLat = cos(_toRadians(latitude)).abs();
    final maxLngDelta = cosLat > 0.01
        ? maxDistanceKm / (111.0 * cosLat)
        : 180.0;

    final candidates = <(_OfflineCity, double)>[];
    var nearestDist = double.infinity;
    for (final city in _offlineCities) {
      if ((city.latitude - latitude).abs() > maxLatDelta) continue;
      var dLng = (city.longitude - longitude).abs();
      if (dLng > 180.0) dLng = 360.0 - dLng;
      if (dLng > maxLngDelta) continue;

      final d = _haversineKm(
        latitude,
        longitude,
        city.latitude,
        city.longitude,
      );
      if (d > maxDistanceKm) continue;
      if (d < nearestDist) nearestDist = d;
      candidates.add((city, d));
    }
    if (candidates.isEmpty) return null;

    _OfflineCity? best;
    var bestDist = double.infinity;
    var bestRank = -1;
    for (final (city, d) in candidates) {
      final extraKm = city.rank >= 5
          ? 10.0
          : city.rank >= 4
          ? 8.0
          : 4.0;
      if (d > nearestDist + extraKm + 1e-9) continue;
      if (city.rank > bestRank ||
          (city.rank == bestRank && d < bestDist - 1e-9)) {
        best = city;
        bestDist = d;
        bestRank = city.rank;
      }
    }
    return best?.city;
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return 2 * earthRadiusKm * asin(sqrt(a));
  }

  static double _toRadians(double degrees) => degrees * pi / 180;

  /// Get cached location if available
  Future<LocationData?> _getCachedLocation() async {
    final lat = _box?.get(_keyCachedLat) as double?;
    final lng = _box?.get(_keyCachedLng) as double?;
    final city = _box?.get(_keyCachedCity) as String?;
    final cachedAtMs = _box?.get(_keyCachedAtMs) as int?;
    final altitudeMeters = _box?.get(_keyCachedAltitude) as double?;
    final timezoneId = _box?.get(_keyCachedTimezone) as String?;

    if (lat != null && lng != null) {
      return LocationData(
        latitude: lat,
        longitude: lng,
        cityName: city,
        timestamp: cachedAtMs != null
            ? DateTime.fromMillisecondsSinceEpoch(cachedAtMs)
            : DateTime.now(),
        altitudeMeters: altitudeMeters,
        timezoneId: timezoneId,
      );
    }

    return null;
  }

  /// Cache location for offline use.
  ///
  /// Null metadata keys are removed rather than left stale from an earlier
  /// fix, so a place without altitude never inherits the previous place's
  /// height.
  Future<void> _cacheLocation(
    double latitude,
    double longitude,
    String? cityName, {
    double? altitudeMeters,
    PlaceTimezone? timezone,
  }) async {
    await _box?.put(_keyCachedLat, latitude);
    await _box?.put(_keyCachedLng, longitude);
    await _box?.put(_keyCachedAtMs, DateTime.now().millisecondsSinceEpoch);
    if (cityName != null) {
      await _box?.put(_keyCachedCity, cityName);
      await _box?.put(_keyCachedCityVersion, _offlineCityIndexVersion);
    }
    if (altitudeMeters == null) {
      await _box?.delete(_keyCachedAltitude);
    } else {
      await _box?.put(_keyCachedAltitude, altitudeMeters);
    }
    await _writePlaceTimezone(
      timezone: timezone,
      timezoneKey: _keyCachedTimezone,
      sourceKey: _keyCachedTimezoneSource,
    );
    // Fresh GPS fetch satisfied any pending background-based refresh.
    await _box?.delete(_keyLastBackgroundAtMs);
  }

  /// Clear cached location data
  Future<void> clearCache() async {
    _ensureInitialized();
    // Invalidate in-flight fetches and the warm/memory snapshots before the
    // box writes, so a late response cannot repopulate the cleared cache.
    _lookupGeneration++;
    _memoryCachedLocation = null;
    _persistedLocation = null;
    _lastFetchTime = null;
    _memoryCacheGeneration = -1;
    _pendingLocationRequest = null;
    _pendingGeneration = -1;
    _lastForcedFix = null;
    _lastForcedFixAt = null;
    _pendingHomeLabelRequest = null;
    _pendingHomeLabelGeneration = -1;
    _homeLabelGeneration = -1;
    await _box?.delete(_keyCachedLat);
    await _box?.delete(_keyCachedLng);
    await _box?.delete(_keyCachedCity);
    await _box?.delete(_keyCachedCityVersion);
    await _box?.delete(_keyCachedAtMs);
    await _box?.delete(_keyCachedAltitude);
    await _box?.delete(_keyCachedTimezone);
    await _box?.delete(_keyCachedTimezoneSource);
    if (kDebugMode) {
      print('Location cache cleared');
    }
  }

  /// Records when app transitions to background.
  Future<void> markAppBackgrounded() async {
    if (!_isInitialized) return;
    await _box?.put(
      _keyLastBackgroundAtMs,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<bool> _shouldRefreshAfterBackground() async {
    final backgroundAtMs = _box?.get(_keyLastBackgroundAtMs) as int?;
    if (backgroundAtMs == null) {
      return false;
    }

    final backgroundAt = DateTime.fromMillisecondsSinceEpoch(backgroundAtMs);
    final elapsed = DateTime.now().difference(backgroundAt);
    return elapsed > _backgroundRefreshThreshold;
  }

  /// SET home location manually.
  ///
  /// [altitudeMeters] is orthometric height when the caller knows it; null
  /// means unknown. When [timezoneId] is omitted (the picker's normal path)
  /// the zone is resolved from [lat]/[lng], so the place - not the device -
  /// decides the civil day. An explicit [timezoneId] is recorded as a user
  /// override and is never re-resolved.
  Future<void> setHomeLocation(
    double lat,
    double lng,
    String address, {
    double? altitudeMeters,
    String? timezoneId,
  }) async {
    _ensureInitialized();
    // SEC-3: validate coordinate ranges before persisting.
    if (lat < -90 || lat > 90) {
      throw ArgumentError.value(lat, 'lat', 'Latitude must be in [-90, 90]');
    }
    if (lng < -180 || lng > 180) {
      throw ArgumentError.value(lng, 'lng', 'Longitude must be in [-180, 180]');
    }

    // Cancel any older home-label resolution before replacing the saved place;
    // otherwise it could finish later and overwrite the new address.
    _invalidatePlaceCache();

    final explicitZone = canonicalTimezoneId(timezoneId ?? '');
    final PlaceTimezone timezone = explicitZone.isNotEmpty
        ? (id: explicitZone, source: TimezoneSource.user)
        : await resolvePlaceTimezone(lat, lng);

    await _box?.put(_keyHomeLat, lat);
    await _box?.put(_keyHomeLng, lng);
    await _box?.put(_keyHomeAddress, address);
    await _box?.put(_keyHomeAddressVersion, _offlineCityIndexVersion);
    if (altitudeMeters == null) {
      await _box?.delete(_keyHomeAltitude);
    } else {
      await _box?.put(_keyHomeAltitude, altitudeMeters);
    }
    await _writePlaceTimezone(
      timezone: timezone,
      timezoneKey: _keyHomeTimezone,
      sourceKey: _keyHomeTimezoneSource,
    );
    // Picking a place by hand means "stop following me": live location would
    // otherwise keep winning in `currentLocationProvider`, so the selected
    // city - and the clock it implies - would never take effect.
    await _box?.put(_keyLocationEnabled, false);
    // The picker resolved [address] under the current lookup rules.
    _homeLabelGeneration = _lookupGeneration;
  }

  /// Persists a zone and its provenance; deletes both when there is no zone.
  ///
  /// The marker is what lets [_backfillPlaceMetadata] retry a device-seeded
  /// value without clobbering a place lookup or an explicit user override.
  Future<void> _writePlaceTimezone({
    required PlaceTimezone? timezone,
    required String timezoneKey,
    required String sourceKey,
  }) async {
    final id = canonicalTimezoneId(timezone?.id ?? '');
    if (timezone == null || id.isEmpty) {
      await _box?.delete(timezoneKey);
      await _box?.delete(sourceKey);
      return;
    }
    await _box?.put(timezoneKey, id);
    await _box?.put(sourceKey, timezone.source.storageValue);
  }

  /// Synchronous place snapshot for consumers that cannot await.
  ///
  /// Returns null before [init] so tests that override coordinates do not
  /// trigger Hive or a permission prompt. Once initialized this mirrors
  /// [currentLocationProvider]: home/default when location is disabled, and the
  /// most recent fix otherwise — the live fix when one has arrived this
  /// session, else the fix persisted by the previous session.
  LocationData? get lastKnownLocation {
    if (!_isInitialized) return null;
    final enabled =
        _box?.get(_keyLocationEnabled, defaultValue: false) as bool? ?? false;
    if (!enabled) return getHomeLocation() ?? LocationData.defaultLocation;
    return _memoryCachedLocation ?? _persistedLocation;
  }

  /// User-picked place, or null when none was saved.
  LocationData? getHomeLocation() {
    _ensureInitialized();
    final lat = _box?.get(_keyHomeLat) as double?;
    final lng = _box?.get(_keyHomeLng) as double?;
    final address = _box?.get(_keyHomeAddress) as String?;
    final altitudeMeters = _box?.get(_keyHomeAltitude) as double?;
    final timezoneId = _box?.get(_keyHomeTimezone) as String?;

    if (lat != null && lng != null) {
      return LocationData(
        latitude: lat,
        longitude: lng,
        cityName: address, // Using address as "city name" for UI display
        timestamp: DateTime.now(),
        altitudeMeters: altitudeMeters,
        timezoneId: timezoneId,
      );
    }
    return null;
  }

  /// Home place with its label re-resolved under the current lookup rules.
  ///
  /// The saved `home_address` is a snapshot from when the user picked the
  /// place. After an online-lookup toggle, an auto-location toggle, or a
  /// bundled-index update it can be stale (e.g. an old "Bangalore" label), so
  /// this re-runs [getCityName] from the saved coordinates once per lookup
  /// generation and persists the result. Concurrent callers share one request.
  Future<LocationData?> getResolvedHomeLocation() async {
    _ensureInitialized();
    final generation = _lookupGeneration;
    final current = getHomeLocation();
    if (current == null) return null;

    final versionCurrent =
        _box?.get(_keyHomeAddressVersion) == _offlineCityIndexVersion;
    if (versionCurrent && _homeLabelGeneration == generation) return current;

    final pending = _pendingHomeLabelRequest;
    if (pending != null && _pendingHomeLabelGeneration == generation) {
      return pending;
    }

    final request = _resolveHomeLocationLabel(current, generation);
    _pendingHomeLabelRequest = request;
    _pendingHomeLabelGeneration = generation;
    try {
      return await request;
    } finally {
      if (identical(_pendingHomeLabelRequest, request)) {
        _pendingHomeLabelRequest = null;
        _pendingHomeLabelGeneration = -1;
      }
    }
  }

  Future<LocationData?> _resolveHomeLocationLabel(
    LocationData home,
    int generation,
  ) async {
    final label = await getCityName(home.latitude, home.longitude);
    // A toggle or a new home pick while the lookup was in flight wins.
    if (_lookupGeneration != generation) return getHomeLocation();

    if (label != null && label.isNotEmpty) {
      await _box?.put(_keyHomeAddress, label);
      // A new home pick may have landed while the write was awaiting. Put the
      // current address back instead of leaving the old label in the box.
      if (_lookupGeneration != generation) {
        final current = getHomeLocation();
        final currentLabel = current?.cityName;
        if (currentLabel != null && currentLabel.isNotEmpty) {
          await _box?.put(_keyHomeAddress, currentLabel);
        }
        return current;
      }
    }
    if (_lookupGeneration != generation) return getHomeLocation();
    await _box?.put(_keyHomeAddressVersion, _offlineCityIndexVersion);
    _homeLabelGeneration = generation;
    return getHomeLocation() ?? home;
  }

  /// Phase 0 migration for settings boxes written before altitude/timezone.
  ///
  /// Resolves and persists a zone for coordinates that have none, and retries
  /// values the app itself seeded from the device zone before the coordinate
  /// lookup existed. A `place` or `user` marker is left alone: re-resolving
  /// those would either repeat work or overwrite an explicit override.
  /// Altitude is left null: the app has no elevation lookup, and a bogus
  /// value is worse than an explicit unknown. Best-effort throughout.
  Future<void> _backfillPlaceMetadata() async {
    final box = _box;
    if (box == null) return;

    Future<void> backfillZone({
      required double? latitude,
      required double? longitude,
      required String timezoneKey,
      required String sourceKey,
    }) async {
      if (latitude == null || longitude == null) return;
      final existing = box.get(timezoneKey) as String?;
      final source = TimezoneSource.parse(box.get(sourceKey));
      // Missing marker means a legacy box: the old code always seeded from
      // the device zone, so those values are safe to re-resolve.
      final retryable =
          existing == null ||
          existing.isEmpty ||
          source == null ||
          source == TimezoneSource.device;
      if (!retryable) return;
      try {
        final timezone = await resolvePlaceTimezone(latitude, longitude);
        await _writePlaceTimezone(
          timezone: timezone,
          timezoneKey: timezoneKey,
          sourceKey: sourceKey,
        );
      } catch (_) {
        // The location still works without a persisted zone.
      }
    }

    await backfillZone(
      latitude: box.get(_keyCachedLat) as double?,
      longitude: box.get(_keyCachedLng) as double?,
      timezoneKey: _keyCachedTimezone,
      sourceKey: _keyCachedTimezoneSource,
    );
    await backfillZone(
      latitude: box.get(_keyHomeLat) as double?,
      longitude: box.get(_keyHomeLng) as double?,
      timezoneKey: _keyHomeTimezone,
      sourceKey: _keyHomeTimezoneSource,
    );
  }

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw Exception('LocationService not initialized. Call init() first.');
    }
  }
}
