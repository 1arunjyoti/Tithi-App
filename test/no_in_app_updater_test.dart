// F-Droid inclusion guard: Tithi must not self-update or request package
// installation. Updates are handled by the distribution channel (F-Droid or a
// manually downloaded GitHub release) instead of in-app code.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('No in-app updater', () {
    test('manifest does not request package installs or expose update extras', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');

      expect(manifest, isNot(contains('REQUEST_INSTALL_PACKAGES')));
      expect(manifest, isNot(contains('baseBuildNumber')));
      expect(manifest, isNot(contains('.fileprovider')));
    });

    test('Gradle and MainActivity contain no update channel wiring', () {
      final gradle = _read('android/app/build.gradle.kts');
      final activity = _read(
        'android/app/src/main/kotlin/app/tithi/pro/MainActivity.kt',
      );

      expect(gradle, isNot(contains('baseBuildNumber')));
      expect(activity, isNot(contains('app.tithi.pro/app_update')));
      expect(activity, isNot(contains('installApk')));
      expect(activity, isNot(contains('canRequestPackageInstalls')));
    });

    test('updater Dart sources and UI entry points are gone', () {
      for (final path in const [
        'lib/services/app_update_service.dart',
        'lib/services/app_update/app_update_file.dart',
        'lib/services/app_update/update_apk_name.dart',
        'lib/providers/app_update_provider.dart',
        'lib/features/settings/widgets/app_update_settings.dart',
      ]) {
        expect(File(path).existsSync(), isFalse, reason: path);
      }

      expect(_read('lib/screens/settings_screen.dart'), isNot(contains('app_update_settings')));
      expect(_read('lib/screens/about_screen.dart'), isNot(contains('AppUpdateCard')));
    });

    test('F-Droid recipe discloses Tracking for online place services', () {
      final recipe = _read('docs/fdroid/app.tithi.pro.yml');

      expect(recipe, contains('AntiFeatures:'));
      expect(recipe, contains('- Tracking'));
    });
  });
}
