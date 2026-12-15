# geolocator_android (vendored fork)

Vendored copy of `geolocator_android` 5.2.1 from
[Baseflow/flutter-geolocator](https://github.com/Baseflow/flutter-geolocator),
used via `dependency_overrides` in the app's `pubspec.yaml`.

## Changes from upstream 5.2.1

The proprietary Google Play Services fused location provider has been removed
so the Android build contains no non-free location libraries:

- deleted the fused location client implementation
- `GeolocationManager.java` always returns `LocationManagerClient`, and no
  longer imports or calls Google API availability classes
- removed the Google Play Services location dependency from
  `android/build.gradle`
- updated Dart doc comments that referenced the removed provider

Location now always comes from Android's platform `LocationManager`
(GPS/network/OS-provided fused provider), which works on devices without
Google Play Services.

## Updating

When rebasing onto a newer upstream `geolocator_android`, re-apply the same
removal and verify no Google Play Services references remain under this
directory. Upstream code is MIT licensed; see `LICENSE` and `AUTHORS`.
