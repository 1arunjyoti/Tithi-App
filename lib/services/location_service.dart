import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:nominatim_geocoding/nominatim_geocoding.dart';

import 'storage_service.dart';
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
  const _OfflineCity({
    required this.city,
    required this.admin,
    required this.latitude,
    required this.longitude,
    required this.population,
  });

  final String city;
  final String admin;
  final double latitude;
  final double longitude;
  final int population;

  factory _OfflineCity.fromJson(Map<String, dynamic> json) {
    return _OfflineCity(
      city: json['city'] as String,
      admin: (json['admin'] as String?) ?? '',
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lng'] as num).toDouble(),
      population: (json['pop'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Online reverse geocode seam: returns a place name for coordinates, or
/// null. Production uses Nominatim; tests inject a counting fake so no real
/// network call is needed to prove the offline-first/gating behaviour.
typedef OnlineReverseGeocoder =
    Future<String?> Function(double latitude, double longitude);

/// FOSS-compatible location service
/// Uses native Android LocationManager (not Google Play Services)
/// Place naming is offline-first (bundled city index); OpenStreetMap
/// Nominatim is consulted only on an offline miss and only when the user
/// has opted in to online place lookup (off by default).
class LocationService {
  /// [httpClient] is for tests: production callers use the default lazily
  /// created client (see [_httpClient]). An injected client is owned by the
  /// caller and is never closed by [dispose].
  ///
  /// [onlineReverseGeocoder] is likewise a test seam for the Nominatim
  /// reverse-geocode call (see [OnlineReverseGeocoder]).
  LocationService({http.Client? httpClient, this._onlineReverseGeocoder})
    : _injectedHttpClient = httpClient,
      _ownsHttpClient = httpClient == null;

  static const String _keyFirstLaunch = 'first_launch';
  static const String _keyLocationEnabled = 'location_enabled';
  static const String _keyOnlineLookupEnabled = 'online_place_lookup_enabled';
  static const String _keyCachedCity = 'cached_city';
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
  static const String _keyHomeAltitude = 'home_altitude';
  static const String _keyHomeTimezone = 'home_timezone';
  static const String _keyHomeTimezoneSource = 'home_timezone_source';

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
  LocationData? _memoryCachedLocation;
  DateTime? _lastFetchTime;
  static const Duration _cacheDuration = Duration(seconds: 10);
  static const Duration _backgroundRefreshThreshold = Duration(minutes: 15);

  /// Last fix written to storage, loaded once by [init].
  ///
  /// Kept separate from [_memoryCachedLocation] so the "fresh fix" paths keep
  /// their meaning: this is the place the previous session ended on, and it is
  /// what lets a cold start paint before GPS (and the geocoder) answer.
  LocationData? _persistedLocation;

  /// Initialize the location service
  Future<void> init() async {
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

      // Load offline city index (best-effort: offline labels still work
      // even if Nominatim is unreachable).
      await _loadOfflineCities();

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
  Future<LocationData?> getCurrentLocation() async {
    _ensureInitialized();

    // Check short-term memory cache (deduplication)
    if (_memoryCachedLocation != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheDuration) {
      if (kDebugMode) {
        print(
          'Returning memory cached location (valid for ${_cacheDuration.inSeconds}s)',
        );
      }
      return _memoryCachedLocation;
    }

    // Check if a request is already in progress
    if (_pendingLocationRequest != null) {
      if (kDebugMode) {
        print('Joining pending location request');
      }
      return _pendingLocationRequest;
    }

    // Warm-cache strategy:
    // If we have persisted location and app has not been backgrounded for
    // longer than threshold, use cached location immediately.
    final cachedLocation = await _getCachedLocation();
    if (cachedLocation != null && !await _shouldRefreshAfterBackground()) {
      if (kDebugMode) {
        print(
          'Returning persisted warm cache (background <= ${_backgroundRefreshThreshold.inMinutes}m)',
        );
      }
      _memoryCachedLocation = cachedLocation;
      _lastFetchTime = DateTime.now();
      return cachedLocation;
    }

    // Create new request
    _pendingLocationRequest = _fetchLocation();

    try {
      final result = await _pendingLocationRequest;
      // Update memory cache
      if (result != null) {
        _memoryCachedLocation = result;
        _lastFetchTime = DateTime.now();
      }
      return result;
    } finally {
      // Clear pending request flag
      _pendingLocationRequest = null;
    }
  }

  Future<LocationData?> _fetchLocation() async {
    try {
      // Check if location services are enabled
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (kDebugMode) {
          print('Location services are disabled');
        }
        return await _getCachedLocation();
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
        return await _getCachedLocation();
      }

      if (permission == LocationPermission.deniedForever) {
        if (kDebugMode) {
          print('Location permission permanently denied');
        }
        return await _getCachedLocation();
      }

      // Try to get last known position first (faster).
      Position? position = await Geolocator.getLastKnownPosition();

      // If no last known position, get current position
      // Android uses LocationManager (FOSS), with a fused fallback.
      position ??= await getCurrentPositionWithFallback();

      // Get city name via reverse geocoding (offline-first; online only
      // on a miss and only when the user opted in — see getCityName)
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

      // Cache the location
      await _cacheLocation(
        position.latitude,
        position.longitude,
        cityName,
        altitudeMeters: altitudeMeters,
        timezone: timezone,
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        cityName: cityName,
        timestamp: DateTime.now(),
        altitudeMeters: altitudeMeters,
        timezoneId: timezone.id,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error getting location: $e');
      }
      return await _getCachedLocation();
    }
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
    _nominatimInitialized = false;
  }

  /// Reverse geocode coordinates to a city name.
  ///
  /// Offline-first: the bundled city index is tried first and wins whenever
  /// it has an answer (its nearest entry, at any distance). OpenStreetMap
  /// Nominatim is consulted only on an offline miss AND only when the user
  /// has opted in to online place lookup — with the toggle off (default)
  /// this never touches the network. Callers keep their previous label
  /// when both return null.
  Future<String?> getCityName(double latitude, double longitude) async {
    // 1. Offline bundled index (always available, no network).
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

    // 2. Online, only on an offline miss and only when opted in.
    if (!_onlineLookupEnabled) return null;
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
        .reverseGeoCoding(
          Coordinate(latitude: latitude, longitude: longitude),
        )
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
        return const PlaceSearchFailure(PlaceSearchError.rateLimited);
      }
      if (response.statusCode != 200) {
        if (kDebugMode) {
          print('Place search failed with status ${response.statusCode}');
        }
        return const PlaceSearchFailure(PlaceSearchError.server);
      }

      // Decode the bytes ourselves: `Response.body` falls back to latin1 when
      // the response omits a charset, which mangles Indic place names.
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        return const PlaceSearchFailure(PlaceSearchError.unknown);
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
      return const PlaceSearchFailure(PlaceSearchError.offline);
    } on http.ClientException catch (e) {
      // Covers socket failures, DNS errors and connection resets
      // (`package:http` wraps SocketException here).
      if (kDebugMode) {
        print('Place search network error: $e');
      }
      return const PlaceSearchFailure(PlaceSearchError.offline);
    } catch (e) {
      if (kDebugMode) {
        print('Error searching places: $e');
      }
      return const PlaceSearchFailure(PlaceSearchError.unknown);
    }
  }

  /// Forward search over the bundled city index (the no-network path).
  ///
  /// Prefix matches rank above substring matches, then population breaks
  /// ties — the same larger-city-first preference as
  /// [findNearestOfflineCity]. Display names mirror Nominatim's
  /// "City, Admin, India" shape so the picker renders both paths alike.
  List<PlaceSearchResult> _searchOfflineCities(String query, int limit) {
    if (_offlineCities.isEmpty || limit <= 0) return const [];
    final q = query.toLowerCase();
    final scored = <(int, _OfflineCity)>[];
    for (final city in _offlineCities) {
      final name = city.city.toLowerCase();
      final admin = city.admin.toLowerCase();
      final rank = name.startsWith(q)
          ? 0
          : name.contains(q)
          ? 1
          : admin.contains(q)
          ? 2
          : -1;
      if (rank >= 0) scored.add((rank, city));
    }
    scored.sort((a, b) {
      final byRank = a.$1.compareTo(b.$1);
      if (byRank != 0) return byRank;
      return b.$2.population.compareTo(a.$2.population);
    });
    return [
      for (final (_, city) in scored.take(limit))
        PlaceSearchResult(
          latitude: city.latitude,
          longitude: city.longitude,
          displayName: city.admin.isEmpty || city.admin == city.city
              ? '${city.city}, India'
              : '${city.city}, ${city.admin}, India',
        ),
    ];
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

  /// Load bundled city index for offline reverse geocoding.
  /// Best-effort: failures leave [_offlineCities] empty (callers fall back
  /// to cached/default labels).
  Future<void> _loadOfflineCities() async {
    try {
      final raw = await rootBundle.loadString('assets/data/in_city.json');
      // Decode off the main thread: like the festival catalog, parsing the
      // whole index inline drops frames during startup (this runs inside
      // LocationService.init, which blocks the home screen).
      final List<dynamic> decoded =
          await compute(jsonDecode, raw) as List<dynamic>;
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
      _offlineCities = cities;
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

  /// Find nearest bundled city name using haversine distance.
  /// Returns null when the offline index is empty. Synchronous and cheap
  /// (linear scan over a few hundred entries). Ties prefer larger cities.
  String? findNearestOfflineCity(double latitude, double longitude) {
    if (_offlineCities.isEmpty) return null;
    _OfflineCity? best;
    var bestDist = double.infinity;
    for (final city in _offlineCities) {
      final d = _haversineKm(
        latitude,
        longitude,
        city.latitude,
        city.longitude,
      );
      if (d < bestDist - 1e-9 ||
          ((d - bestDist).abs() <= 1e-9 &&
              city.population > (best?.population ?? 0))) {
        bestDist = d;
        best = city;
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
    await _box?.delete(_keyCachedLat);
    await _box?.delete(_keyCachedLng);
    await _box?.delete(_keyCachedCity);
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

    final explicitZone = canonicalTimezoneId(timezoneId ?? '');
    final PlaceTimezone timezone = explicitZone.isNotEmpty
        ? (id: explicitZone, source: TimezoneSource.user)
        : await resolvePlaceTimezone(lat, lng);

    await _box?.put(_keyHomeLat, lat);
    await _box?.put(_keyHomeLng, lng);
    await _box?.put(_keyHomeAddress, address);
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
