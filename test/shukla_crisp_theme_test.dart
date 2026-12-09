import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tithi/theme/app_theme.dart';

void main() {
  group('Crisp Daylight (Shukla) theme', () {
    testWidgets('page, ink and accent use the crisp palette', (tester) async {
      // Arrange / Act
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.shuklaTheme, home: const SizedBox.shrink()),
      );
      final theme = AppTheme.shuklaTheme;

      // Assert
      expect(theme.scaffoldBackgroundColor, AppTheme.shuklaBackground);
      expect(AppTheme.shuklaBackground, const Color(0xFFF5F5F7));
      // Scheme primary is the deep vermilion (AA small text); the bright
      // shuklaAccent survives only in festivalAccent fills/dots/display.
      expect(theme.colorScheme.primary, AppTheme.shuklaAccentDeep);
      expect(AppTheme.shuklaAccent, const Color(0xFFE84A1B));
      expect(theme.colorScheme.onSurface, AppTheme.shuklaInk);
      expect(AppTheme.shuklaInk, const Color(0xFF111113));
    });

    testWidgets('cards are opaque white, hairline-bordered and flat', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.shuklaTheme, home: const SizedBox.shrink()),
      );
      final cardTheme = AppTheme.shuklaTheme.cardTheme;
      final shape = cardTheme.shape! as RoundedRectangleBorder;

      // Act / Assert
      expect(cardTheme.color, Colors.white);
      expect(cardTheme.elevation, 0);
      expect(cardTheme.shadowColor, Colors.transparent);
      expect(shape.side.color, AppTheme.shuklaHairline);
      expect(shape.side.width, 1);
      expect(AppTheme.shuklaHairline, const Color(0xFFE5E5EA));
    });

    testWidgets('glass cards and the hero are flat white in light', (
      tester,
    ) async {
      // Arrange
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: Builder(
            builder: (innerContext) {
              context = innerContext;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // Act
      final card = AppTheme.glassmorphism(context: context);
      final border = card.border! as Border;

      // Assert
      expect(card.color, Colors.white);
      expect(card.color!.a, 1.0);
      expect(card.boxShadow, isNull);
      expect(border.top.color, AppTheme.shuklaHairline);
      expect(border.top.width, 1);
      // Sheet/detail hero surfaces stay crisp white with no ambient wash.
      expect(AppTheme.heroGradient(context), [Colors.white, Colors.white]);
      expect(AppTheme.heroGlow(context), Colors.transparent);
      // The home hero keeps a warm sunlit tint, harmonized into the
      // Shukla family: softened peach stops, warm-charcoal ink, and the
      // shared deep-vermilion accent (no separate brown/burnt-orange hues).
      expect(AppTheme.homeHeroGradient(context), const [
        Color(0xFFFFF7EE),
        Color(0xFFFFEBDC),
      ]);
      expect(AppTheme.homeHeroForeground(context), const Color(0xFF1C1917));
      expect(AppTheme.homeHeroAccent(context), AppTheme.shuklaAccentDeep);
      expect(AppTheme.homeHeroGlow(context).a, greaterThan(0));
      expect(
        AppTheme.homeHeroChipBackground(context),
        Colors.white.withValues(alpha: 0.6),
      );
    });

    testWidgets('festival glyphs carry the accent on neutral tiles', (
      tester,
    ) async {
      // Arrange
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: Builder(
            builder: (innerContext) {
              context = innerContext;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // Act / Assert
      // Fills/icons keep the bright vermilion; small text (today numerals,
      // inline metadata) uses the AA-safe deep vermilion instead.
      expect(AppTheme.festivalAccent(context), AppTheme.shuklaAccent);
      expect(AppTheme.festivalAccentText(context), AppTheme.shuklaAccentDeep);
      expect(AppTheme.shuklaAccentDeep, const Color(0xFFC2410C));
      expect(AppTheme.festivalTileBackground(context), AppTheme.shuklaTile);
      expect(
        AppTheme.calendarTodayBackground(context),
        AppTheme.shuklaTodayFill,
      );
      expect(
        AppTheme.calendarTodayForeground(context),
        AppTheme.shuklaAccentDeep,
      );
    });
  });

  group('Krishna (Editorial Celestial) theme', () {
    test('midnight-indigo surfaces and promoted amethyst primary', () {
      final theme = AppTheme.krishnaTheme;

      // Calmer midnight-indigo replaces saturated violet surfaces.
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0C0B18));
      expect(theme.colorScheme.surface, const Color(0xFF16142A));

      // Cards are opaque #16142A with a 1px #2A264A hairline, not the old
      // 60%-alpha saturated-violet fill.
      final card = theme.cardTheme;
      expect(card.color, const Color(0xFF16142A));
      expect(card.color!.a, 1.0);
      final shape = card.shape! as RoundedRectangleBorder;
      expect(shape.side.color, const Color(0xFF2A264A));
      expect(shape.side.width, 1);

      // Standard-mode primary is the luminous amethyst (was #7B2CBF,
      // ~1.5:1 on dark surfaces).
      expect(theme.colorScheme.primary, AppTheme.festivalAccentKrishna);
      expect(AppTheme.festivalAccentKrishna, const Color(0xFFC77DFF));
    });

    testWidgets('today ring, dots and moon fill use the refined accents', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.krishnaTheme,
          home: Builder(
            builder: (innerContext) {
              context = innerContext;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // Ring follows the promoted primary, not the old deep purple.
      expect(AppTheme.calendarTodayRing(context), AppTheme.festivalAccentKrishna);
      // Neon cyan softened to moonstone; moon accents go lunar champagne.
      expect(AppTheme.calendarDotKrishna, const Color(0xFF67D4E8));
      expect(AppTheme.heroMoonFillKrishna, const Color(0xFFE6D5B8));

      // Page background gradient uses the new indigo stops.
      final decoration = AppTheme.backgroundDecoration(context);
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors, const [
        Color(0xFF0C0B18),
        Color(0xFF16142A),
        Color(0xFF0C0B18),
      ]);
    });
  });

  group('Pure Dark (OLED) theme', () {
    testWidgets('today ring uses moon gold, not the warning container', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.pureDarkTheme,
          home: Builder(
            builder: (innerContext) {
              context = innerContext;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(AppTheme.calendarTodayRing(context), AppTheme.moonDiscLightB);
      expect(AppTheme.moonDiscLightB, const Color(0xFFFFB74D));
    });
  });
}
