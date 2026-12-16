// Privacy-disclosure guard: the in-app privacy policy (all locales), its
// code fallbacks, and the store listing must disclose the online OpenStreetMap
// behaviour behind the F-Droid Tracking label — coordinates sent to Nominatim
// for reverse geocoding, typed place names for search, and tile viewports.
// The previous texts falsely claimed location data was "never shared with
// third parties" and that the app "works completely offline" without
// qualification; keep those absolutes out.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(_read('lib/l10n/app_$locale.arb')) as Map<String, dynamic>;

void main() {
  group('Privacy disclosure honesty', () {
    test('every locale discloses Nominatim/OpenStreetMap place lookup', () {
      for (final locale in ['en', 'hi', 'bn', 'sa']) {
        final arb = _arb(locale);
        final location = arb['privacyLocationDesc'] as String;
        expect(location, contains('Nominatim'), reason: locale);
        expect(location, contains('OpenStreetMap'), reason: locale);
        final data = arb['privacyYourDataDesc'] as String;
        expect(data, contains('OpenStreetMap'), reason: locale);
      }
    });

    test('English texts carry none of the old absolute claims', () {
      final en = _arb('en');
      final joined = [
        en['privacyYourDataDesc'],
        en['privacyLocationDesc'],
        en['privacyOfflineDesc'],
        _read('lib/screens/privacy_policy_screen.dart'),
      ].join('\n');
      for (final falseClaim in [
        'never shared with third parties',
        'never shared with third parties or stored on our servers',
        'We do not collect, store, or transmit your personal data to any '
            'external servers',
        'works completely offline after the initial download',
        'The app works completely offline.',
      ]) {
        expect(joined, isNot(contains(falseClaim)), reason: falseClaim);
      }
      // Core-offline is the honest, scoped claim.
      expect(joined, contains('core Panchang'));
      // Online lookup is opt-in: the texts must say it defaults off.
      expect(joined, contains('off by default'));
      expect(en['lastUpdated'], contains('December 2026'));
    });

    test('store listing festival count and offline wording are accurate', () {
      final full =
          _read('fastlane/metadata/android/en-US/full_description.txt');
      expect(full, contains('128 festivals'));
      expect(full, isNot(contains('108 festivals')));
      expect(full, contains('Core Panchang works fully offline'));
    });
  });
}
