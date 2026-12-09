import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/features/hero/domain/hero_content.dart';
import 'package:tithi/l10n/app_localizations.dart';
import 'package:tithi/models/festival.dart';
import 'package:tithi/models/festival_region.dart';
import 'package:tithi/models/hindu_month_system.dart';
import 'package:tithi/models/panchang_data.dart';
import 'package:tithi/providers/calendar_provider.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  PanchangData day({
    int tithiNumber = 7,
    String paksha = 'Shukla',
    double rawTithi = 7.5,
    String masa = 'Shravana',
    DateTime? transitionTime,
    int? transitionTithiIndex,
    List<Festival> festivals = const [],
  }) {
    return PanchangData(
      date: DateTime(2026, 9, 14),
      rawTithi: rawTithi,
      tithiNumber: tithiNumber,
      tithiName: '',
      paksha: paksha,
      masa: masa,
      festivals: festivals,
      tithiTransitionTime: transitionTime,
      transitionTithiIndex: transitionTithiIndex,
    );
  }

  HeroContent content(
    PanchangData panchang, {
    AppCalendarSystem primary = AppCalendarSystem.gregorian,
    AppCalendarSystem secondary = AppCalendarSystem.hindu,
    bool isToday = true,
    double? liveRawTithi,
  }) {
    return heroContentData(
      panchang: panchang,
      l10n: l10n,
      primarySystem: primary,
      secondarySystem: secondary,
      monthSystem: HinduMonthSystem.amanta,
      bengali: null,
      useBengaliScript: false,
      isToday: isToday,
      liveRawTithi: liveRawTithi,
    );
  }

  Festival festival(String name, {String image = '', int? priority}) {
    return Festival(
      id: name,
      name: name,
      category: 'major',
      nameRegional: NameRegional(nameEnglish: name),
      visuals: Visuals(image: image),
      purpose: const Purpose(description: ''),
      panchangRules: const PanchangRules(
        masa: '',
        paksha: 'Shukla',
        tithi: 1,
        conditions: '',
      ),
      rituals: const Rituals(steps: []),
      media: const Media(),
      displayPriority: priority,
    );
  }

  group('heroArtworks', () {
    test('returns every distinct image, headline first', () {
      // Arrange: B outranks A; C ships no artwork.
      final panchang = day(
        festivals: [
          festival('B', image: 'b.webp', priority: 2),
          festival('A', image: 'a.webp', priority: 1),
          festival('C'),
        ],
      );

      // Act
      final artworks = heroArtworks(panchang);

      // Assert
      expect(artworks, [
        (source: 'a.webp', label: 'A'),
        (source: 'b.webp', label: 'B'),
      ]);
    });

    test('collapses festivals that share one image', () {
      // Arrange: the five Durga Puja entries all point at one file.
      final panchang = day(
        festivals: [
          festival('Durga Puja- Shashthi', image: 'durga.webp', priority: 1),
          festival('Durga Puja- Saptami', image: 'durga.webp', priority: 2),
        ],
      );

      // Act
      final artworks = heroArtworks(panchang);

      // Assert
      expect(artworks, [(source: 'durga.webp', label: 'Durga Puja- Shashthi')]);
    });

    test('keeps art when the headline festival has none', () {
      // Arrange: the ranked festival is text-only, a lower one has a picture.
      final panchang = day(
        festivals: [
          festival('Headline', priority: 1),
          festival('Illustrated', image: 'art.webp', priority: 2),
        ],
      );

      // Act
      final artworks = heroArtworks(panchang);

      // Assert
      expect(artworks, [(source: 'art.webp', label: 'Illustrated')]);
    });

    test('empty day yields no artwork', () {
      expect(heroArtworks(day()), isEmpty);
    });

    test('selected region leads the artwork deck over higher priority', () {
      // Arrange: the pan-India festival outranks the regional one.
      final panchang = day(
        festivals: [
          festival('PanIndia', image: 'india.webp', priority: 1),
          const Festival(
            id: 'Regional',
            name: 'Regional',
            category: 'major',
            nameRegional: NameRegional(nameEnglish: 'Regional'),
            visuals: Visuals(image: 'regional.webp'),
            purpose: Purpose(description: ''),
            panchangRules: PanchangRules(
              masa: '',
              paksha: 'Shukla',
              tithi: 1,
              conditions: '',
            ),
            rituals: Rituals(steps: []),
            media: Media(),
            displayPriority: 9,
            regions: ['east'],
          ),
        ],
      );

      // Act
      final artworks = heroArtworks(panchang, region: FestivalRegion.east);

      // Assert
      expect(artworks, [
        (source: 'regional.webp', label: 'Regional'),
        (source: 'india.webp', label: 'PanIndia'),
      ]);
    });
  });

  group('HeroContent tag line', () {
    test('collapses to Today when both systems match', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(panchang, secondary: AppCalendarSystem.gregorian);

      // Assert
      expect(c.tagLabel, equals(l10n.today));
    });

    test('shows Selected for browsed dates', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(
        panchang,
        secondary: AppCalendarSystem.gregorian,
        isToday: false,
      );

      // Assert
      expect(c.tagLabel, equals(l10n.selected));
    });

    test('gregorian primary tag carries the compact date', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(panchang);

      // Assert
      expect(c.tagLabel, startsWith('${l10n.today} · '));
      expect(c.tagLabel, contains('2026'));
    });
  });

  group('HeroContent transition chips', () {
    test('no transition means no chips', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(panchang);

      // Assert
      expect(panchang.hasTithiTransition, isFalse);
      expect(c.chips, isEmpty);
      expect(c.artworks, isEmpty);
    });

    test('exiting transition yields a next-tithi chip with highlight', () {
      // Arrange: Saptami prevailing, Ashtami (index 8) takes over intraday.
      final panchang = day(
        transitionTime: DateTime(2026, 9, 14, 13, 2),
        transitionTithiIndex: 8,
      );

      // Act
      final c = content(panchang);

      // Assert
      expect(panchang.transitionExitsLabel, isTrue);
      expect(c.chips, hasLength(1));
      expect(c.chips.single.highlight, equals(l10n.tithiAshtami));
      expect(c.chips.single.inlineIcon, isTrue);
    });

    test('entered transition states when the tithi began', () {
      // Arrange: label already flipped to Ashtami (index 8 == 8).
      final panchang = day(
        tithiNumber: 8,
        transitionTime: DateTime(2026, 9, 14, 13, 2),
        transitionTithiIndex: 8,
      );

      // Act
      final c = content(panchang);

      // Assert
      expect(panchang.hasTithiTransition, isTrue);
      expect(panchang.transitionExitsLabel, isFalse);
      expect(c.chips, hasLength(1));
      expect(c.chips.single.highlight, isNull);
      expect(c.chips.single.text, contains(l10n.tithiAshtami));
    });
  });

  group('HeroContent secondary line', () {
    test('none secondary leaves weekday alone', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(panchang, secondary: AppCalendarSystem.none);

      // Assert
      expect(c.secondaryKind, equals(HeroSecondaryKind.none));
      expect(c.secondaryText, isNull);
      expect(c.weekday, isNotEmpty);
    });

    test('bengali secondary formats the resolved date', () {
      // Arrange
      final panchang = day();

      // Act
      final c = heroContentData(
        panchang: panchang,
        l10n: l10n,
        primarySystem: AppCalendarSystem.gregorian,
        secondarySystem: AppCalendarSystem.bengali,
        monthSystem: HinduMonthSystem.amanta,
        bengali: (day: 30, month: 'Bhadro', year: 1433),
        useBengaliScript: false,
        isToday: true,
      );

      // Assert
      expect(c.secondaryKind, equals(HeroSecondaryKind.bengali));
      expect(c.secondaryText, equals('30 Bhadro'));
    });

    test('illumination percent carries one decimal', () {
      // Arrange
      final panchang = day();

      // Act
      final c = content(panchang);

      // Assert
      expect(c.illuminationPct, matches(RegExp(r'^\d+\.\d$')));
      expect(c.title, contains(l10n.tithiSaptami));
      expect(c.subLabel, contains(l10n.waxing));
    });

    test(
      'live raw tithi overrides the frozen sunrise fraction (Dec 9 wrap)',
      () {
        // Arrange: Dec 9 2026 sunrise fell inside Amavasya (raw 30.99, ending
        // 06:21); the live label already flipped to Shukla Pratipada, but
        // rawTithi stays pinned at the sunrise value by design.
        final base = PanchangData.fromRawTithi(
          date: DateTime(2026, 12, 9),
          rawTithi: 30.99,
          masa: 'Margashirsha',
          allFestivals: [],
          sunrise: DateTime(2026, 12, 9, 6, 15),
          tithiTransitionTime: DateTime(2026, 12, 9, 6, 21),
          transitionTithiIndex: 1,
        );
        final flipped = base.withLiveLabel(DateTime(2026, 12, 9, 18));

        // Act: evening of Dec 9 the true fractional tithi is ~1.8 (waxing).
        final live = content(flipped, liveRawTithi: 1.8);
        final frozen = content(flipped);

        // Assert: live input drives the disc and the waxing word; without
        // it the udaya fraction stays frozen at sunrise (the old bug).
        expect(flipped.tithiName, equals('Pratipada'));
        expect(live.illumination, closeTo((1.8 - 1) / 15, 1e-9));
        expect(live.illuminationPct, equals('5.3'));
        expect(live.isShukla, isTrue);
        expect(live.subLabel, contains(l10n.waxing));
        expect(frozen.illumination, closeTo((31 - 30.99) / 15, 1e-9));
      },
    );
  });
}
