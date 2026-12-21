import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/widgets/responsive_layout.dart';

// A rotated phone is wide but short (e.g. 915x412dp). Width-only breakpoints
// classified it as a tablet, so home squeezed a permanent 280dp sidebar into
// the ~400dp-tall viewport and the content column under it. The tablet layout
// now also requires a tablet-sized shortest side; landscape phones stay on
// the compact layout with their content width capped instead of full-bleed.
void main() {
  group('screenTypeForSize', () {
    test('landscape phone is mobile, not tablet', () {
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(915, 412)),
        ScreenType.mobile,
      );
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(844, 390)),
        ScreenType.mobile,
      );
    });

    test('landscape tablet keeps the tablet layout', () {
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(1180, 820)),
        ScreenType.tablet,
      );
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(900, 600)),
        ScreenType.tablet,
      );
    });

    test('portrait sizes are unchanged', () {
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(400, 800)),
        ScreenType.mobile,
      );
      // Tablet portrait is below the 900dp width breakpoint, as before.
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(800, 1180)),
        ScreenType.mobile,
      );
    });

    test('wide desktop still needs a tablet-sized shortest side', () {
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(1280, 800)),
        ScreenType.desktop,
      );
      expect(
        ResponsiveLayout.screenTypeForSize(const Size(1280, 412)),
        ScreenType.mobile,
      );
    });
  });

  group('isLandscapePhoneSize', () {
    test('only wide-and-short windows qualify', () {
      expect(
        ResponsiveLayout.isLandscapePhoneSize(const Size(915, 412)),
        isTrue,
      );
      expect(
        ResponsiveLayout.isLandscapePhoneSize(const Size(400, 800)),
        isFalse,
      );
      expect(
        ResponsiveLayout.isLandscapePhoneSize(const Size(1180, 820)),
        isFalse,
      );
    });
  });

  group('context helpers', () {
    Future<({bool tabletOrLarger, bool landscapePhone, double maxWidth})> probe(
      WidgetTester tester,
      Size physicalSize,
    ) async {
      tester.view.physicalSize = physicalSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      late ({bool tabletOrLarger, bool landscapePhone, double maxWidth}) seen;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              seen = (
                tabletOrLarger: ResponsiveLayout.isTabletOrLarger(context),
                landscapePhone: ResponsiveLayout.isLandscapePhone(context),
                maxWidth: ResponsiveLayout.maxContentWidth(context),
              );
              return const SizedBox.expand();
            },
          ),
        ),
      );
      return seen;
    }

    testWidgets('landscape phone: compact layout, capped content', (
      tester,
    ) async {
      final seen = await probe(tester, const Size(915, 412));
      expect(seen.tabletOrLarger, isFalse);
      expect(seen.landscapePhone, isTrue);
      expect(seen.maxWidth, 800);
    });

    testWidgets('landscape tablet: sidebar layout, no phone cap', (
      tester,
    ) async {
      final seen = await probe(tester, const Size(1180, 820));
      expect(seen.tabletOrLarger, isTrue);
      expect(seen.landscapePhone, isFalse);
      expect(seen.maxWidth, 800);
    });

    testWidgets('portrait phone: compact layout, full-bleed content', (
      tester,
    ) async {
      final seen = await probe(tester, const Size(400, 800));
      expect(seen.tabletOrLarger, isFalse);
      expect(seen.landscapePhone, isFalse);
      expect(seen.maxWidth, double.infinity);
    });
  });
}
