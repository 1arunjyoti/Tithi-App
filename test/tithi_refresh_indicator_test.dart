import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tithi/core/gestures/refresh_pull_physics.dart';
import 'package:tithi/theme/app_theme.dart';
import 'package:tithi/widgets/tithi_refresh_indicator.dart';

Widget _testApp({
  required Future<void> Function() onRefresh,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.shuklaTheme,
    builder: disableAnimations
        ? (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          )
        : null,
    home: Scaffold(
      body: TithiRefreshIndicator(
        onRefresh: onRefresh,
        semanticsLabel: 'Refresh Location',
        child: const CustomScrollView(
          physics: RefreshPullScrollPhysics(),
          slivers: [SliverToBoxAdapter(child: SizedBox(height: 2000))],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the slim progress line instead of a round spinner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final semantics = tester.ensureSemantics();

    final gate = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      _testApp(
        onRefresh: () {
          calls++;
          return gate.future;
        },
      ),
    );

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsNothing);

    await tester.dragFrom(const Offset(200, 100), const Offset(0, 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(calls, equals(1));
    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsOneWidget);
    // The line owns its own slot: the first card starts below it, never
    // underneath the painted line.
    final lineRect = tester.getRect(
      find.byKey(const ValueKey('tithiRefreshLine')),
    );
    final scrollRect = tester.getRect(find.byType(CustomScrollView));
    expect(scrollRect.top, greaterThanOrEqualTo(lineRect.bottom));
    expect(find.bySemanticsLabel('Refresh Location'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsNothing);
    semantics.dispose();
  });

  testWidgets('a casual pull does not trigger or keep the progress line', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var calls = 0;
    await tester.pumpWidget(
      _testApp(
        onRefresh: () async {
          calls++;
        },
      ),
    );

    await tester.dragFrom(const Offset(200, 100), const Offset(0, 350));
    await tester.pumpAndSettle();

    expect(calls, equals(0));
    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsNothing);
  });

  testWidgets('Reduce Motion keeps the progress line static while refreshing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final gate = Completer<void>();
    await tester.pumpWidget(
      _testApp(disableAnimations: true, onRefresh: () => gate.future),
    );

    await tester.dragFrom(const Offset(200, 100), const Offset(0, 600));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tithiRefreshLine')), findsNothing);
  });
}
