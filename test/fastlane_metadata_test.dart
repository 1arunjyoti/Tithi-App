// F-Droid store-metadata guard: fdroiddata pulls the listing from
// fastlane/metadata/android/en-US/ in this repo. Keep the contract valid:
// short description < 80 chars with no trailing dot, full description
// <= 4000 chars, a real 512x512 icon, phone screenshots, a changelog per
// published split-ABI versionCode (<= 500 chars), and the asset-license
// audit documenting every bundled non-code asset.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _base = 'fastlane/metadata/android/en-US';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('F-Droid fastlane metadata', () {
    test('title, short and full descriptions satisfy F-Droid limits', () {
      final title = _read('$_base/title.txt').trim();
      expect(title, isNotEmpty);
      expect(title.length, lessThanOrEqualTo(50));

      final short = _read('$_base/short_description.txt').trim();
      expect(short.length, lessThan(80));
      expect(short.endsWith('.'), isFalse);

      final full = _read('$_base/full_description.txt').trim();
      expect(full.length, greaterThan(200));
      expect(full.length, lessThanOrEqualTo(4000));
      // The Tracking anti-feature is declared in the recipe; the listing
      // must disclose the network behaviour behind it.
      expect(full, contains('Nominatim'));
      expect(full, contains('OpenStreetMap'));
    });

    test('icon is a real 512x512 PNG', () {
      final bytes = File('$_base/images/icon.png').readAsBytesSync();
      expect(bytes.length, greaterThan(1024));
      // PNG signature + IHDR width/height (big-endian at offsets 16/20).
      expect(bytes.sublist(0, 8), containsAllInOrder([137, 80, 78, 71]));
      int be32(int offset) =>
          (bytes[offset] << 24) |
          (bytes[offset + 1] << 16) |
          (bytes[offset + 2] << 8) |
          bytes[offset + 3];
      expect(be32(16), 512);
      expect(be32(20), 512);
    });

    test('phone screenshots exist and are non-empty PNGs', () {
      final dir = Directory('$_base/images/phoneScreenshots');
      expect(dir.existsSync(), isTrue);
      final files = dir.listSync().whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(files.length, greaterThanOrEqualTo(3));
      for (final file in files) {
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(10000), reason: file.path);
        expect(bytes.sublist(0, 4), [137, 80, 78, 71], reason: file.path);
      }
    });

    test('changelog exists for each published split-ABI versionCode', () {
      // Published split-ABI codes: 0.9.26 = 2055/4055, 0.9.27 = 2056/4056,
      // 0.9.28 = 2057/4057, 0.9.29 = 2058/4058, 0.9.30 = 2059/4059 (all
      // *1000 scheme), 0.9.31 = 602/603 (*10 scheme, fdroiddata !62619).
      for (final code in [
        '2055', '4055', '2056', '4056', '2057', '4057', '2058', '4058',
        '2059', '4059', '602', '603',
        '612', '613', '622', '623',
      ]) {
        final file = File('$_base/changelogs/$code.txt');
        expect(file.existsSync(), isTrue, reason: code);
        final body = file.readAsStringSync().trim();
        expect(body, isNotEmpty);
        expect(body.length, lessThanOrEqualTo(500), reason: code);
      }
    });

    test('asset license audit covers every bundled asset class', () {
      final audit = _read('docs/ASSET_LICENSES.md');
      for (final needle in [
        'Swiss Ephemeris',
        'SIL Open Font License',
        'india_boundary.geojson',
        'cities.json',
        'shlokas.json',
        'festival',
        'AGPL',
      ]) {
        expect(audit, contains(needle), reason: needle);
      }
    });
  });
}
