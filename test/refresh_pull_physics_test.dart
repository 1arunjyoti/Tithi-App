import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tithi/core/gestures/refresh_pull_physics.dart';

void main() {
  testWidgets('home refresh needs a deliberate long pull to arm', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var refreshCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {
              refreshCalls++;
            },
            child: const CustomScrollView(
              physics: RefreshPullScrollPhysics(),
              slivers: [SliverToBoxAdapter(child: SizedBox(height: 2000))],
            ),
          ),
        ),
      ),
    );

    // A casual pull is damped to 45% and does not reach the 25% viewport
    // arming threshold (~200dp on an 800dp viewport).
    await tester.dragFrom(const Offset(200, 100), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(refreshCalls, equals(0));

    // A deliberate long pull still triggers the refresh.
    await tester.dragFrom(const Offset(200, 100), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(refreshCalls, equals(1));
  });
}
