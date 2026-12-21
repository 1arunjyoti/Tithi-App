// Online place-lookup gate: reverse geocoding uses the bundled city index by
// default (zero network calls). When the user opts in to online place lookup,
// Nominatim is tried first and the bundled city index acts as a fallback.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tithi/services/location_service.dart';
import 'package:tithi/services/storage_service.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final tempDir = await Directory.systemTemp.createTemp('tithi_lookup_test');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => tempDir.path);
    Hive.init(tempDir.path);
    await StorageService().init();
  });

  tearDown(() async {
    await Hive.close();
  });

  group('online place lookup gate', () {
    test('defaults to off and persists the user choice in the box', () async {
      final service = LocationService();
      await service.init();
      expect(service.onlinePlaceLookupEnabled, isFalse);

      await service.setOnlinePlaceLookupEnabled(true);
      expect(service.onlinePlaceLookupEnabled, isTrue);

      // A fresh service over the same box reloads the persisted choice.
      final reloaded = LocationService();
      await reloaded.init();
      expect(reloaded.onlinePlaceLookupEnabled, isTrue);
    });

    test('fast init defers the city index until the first lookup', () async {
      final service = LocationService();
      await service.initFast();

      // The splash only waits for the fast bootstrap; the index is still cold.
      expect(service.findNearestOfflineCity(12.9716, 77.5946), isNull);

      expect(await service.getCityName(12.9716, 77.5946), 'Bengaluru');
      expect(service.findNearestOfflineCity(12.9716, 77.5946), 'Bengaluru');
    });

    test(
      'online reverse geocode is preferred when opted in, even on index hit',
      () async {
        var onlineCalls = 0;
        final service = LocationService(
          onlineReverseGeocoder: (_, _) async {
            onlineCalls++;
            return 'Connaught Place';
          },
        );
        await service.init();
        await service.setOnlinePlaceLookupEnabled(true);

        // Coordinates inside New Delhi (also present in the bundled index).
        final name = await service.getCityName(28.6139, 77.2089);

        expect(name, 'Connaught Place');
        expect(onlineCalls, 1);
      },
    );

    test(
      'falls back to bundled index when online reverse geocode fails',
      () async {
        var onlineCalls = 0;
        final service = LocationService(
          onlineReverseGeocoder: (_, _) async {
            onlineCalls++;
            throw const SocketException('offline');
          },
        );
        await service.init();
        await service.setOnlinePlaceLookupEnabled(true);

        final name = await service.getCityName(12.9716, 77.5946);

        expect(name, 'Bengaluru');
        expect(onlineCalls, 1);
      },
    );

    test('disabled lookup uses bundled index with zero online calls', () async {
      var onlineCalls = 0;
      final service = LocationService(
        onlineReverseGeocoder: (_, _) async {
          onlineCalls++;
          return 'Should Not Be Used';
        },
      );
      await service.init();

      final inIndia = await service.getCityName(12.9716, 77.5946);
      final globalCity = await service.getCityName(51.5074, -0.1278);
      // Middle of the Atlantic Ocean (> 100 km from any bundled city) -> null.
      final ocean = await service.getCityName(0.0, 0.0);

      expect(inIndia, 'Bengaluru');
      expect(globalCity, 'London');
      expect(ocean, isNull);
      expect(onlineCalls, 0);
    });

    test('disabled search uses the bundled index with zero HTTP', () async {
      var requests = 0;
      final service = LocationService(
        httpClient: MockClient((_) async {
          requests++;
          throw const SocketException('should not be called');
        }),
      );
      await service.init();
      expect(service.onlinePlaceLookupEnabled, isFalse);

      final outcome = await service.searchPlaces('kolkata');

      expect(outcome, isA<PlaceSearchSuccess>());
      final results = (outcome as PlaceSearchSuccess).results;
      expect(results, isNotEmpty);
      expect(results.first.displayName, contains('Kolkata'));
      expect(requests, 0);
    });

    test('disabled search with no offline match succeeds empty', () async {
      var requests = 0;
      final service = LocationService(
        httpClient: MockClient((_) async {
          requests++;
          return http.Response('[]', 200);
        }),
      );
      await service.init();

      final outcome = await service.searchPlaces('zzzzqq');

      expect(outcome, isA<PlaceSearchSuccess>());
      expect((outcome as PlaceSearchSuccess).results, isEmpty);
      expect(requests, 0);
    });

    test(
      'offline reverse geocode prefers familiar cities over hamlets',
      () async {
        final service = LocationService();
        await service.init();

        expect(await service.getCityName(19.0760, 72.8777), 'Mumbai');
        expect(await service.getCityName(12.9716, 77.5946), 'Bengaluru');
        expect(await service.getCityName(51.5074, -0.1278), 'London');
        expect(await service.getCityName(11.4134, 76.6952), 'Udhagamandalam');
        expect(await service.getCityName(17.6715, 75.9104), 'Solapur');
        expect(
          await service.getCityName(19.8776, 75.3423),
          'Chhatrapati Sambhajinagar',
        );
      },
    );

    test('offline search uses full country names', () async {
      final service = LocationService();
      await service.init();

      final outcome = await service.searchPlaces('london');

      expect(outcome, isA<PlaceSearchSuccess>());
      final results = (outcome as PlaceSearchSuccess).results;
      expect(results, isNotEmpty);
      expect(results.first.displayName, contains('United Kingdom'));
    });

    test('online search failure falls back to offline matches', () async {
      final service = LocationService(
        httpClient: MockClient(
          (_) async => throw http.ClientException('connection refused'),
        ),
      );
      await service.init();
      await service.setOnlinePlaceLookupEnabled(true);

      final outcome = await service.searchPlaces('delhi');

      expect(outcome, isA<PlaceSearchSuccess>());
      final results = (outcome as PlaceSearchSuccess).results;
      expect(results, isNotEmpty);
      expect(results.first.displayName, contains('Delhi'));
    });

    test('home label is re-resolved when online lookup is enabled', () async {
      final service = LocationService(
        onlineReverseGeocoder: (_, _) async => 'Connaught Place',
      );
      await service.init();
      await service.setHomeLocation(28.6139, 77.2090, 'Old Delhi');

      await service.setOnlinePlaceLookupEnabled(true);
      final resolved = await service.getResolvedHomeLocation();

      expect(resolved?.cityName, 'Connaught Place');
      expect(service.getHomeLocation()?.cityName, 'Connaught Place');
    });

    test('legacy home label is re-resolved from its coordinates', () async {
      final service = LocationService();
      await service.init();
      final box = Hive.box(StorageService.locationSettingsBoxName);
      await box.put('home_lat', 12.9716);
      await box.put('home_lng', 77.5946);
      await box.put('home_address', 'Bangalore');
      await box.delete('home_address_index_version');

      final resolved = await service.getResolvedHomeLocation();

      expect(resolved?.cityName, 'Bengaluru');
      expect(service.getHomeLocation()?.cityName, 'Bengaluru');
    });
  });
}
