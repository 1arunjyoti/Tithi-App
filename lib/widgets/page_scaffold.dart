import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/app_motion.dart';

/// The one page shell for a full-screen route or tab.
///
/// Eleven screens used to spell out the same four things by hand - a
/// transparent `AppBar` with `automaticallyImplyLeading: false`, the
/// `extendBodyBehindAppBar` flag, a `RepaintBoundary` around the ambient
/// background, and a `SafeArea(bottom: false)` so the gradient paints behind
/// the gesture handle - and each was free to get one of them slightly wrong.
/// They now come from here:
///
/// - [title], [leading], [actions], [bottom]: the app bar. Pass
///   `leading: const HapticBackButton()` for a pushed page and
///   `const AppDrawerButton()` for a tab that owns a drawer; the shell never
///   guesses, because the home tab has no leading at all on wide screens.
/// - [centerTitle] overrides the theme's title centering for screens whose
///   actions are wide enough to visually offset a centered title. Leave it
///   null to inherit the theme.
/// - [body]: the page content, already wrapped in a `ScreenBody` when the
///   page is a reading surface.
/// - [background] paints [AppTheme.backgroundDecoration] behind [body] and
///   isolates it in a `RepaintBoundary` (the gradient must not repaint on
///   every scroll frame).
/// - [safeArea] adds the `bottom: false` `SafeArea`. Leave it on for pages
///   whose scroll view adds the system inset to its own bottom padding, and
///   turn it off for pages that paint edge to edge themselves (map, canvas).
/// - [hideAppBarOnScroll] slides the bar off on downward vertical scrolls and
///   back on upward ones. The body reclaims the vacated band as it goes (see
///   [_SlidingAppBarInset]), running all the way under the transparent status
///   bar so no blank strip is left at the top.
/// - [header] is page chrome that sits between the bar and [body] (a filter
///   strip, a tab row). With [hideAppBarOnScroll] it collapses together with
///   the bar, so it never leaves a band of its own behind.
///
/// [extendBodyBehindAppBar] is false for the two form-style screens that keep
/// the default Scaffold body (they never wanted content behind the bar); in
/// that mode the background is a plain wrapper and [safeArea] is ignored,
/// matching what those screens did before.
class PageScaffold extends StatefulWidget {
  const PageScaffold({
    super.key,
    required this.body,
    this.header,
    this.title,
    this.leading,
    this.actions,
    this.bottom,
    this.drawer,
    this.onDrawerChanged,
    this.floatingActionButton,
    this.centerTitle,
    this.extendBodyBehindAppBar = true,
    this.safeArea = true,
    this.background = true,
    this.hideAppBarOnScroll = false,
  });

  final Widget body;

  /// Page chrome between the bar and [body], such as a filter strip.
  ///
  /// Kept out of [body] so it can collapse with the bar when
  /// [hideAppBarOnScroll] is on; otherwise it simply sits above the body.
  final Widget? header;

  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? drawer;
  final DrawerCallback? onDrawerChanged;
  final Widget? floatingActionButton;
  final bool? centerTitle;
  final bool extendBodyBehindAppBar;
  final bool safeArea;
  final bool background;
  final bool hideAppBarOnScroll;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold>
    with SingleTickerProviderStateMixin {
  /// 1 = bar fully shown, 0 = fully hidden.
  ///
  /// Driven by the scroll itself - a bar-height of upward travel reveals it -
  /// so the bar tracks the finger instead of running a fixed-duration
  /// animation, which reads as a forced pop.
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    value: 1,
  )..addListener(_onRevealChanged);

  /// Distance of upward scroll that reveals the bar fully. Refreshed from the
  /// bar's laid-out height in [build].
  double _revealDistance = 80;

  /// True while the current scroll is finger-driven (including its fling).
  bool _userScrolling = false;

