import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/providers/location_provider.dart';
import 'package:tithi/services/location_service.dart';

/// LocationService stand-in for the pull-to-refresh outcome tests: no Hive,
/// no Geolocator, no city index decode.
class _FakeRefreshService extends LocationService {
  _FakeRefreshService({required this.enabled, this.fresh});

  final bool enabled;
  final LocationData? fresh;
  int refreshCalls = 0;

  @override
  Future<bool> isLocationEnabled() async => enabled;

  @override
  Future<LocationData?> refreshCurrentLocation() async {
    refreshCalls++;
    return fresh;
  }

  @override
  Future<LocationData?> getCurrentLocation() async => fresh;

  @override
  LocationData? getHomeLocation() => null;
}

class _RefreshProbe extends ConsumerWidget {
  const _RefreshProbe(this.onResult);

  final void Function(Future<LocationRefreshOutcome>) onResult;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton(
      onPressed: () => onResult(refreshLocationFromDevice(ref)),
      child: const Text('refresh'),
    );
  }
}

void main() {
  final mumbai = LocationData(
    latitude: 19.0760,
    longitude: 72.8777,
    cityName: 'Mumbai',
    timestamp: DateTime(2026, 12, 21),
  );

  Future<LocationRefreshOutcome> pull(
    WidgetTester tester,
    _FakeRefreshService service,
  ) async {
    LocationRefreshOutcome? outcome;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationServiceProvider.overrideWithValue(service),
          locationBootstrapProvider.overrideWith((ref) async {}),
          currentLocationProvider.overrideWith(
            (ref) async => service.fresh ?? LocationData.defaultLocation,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: _RefreshProbe((future) {
              future.then((value) => outcome = value);
            }),
          ),
        ),
      ),
    );
    await tester.tap(find.text('refresh'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(
      outcome,
      isNotNull,
      reason: 'refreshLocationFromDevice must complete after its awaits',
    );
    return outcome!;
  }

  testWidgets('pull-to-refresh forces a fresh fix and reports refreshed', (
    tester,
  ) async {
    final service = _FakeRefreshService(enabled: true, fresh: mumbai);

    final outcome = await pull(tester, service);

    expect(outcome, LocationRefreshOutcome.refreshed);
    expect(service.refreshCalls, equals(1));
  });

  testWidgets('pull-to-refresh reports unavailable when no fix resolves', (
    tester,
  ) async {
    final service = _FakeRefreshService(enabled: true);

    final outcome = await pull(tester, service);

    expect(outcome, LocationRefreshOutcome.unavailable);
    expect(service.refreshCalls, equals(1));
  });

  testWidgets('pull-to-refresh with Auto Location off does not request GPS', (
    tester,
  ) async {
    final service = _FakeRefreshService(enabled: false, fresh: mumbai);

    final outcome = await pull(tester, service);

    expect(outcome, LocationRefreshOutcome.autoLocationOff);
    expect(service.refreshCalls, equals(0));
  });
}
