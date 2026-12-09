import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/features/countdown/providers/countdown_providers.dart';
import 'package:tithi/models/festival.dart';
import 'package:tithi/providers/accessibility_provider.dart';
import 'package:tithi/theme/app_theme.dart';
import 'package:tithi/widgets/festival_countdown_card.dart';
import 'package:tithi/widgets/inset_row_divider.dart';

class _NoHapticsNotifier extends AccessibilityNotifier {
  @override
  AccessibilityState build() => const AccessibilityState(hapticFeedback: false);
}

Festival _festival(String id, String name) => Festival(
  id: id,
  name: name,
  category: 'major',
  nameRegional: NameRegional(nameEnglish: name),
  visuals: const Visuals(),
  purpose: const Purpose(description: 'Test description'),
  panchangRules: const PanchangRules(
    masa: '',
    paksha: 'Shukla',
    tithi: 1,
    conditions: '',
  ),
  rituals: const Rituals(steps: []),
  media: const Media(),
);

FestivalCountdownTarget _target({
  required String id,
  required String title,
  required int days,
}) {
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, now.day).add(Duration(days: days));
  return FestivalCountdownTarget(
    id: id,
    title: title,
    festival: _festival(id, title),
    date: day,
    daysRemaining: days,
  );
}

void main() {
  Future<void> pumpCard(
    WidgetTester tester,
    List<FestivalCountdownTarget> targets,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeFestivalCountdownTargetsProvider.overrideWith(
            (ref) async => targets,
          ),
          accessibilityProvider.overrideWith(_NoHapticsNotifier.new),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: FestivalCountdownCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('countdown rows sit flush on the base card', (tester) async {
    // Arrange
    await pumpCard(tester, [
      _target(id: 'diwali', title: 'Diwali', days: 130),
      _target(id: 'holi', title: 'Holi', days: 200),
      _target(id: 'pongal', title: 'Pongal', days: 260),
    ]);

    // Assert: one hairline between 3 rows, none after the last. The indent
    // clears the row's own horizontal inset, so the divider starts under
    // the text column (now at the row's leading edge).
    expect(find.byType(InsetRowDivider), findsNWidgets(2));
    for (final divider in tester.widgetList<InsetRowDivider>(
      find.byType(InsetRowDivider),
    )) {
      expect(
        divider.leadingInset,
        FestivalCountdownTile.textColumnInset + AppTheme.homeCardRowInset,
      );
      // Both sides follow the entries' horizontal padding: the rule ends
      // where the row content (pill/chevron) ends, not at the card edge.
      expect(divider.trailingInset, AppTheme.homeCardRowInset);
    }

    // Assert: the embedded row carries no surface of its own, and its
    // horizontal inset plus the base card's 4dp side padding add up to the
    // heading's 16dp gutter, so its title aligns with the heading.
    final surface = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(InkWell).first,
            matching: find.byType(Container),
          )
          .first,
    );
    expect(surface.decoration, isNull);
    final padding = surface.padding! as EdgeInsets;
    expect(padding.left, AppTheme.homeCardRowInset);
    expect(padding.right, AppTheme.homeCardRowInset);
    expect(padding.top, greaterThan(0));

    final header = tester.getTopLeft(find.text('Festival Countdowns'));
    final title = tester.getTopLeft(find.text('Diwali'));
    expect(title.dx, closeTo(header.dx, 0.5));
  });

  testWidgets(
    'tinted pill badge sits at the right edge with tabular days count',
    (tester) async {
      // Arrange: one far-future target, embedded (home card) row.
      await pumpCard(tester, [
        _target(id: 'durga_puja', title: 'Durga Puja', days: 300),
      ]);

      // Assert: no bulky leading square badge remains; the days render as
      // a tinted-accent pill reading "300 days" (full word, not "300d")
      // on the right side of the row, tabular.
      final pillText = find.text('300 days');
      expect(pillText, findsOneWidget);
      final tile = tester.getRect(find.byType(FestivalCountdownTile).first);
      final pill = tester.getRect(pillText);
      expect(pill.center.dx, greaterThan(tile.center.dx));
      expect(pill.right, lessThan(tile.right));
      final style = tester.widget<Text>(pillText).style!;
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      // Tinted accent fill (not solid) with AA-safe text-depth accent at
      // label size: the count stays clear without shouting over the title.
      expect(style.fontSize, lessThan(20));
      final context = tester.element(pillText);
      final accent = AppTheme.festivalAccent(context);
      expect(style.color, AppTheme.festivalAccentText(context));
      final pillDecoration = tester
          .widget<Container>(
            find
                .ancestor(
                  of: pillText,
                  matching: find.byType(Container),
                )
                .first,
          )
          .decoration! as BoxDecoration;
      expect(
        pillDecoration.color,
        accent.withValues(alpha: 0.06),
      );
      // Title is the leading element now, at the row's left edge.
      final title = tester.getRect(find.text('Durga Puja'));
      expect(title.left, lessThan(pill.left));
    },
  );

  testWidgets(
    'standalone tile swipes: right-to-left pins, left-to-right deletes',
    (tester) async {
      var pinned = false;
      var removed = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accessibilityProvider.overrideWith(_NoHapticsNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.shuklaTheme,
            home: Scaffold(
              body: FestivalCountdownTile(
                target: _target(id: 'durga_puja', title: 'Durga Puja', days: 300),
                showActions: true,
                onToggleHome: () => pinned = true,
                onRemove: () => removed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No pin/delete buttons occupy the row any more; the title column
      // is only beside the pill.
      expect(find.byIcon(Icons.home_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      final pill = tester.getRect(find.text('300 days'));
      final title = tester.getRect(find.text('Durga Puja'));
      expect(title.right, lessThanOrEqualTo(pill.left));

      // Swipe right-to-left (endToStart) pins; item stays (toggle). The
      // 300dp drag on the 800dp test surface only clears the lowered
      // 0.25 dismiss threshold (200dp), not the 0.4 default (320dp).
      await tester.drag(
        find.byType(FestivalCountdownTile),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(pinned, isTrue);
      expect(removed, isFalse);

      // Swipe left-to-right (startToEnd) deletes.
      await tester.drag(
        find.byType(FestivalCountdownTile),
        const Offset(300, 0),
      );
      await tester.pumpAndSettle();
      expect(removed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pinned standalone tile shows a filled home indicator', (
    tester,
  ) async {
    Future<void> pump({required bool pinned}) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          accessibilityProvider.overrideWith(_NoHapticsNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: Scaffold(
            body: FestivalCountdownTile(
              target: _target(id: 'durga_puja', title: 'Durga Puja', days: 300),
              showActions: true,
              isPinnedToHome: pinned,
              onToggleHome: () {},
              onRemove: () {},
            ),
          ),
        ),
      ),
    );

    // Pinned: filled home glyph beside the pill, scannable in a long list.
    await pump(pinned: true);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);

    // Unpinned: no indicator (absence is the tell; swipe reveals outline).
    await pump(pinned: false);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.home_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('countdown rows keep a comfortable tap target', (tester) async {
    // Arrange
    await pumpCard(tester, [
      _target(id: 'diwali', title: 'Diwali', days: 130),
      _target(id: 'holi', title: 'Holi', days: 200),
    ]);

    // Assert: title/date column plus row padding clears 48dp comfortably.
    for (final element in find.byType(FestivalCountdownTile).evaluate()) {
      expect(element.size!.height, greaterThanOrEqualTo(48));
    }
  });
}
