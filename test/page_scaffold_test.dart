import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/theme/app_theme.dart';
import 'package:tithi/widgets/page_scaffold.dart';

/// Marks the page content so the shell's wrappers can be read as its
/// ancestors (the app bar brings its own `SafeArea`, so a global `find.byType`
/// would match that one too).
const Key bodyKey = Key('page-body');

Finder _ancestorsOfBody(Finder matching) =>
    find.ancestor(of: find.byKey(bodyKey), matching: matching);

/// The ambient background, painted inside its own [RepaintBoundary].
Finder _isolatedBackground() => find.descendant(
  of: find.byType(PageScaffold),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is RepaintBoundary &&
        widget.child is Container &&
        (widget.child! as Container).decoration is BoxDecoration,
  ),
);

void main() {
  group('PageScaffold', () {
    testWidgets('paints behind the bar and the gesture handle by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: const PageScaffold(body: SizedBox.shrink(key: bodyKey)),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.extendBodyBehindAppBar, isTrue);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.automaticallyImplyLeading, isFalse);
      expect(appBar.backgroundColor, Colors.transparent);
      expect(appBar.elevation, 0);

      // Background in its own boundary, so the gradient does not repaint on
      // every scroll frame.
      expect(_isolatedBackground(), findsOneWidget);

      // The gradient has to reach the gesture handle, so the safe area only
      // claims the top/side insets and the scroll view pads its own last row.
      final safeArea = tester.widget<SafeArea>(
        _ancestorsOfBody(find.byType(SafeArea)),
      );
      expect(safeArea.bottom, isFalse);
    });

    testWidgets('form-style shell keeps the body below the bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: const PageScaffold(
            extendBodyBehindAppBar: false,
            body: SizedBox.shrink(key: bodyKey),
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.extendBodyBehindAppBar, isFalse);

      // Nothing sits behind the bar, so there is no inset to avoid.
      expect(_ancestorsOfBody(find.byType(SafeArea)), findsNothing);

      // The background is still painted, but as a plain wrapper around the
      // body instead of an isolated layer behind it.
      expect(_isolatedBackground(), findsNothing);
      expect(
        _ancestorsOfBody(
          find.byWidgetPredicate(
            (widget) => widget is Container && widget.decoration != null,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('edge-to-edge shell adds no background and no safe area', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: const PageScaffold(
            background: false,
            safeArea: false,
            body: SizedBox.shrink(key: bodyKey),
          ),
        ),
      );

      // The map/canvas paints its own surface; a shell background would hide
      // it and a safe area would inset it off the screen edges.
      expect(_ancestorsOfBody(find.byType(SafeArea)), findsNothing);
      expect(_isolatedBackground(), findsNothing);
      expect(
        _ancestorsOfBody(
          find.byWidgetPredicate(
            (widget) => widget is Container && widget.decoration != null,
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('centerTitle overrides the theme only when supplied', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: const PageScaffold(body: SizedBox.shrink(key: bodyKey)),
        ),
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: const PageScaffold(
            centerTitle: false,
            body: SizedBox.shrink(key: bodyKey),
          ),
        ),
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isFalse);
    });

    testWidgets('hides on downward scroll and returns on upward scroll', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      expect(tester.getRect(find.byType(AppBar)).top, 0);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));

      await tester.drag(find.byType(ListView), const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).top, 0);
    });

    testWidgets('the bar tracks the finger instead of animating on a timer', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      // Hide it fully first.
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));

      // A partial upward drag, held: the bar must be part-way in, not snapped
      // to either end. (The bar is 56dp tall here, so 30dp is just over half.)
      final gesture = await tester.startGesture(const Offset(200, 500));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();

      final top = tester.getRect(find.byType(AppBar)).top;
      expect(top, greaterThan(-56));
      expect(top, lessThan(0));

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a hidden bar leaves no blank band above the body', (
      tester,
    ) async {
      // A real status bar: the body must stop below it, not below the bar.
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      // The bar is laid out under the status bar: 56dp of toolbar below 24dp.
      expect(tester.getRect(find.byType(AppBar)).height, 80);
      expect(tester.getRect(find.byType(Scrollable)).top, 80);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();

      // Bar gone, body at y=0 under the transparent status bar: no blank
      // strip left where the bar used to be.
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));
      expect(tester.getRect(find.byType(Scrollable)).top, 0);

      await tester.drag(find.byType(ListView), const Offset(0, 100));
      await tester.pumpAndSettle();

      // Returning the bar re-insets the body below it.
      expect(tester.getRect(find.byType(Scrollable)).top, 80);
    });

    testWidgets('a scrim fades in behind the status bar when the bar hides', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      final scrim = find.byKey(const ValueKey('status-bar-scrim'));
      // The scrim only covers the status bar plus its fade, and stays out of
      // the way while the bar is up (content is below it then).
      expect(tester.getSize(scrim).height, 24 + 12);
      expect(tester.widget<Opacity>(scrim).opacity, 0);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(tester.widget<Opacity>(scrim).opacity, 1);
    });

    testWidgets('a small upward nudge does not spring the bar back', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));

      // 20dp of upward travel is under half a bar height, so the settle puts
      // the bar back down instead of flickering it in.
      await tester.drag(
        find.byType(ListView),
        const Offset(0, 20),
        touchSlopY: 0,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));
    });

    testWidgets('a jump back to the top brings the bar back', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).bottom, lessThanOrEqualTo(0));

      // Re-tap / "jump to today" is a programmatic scroll, not a drag; the bar
      // must still come back once the list is at the top again.
      tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBar)).top, 0);
    });

    testWidgets('a header folds away with the bar instead of leaving a band', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);

      const headerKey = Key('page-header');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: PageScaffold(
            hideAppBarOnScroll: true,
            header: const SizedBox(
              key: headerKey,
              height: 60,
              child: Text('Chips'),
            ),
            body: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  SizedBox(height: 80, child: Text('Row $index')),
            ),
          ),
        ),
      );

      // Header under the bar, list under the header.
      expect(tester.getRect(find.byKey(headerKey)).top, 80);
      expect(tester.getRect(find.byType(Scrollable)).top, 140);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();

      // Both are gone: the list starts at the top edge, under the status bar,
      // with no header slot or status-bar strip holding space above it.
      expect(tester.getRect(find.byType(Scrollable)).top, 0);

      await tester.drag(find.byType(ListView), const Offset(0, 100));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byKey(headerKey)).top, 80);
      expect(tester.getRect(find.byType(Scrollable)).top, 140);
    });

    testWidgets('forwards the app bar chrome and the drawer callback', (
      tester,
    ) async {
      bool? drawerOpened;
      var backTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.shuklaTheme,
          home: DefaultTabController(
            length: 1,
            child: PageScaffold(
              title: const Text('Title'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => backTaps++,
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () {},
                ),
              ],
              bottom: const TabBar(tabs: [Tab(text: 'One')]),
              drawer: const Drawer(),
              onDrawerChanged: (isOpened) => drawerOpened = isOpened,
              body: const SizedBox.shrink(key: bodyKey),
            ),
          ),
        ),
      );

      expect(find.text('Title'), findsOneWidget);
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      expect(backTaps, 1);

      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      expect(drawerOpened, isTrue);
    });
  });
}
