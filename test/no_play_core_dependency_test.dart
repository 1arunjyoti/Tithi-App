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

    test('ABI split version codes follow the *10 + digit scheme', () {
      final gradle = _read('android/app/build.gradle.kts');
      // Maintainer-requested scheme (fdroiddata !62619): final code =
      // base * 10 + abiDigit (arm64-v8a=2, x86_64=3), matching the
      // recipe's VercodeOperation. Flutter's native *1000 codes are
      // overridden in the variant API, after Flutter's own callback.
      expect(gradle, contains('"arm64-v8a" to 2'));
      expect(gradle, contains('"x86_64" to 3'));
      expect(gradle, contains('* 10 +'));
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