  void _onRevealChanged() => setState(() {});

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  bool get _hidden => _reveal.value == 0;

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      // A drag starts a user scroll; a programmatic jump/animate does not.
      _userScrolling = notification.dragDetails != null;
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      if (!_userScrolling) return false;
      final delta = notification.scrollDelta ?? 0;
      if (delta == 0) return false;
      // Upward travel (negative delta) reveals; downward hides. The bar is
      // therefore a direct function of the finger, not of a timer.
      final next = (_reveal.value - delta / _revealDistance).clamp(0.0, 1.0);
      // `AnimationController.value` notifies even when the value is unchanged,
      // and the bar sits clamped at 0/1 for most of a long scroll. Skipping the
      // no-op keeps that from rebuilding the page every frame.
      if (next != _reveal.value) _reveal.value = next;
      return false;
    }

    if (notification is ScrollEndNotification) {
      _userScrolling = false;
      // At the very top nothing can be hidden behind the bar, so a programmatic
      // jump there (re-tap the tab, "jump to today") brings it back too.
      final atTop =
          notification.metrics.pixels <= notification.metrics.minScrollExtent;
      if (atTop) {
        if (_reveal.value < 1) _settleTo(1);
      } else if (_reveal.value > 0 && _reveal.value < 1) {
        // Finish the last stretch so the bar never rests half-cut.
        _settleTo(_reveal.value >= 0.5 ? 1 : 0);
      }
    }
    return false;
  }

  void _settleTo(double target) {
    _reveal.animateTo(
      target,
      duration: AppMotion.of(context, AppMotion.chrome),
      curve: AppMotion.standardCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.body;

    // The real status-bar inset, read above the Scaffold: inside the body the
    // Scaffold has already inflated `padding.top` to the app-bar height.
    final statusBarInset = MediaQuery.paddingOf(context).top;

    final header = widget.header;
    if (header != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.hideAppBarOnScroll)
            _CollapsingHeader(reveal: _reveal.value, child: header)
          else
            header,
          Expanded(child: content),
        ],
      );
    }

    if (widget.safeArea && widget.extendBodyBehindAppBar) {
      content = SafeArea(bottom: false, child: content);
    }

    if (widget.background) {
      if (widget.extendBodyBehindAppBar) {
        content = Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Container(
                  decoration: AppTheme.backgroundDecoration(context),
                ),
              ),
            ),
            Positioned.fill(child: content),
          ],
        );
      } else {
        content = Container(
          decoration: AppTheme.backgroundDecoration(context),
          child: content,
        );
      }
    }

    final appBar = AppBar(
      automaticallyImplyLeading: false,
      leading: widget.leading,
      title: widget.title,
      centerTitle: widget.centerTitle,
      backgroundColor: Colors.transparent,
      elevation: 0,
      actions: widget.actions,
      bottom: widget.bottom,
    );
    // One bar height of upward scroll brings the bar fully back. Cached here
    // (not state) because it is a pure function of the laid-out bar.
    _revealDistance = appBar.preferredSize.height + statusBarInset;
    final scaffoldAppBar = widget.hideAppBarOnScroll
        ? PreferredSize(
            preferredSize: appBar.preferredSize,
            child: ClipRect(
              // A direct function of the scroll, so the bar slides with the
              // finger instead of animating on its own clock.
              child: FractionalTranslation(
                translation: Offset(0, _reveal.value - 1),
                child: IgnorePointer(
                  ignoring: _hidden,
                  // The bar is only slid out of view, so its buttons would
                  // still be reachable by a screen reader without this.
                  child: ExcludeSemantics(
                    excluding: _hidden,
                    child: appBar,
                  ),
                ),
              ),
            ),
          )
        : appBar;

    Widget body = content;
    if (widget.hideAppBarOnScroll) {
      body = NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: widget.extendBodyBehindAppBar
            ? Stack(
                children: [
                  Positioned.fill(
                    child: _SlidingAppBarInset(
                      reveal: _reveal.value,
                      child: content,
                    ),
                  ),
                  // Content now runs under the status bar, so the clock and
                  // battery need something to sit on. A soft gradient (not a
                  // shadow line, which would read as the band we just removed)
                  // fades in with the bar.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _StatusBarScrim(
                      statusBarInset: statusBarInset,
                      reveal: _reveal.value,
                    ),
                  ),
                ],
              )
            : content,
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: widget.extendBodyBehindAppBar,
      drawer: widget.drawer,
      onDrawerChanged: widget.onDrawerChanged,
      floatingActionButton: widget.floatingActionButton,
      appBar: scaffoldAppBar,
      body: body,
    );
  }
}

/// Reclaims the top band a sliding app bar leaves behind.
///
/// `Scaffold` inflates the body's `MediaQuery.padding.top` to the app bar
/// height whenever the body extends behind the bar, so a `SafeArea` keeps the
/// page clear of the bar. That inset is right while the bar is visible, but it
/// is not a layout slot the body can give back: left in place, the page keeps
/// its content a full bar height down even after the bar has slid away, which
/// reads as a blank band above the first card.
///
/// This wrapper scales the inflated inset by the bar's own reveal, so the body
/// - and any `SafeArea` inside it - runs edge to edge under the transparent
/// status bar exactly as far as the bar has slid away.
class _SlidingAppBarInset extends StatelessWidget {
  const _SlidingAppBarInset({required this.reveal, required this.child});

  /// 1 = bar fully shown (full inset), 0 = fully hidden (no inset).
  final double reveal;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(top: media.padding.top * reveal),
      ),
      child: child,
    );
  }
}

/// Folds [PageScaffold.header] away with the bar.
///
/// The header is laid out at its natural height and then clipped by the bar's
/// reveal, so it slides out of the top edge instead of popping out of the tree
/// and leaving a gap that closes after it.
class _CollapsingHeader extends StatelessWidget {
  const _CollapsingHeader({required this.reveal, required this.child});

  /// 1 = fully unfolded, 0 = fully folded.
  final double reveal;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final folded = reveal == 0;
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: reveal,
        // A folded header is still in the tree so it can unfold in place;
        // keep it out of the way of taps and screen readers while it is.
        child: ExcludeSemantics(
          excluding: folded,
          child: IgnorePointer(ignoring: folded, child: child),
        ),
      ),
    );
  }
}

/// A soft scrim behind the status bar while the content runs under it.
///
/// The bars are transparent and the OS contrast scrim is off, so once the app
/// bar slides away the clock and battery sit directly on cards and artwork.
/// This fades in a short gradient in the theme's ink direction - dark over a
/// dark theme, light over a light one - so the icons always have something to
/// sit on. It is a gradient rather than a shadow line: a hard edge would read
/// as the blank band the sliding bar was meant to remove.
class _StatusBarScrim extends StatelessWidget {
  const _StatusBarScrim({required this.statusBarInset, required this.reveal});

  /// The real status-bar height, in logical pixels.
  final double statusBarInset;

  /// 1 = bar fully shown (no scrim), 0 = fully hidden (full scrim).
  final double reveal;

  /// How far past the status bar the fade reaches, so the scrim has no edge.
  static const double _fade = 12;

  @override
  Widget build(BuildContext context) {
    if (statusBarInset <= 0) return const SizedBox.shrink();

    final tint = Theme.of(context).brightness == Brightness.dark
        ? Colors.black
        : Colors.white;
    return IgnorePointer(
      child: Opacity(
        key: const ValueKey('status-bar-scrim'),
        opacity: 1 - reveal,
        child: Container(
          height: statusBarInset + _fade,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: 0.45),
                tint.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
