// Online place-lookup gate (item 7): reverse geocoding is offline-first
// (bundled city index wins; Nominatim only on a miss) and ALL online lookup
// — reverse geocode and forward search — sits behind an opt-in toggle that
// defaults to off, so a fresh install makes no place-service network calls.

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

    test(
      'reverse geocoding is offline-first: index hit never calls online',
      () async {
        var onlineCalls = 0;
        final service = LocationService(
          onlineReverseGeocoder: (_, _) async {
            onlineCalls++;
            return 'Should Not Be Used';
          },
        );
        await service.init();
        await service.setOnlinePlaceLookupEnabled(true);

        // Exact coordinates of the bundled "New Delhi" entry.
        final name = await service.getCityName(28.6139, 77.2089);

        expect(name, 'New Delhi');
        expect(onlineCalls, 0);
      },
    );

    test('online reverse geocode fires only on an offline miss', () async {
      var onlineCalls = 0;
      // Uninitialized: the bundled index is empty, so every lookup misses.
      final service = LocationService(
        onlineReverseGeocoder: (lat, lng) async {
          onlineCalls++;
          return 'Karachi';
        },
      );
      await service.setOnlinePlaceLookupEnabled(true);

      final name = await service.getCityName(24.8608, 67.0011);

      expect(name, 'Karachi');
      expect(onlineCalls, 1);
    });

    test('disabled lookup never calls the online geocoder', () async {
      var onlineCalls = 0;
      final service = LocationService(
        onlineReverseGeocoder: (_, _) async {
          onlineCalls++;
          return 'Should Not Be Used';
        },
      );
      // Default off, index empty (uninitialized): returns null, no network.
      final name = await service.getCityName(24.8608, 67.0011);

      expect(name, isNull);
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
  });
}
