// F-Droid check-apk guard: the APK must not contain proprietary Google
// Play Core classes (com.google.android.play.core.*). Flutter's embedding
// pulls Play Core transitively for deferred components (unused here);
// a blanket ProGuard keep on io.flutter.** pins the deferred-component
// manager and drags those classes into the dex, which fdroiddata's
// `check apk` scanner rejects as critical. Keep the exclusion and the
// narrowed keeps in place.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('No Play Core in the APK', () {
    test('Gradle excludes the com.google.android.play group', () {
      final gradle = _read('android/app/build.gradle.kts');
      expect(gradle, contains('exclude(group = "com.google.android.play")'));
    });

    test('dependency metadata signing block is disabled', () {
      final gradle = _read('android/app/build.gradle.kts');
      // AGP writes a Google-encrypted DependencyInfoBlock (0x504B4453) into
      // the APK signing block; fdroid scanner flags it as an extra signing
      // block problem and check-apk exits non-zero even with no code
      // findings. Keep it out of APKs and bundles.
      expect(gradle, contains('includeInApk = false'));
      expect(gradle, contains('includeInBundle = false'));
    });

    test('ProGuard does not blanket-keep Flutter embedding classes', () {
      final proguard = _read('android/app/proguard-rules.pro');
      expect(proguard, isNot(contains('-keep class io.flutter.**')));
      expect(proguard, isNot(contains('-keep class io.flutter.embedding.**')));
      expect(
        proguard,
        contains('-keep class io.flutter.plugins.GeneratedPluginRegistrant'),
      );
      expect(proguard, contains('-dontwarn com.google.android.play.core.**'));
    });
  });
}
