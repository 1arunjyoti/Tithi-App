import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Thickness of the slim determinate/indeterminate refresh line.
const double _kLineHeight = 3;

/// Pull distance (as a fraction of the viewport) at which Material's
/// `RefreshIndicator` arms. Its drag progress controller peaks at 1/1.5 of
/// the 25% drag extent when the progress colour reaches full alpha, so the
/// line fills in step with the actual arming threshold.
const double _kArmExtent = 0.25 / 1.5;

/// A slim, full-width progress line for pull-to-refresh, shown in its own slot
/// directly below the AppBar while the user pulls or a refresh runs.
///
/// Keeps [RefreshIndicator]'s drag/arm/cancel mechanics via
/// `RefreshIndicator.noSpinner` but replaces the floating circular spinner
/// with a 3dp line: it grows from the leading edge as the pull approaches the
/// arming threshold, then runs an indeterminate sweep while the refresh is in
/// flight. The zero-spinner constructor means no [RefreshProgressIndicator]
/// or [CircularProgressIndicator] is ever built.
///
/// The line is laid out in a collapsible slot above the scrollable rather than
/// painted over it, so the first card (the paksha hero has no top gap) is
/// pushed down while the line is visible and returns when the refresh settles.
/// The line ignores pointers so it cannot interfere with the scroll gesture.
/// Under Reduce Motion the sweep is a steady full-width line instead of a
/// repeating animation.
class TithiRefreshIndicator extends StatefulWidget {
  const TithiRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.semanticsLabel,
  });

  /// Called when the pull crosses the arming threshold and the finger lifts.
  final RefreshCallback onRefresh;

  /// The scrollable that owns the pull gesture.
  final Widget child;

  /// Accessibility label announced while the line is visible.
  final String? semanticsLabel;

  @override
  State<TithiRefreshIndicator> createState() => _TithiRefreshIndicatorState();
}

class _TithiRefreshIndicatorState extends State<TithiRefreshIndicator>
    with TickerProviderStateMixin {
  /// Pull progress from 0 (at rest) to 1 (armed), tracked in parallel with
  /// the inner [RefreshIndicator] from the same scroll notifications.
  final ValueNotifier<double> _pull = ValueNotifier<double>(0);

  /// Presence fade for the line.
  late final AnimationController _presence;

  /// Sweep phase for the indeterminate refresh line.
  late final AnimationController _sweep;

  late final Listenable _lineAnimation;

  RefreshIndicatorStatus? _status;
  bool _trackingPull = false;
  double _dragOffset = 0;

  bool _reduceMotion = false;

  bool get _isIndeterminate =>
      _status == RefreshIndicatorStatus.snap ||
      _status == RefreshIndicatorStatus.refresh;

  @override
  void initState() {
    super.initState();
    _presence = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _lineAnimation = Listenable.merge([_pull, _presence, _sweep]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppTheme.reduceMotionOf(context);
    _presence.duration = AppMotion.of(context, AppMotion.chrome);
    if (_reduceMotion) {
      if (_sweep.isAnimating) {
        _sweep.stop();
        _sweep.value = 0.35;
      }
    } else if (_isIndeterminate && !_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    _presence.dispose();
    _sweep.dispose();
    super.dispose();
  }

  void _onStatusChange(RefreshIndicatorStatus? status) {
    if (!mounted) return;
    setState(() => _status = status);

    switch (status) {
      case RefreshIndicatorStatus.drag:
        _presence.forward();
      case RefreshIndicatorStatus.armed:
        _pull.value = 1;
        _presence.forward();
      case RefreshIndicatorStatus.snap:
      case RefreshIndicatorStatus.refresh:
        _pull.value = 1;
        _presence.forward();
        _startSweep();
      case RefreshIndicatorStatus.done:
      case RefreshIndicatorStatus.canceled:
        _stopSweep();
        _presence.reverse();
      case null:
        _stopSweep();
        _presence.value = 0;
        _pull.value = 0;
    }
  }

  void _startSweep() {
    if (_sweep.isAnimating) return;
    if (_reduceMotion) {
      _sweep.value = 0.35;
    } else {
      _sweep.repeat();
    }
  }

  void _stopSweep() {
    if (!_sweep.isAnimating) return;
    _sweep.stop();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    final metrics = notification.metrics;
    final atTopEdge =
        metrics.axisDirection == AxisDirection.down &&
        metrics.extentBefore == 0.0;

    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null && atTopEdge) {
        _trackingPull = true;
        _dragOffset = 0;
        _pull.value = 0;
      }
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      if (!_trackingPull) return false;
      if (notification.dragDetails == null) {
        _trackingPull = false;
        return false;
      }
      _dragOffset = math.max(
        0,
        _dragOffset - (notification.scrollDelta ?? 0.0),
      );
      _updatePull(metrics.viewportDimension);
      return false;
    }

    if (notification is OverscrollNotification) {
      if (!_trackingPull) return false;
      _dragOffset = math.max(0, _dragOffset - notification.overscroll);
      _updatePull(metrics.viewportDimension);
      return false;
    }

    if (notification is ScrollEndNotification) {
      _trackingPull = false;
    }
    return false;
  }

  void _updatePull(double viewportDimension) {
    if (viewportDimension <= 0) return;
    final armDistance = viewportDimension * _kArmExtent;
    _pull.value = (armDistance <= 0 ? 0.0 : _dragOffset / armDistance).clamp(
      0.0,
      1.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.festivalAccent(context);
    final highContrast = AppTheme.highContrastOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Collapsible slot: the line takes its own height in the column so
        // the card directly under the AppBar is never painted over.
        AnimatedBuilder(
          animation: _lineAnimation,
          builder: (context, child) {
            final status = _status;
            if (status == null) return const SizedBox.shrink();

            final pull = Curves.easeOutCubic.transform(_pull.value);
            final active =
                status == RefreshIndicatorStatus.armed ||
                status == RefreshIndicatorStatus.snap ||
                status == RefreshIndicatorStatus.refresh ||
                status == RefreshIndicatorStatus.done;
            final reveal = active ? _presence.value : pull * _presence.value;
            if (reveal <= 0) return const SizedBox.shrink();

            final indeterminate =
                status == RefreshIndicatorStatus.snap ||
                status == RefreshIndicatorStatus.refresh;
            return SizedBox(
              key: const ValueKey('tithiRefreshLine'),
              height: _kLineHeight * reveal.clamp(0.0, 1.0),
              child: Semantics(
                container: true,
                liveRegion: true,
                label: widget.semanticsLabel,
                child: CustomPaint(
                  painter: _RefreshLinePainter(
                    accent: accent,
                    highContrast: highContrast,
                    progress: pull,
                    phase: _sweep.value,
                    indeterminate: indeterminate,
                    animate: !_reduceMotion,
                  ),
                ),
              ),
            );
          },
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: RefreshIndicator.noSpinner(
              onRefresh: widget.onRefresh,
              onStatusChange: _onStatusChange,
              child: widget.child,
            ),
          ),
        ),
      ],
    );
  }
}

/// Paints the full-width track, the determinate pull fill, or the looping
/// indeterminate sweep depending on the current refresh state.
class _RefreshLinePainter extends CustomPainter {
  const _RefreshLinePainter({
    required this.accent,
    required this.highContrast,
    required this.progress,
    required this.phase,
    required this.indeterminate,
    required this.animate,
  });

  final Color accent;
  final bool highContrast;
  final double progress;
  final double phase;
  final bool indeterminate;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Faint full-width track keeps the line readable between sweep passes.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = accent.withValues(alpha: highContrast ? 0.45 : 0.14),
    );

    if (indeterminate) {
      if (!animate) {
        // Reduce Motion: a steady full-width accent line, no travel/loop.
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = accent.withValues(alpha: highContrast ? 1 : 0.92),
        );
        return;
      }
      _drawSweepSegment(
        canvas,
        size,
        phase: phase,
        widthFraction: 0.42,
        alpha: 0.95,
      );
      _drawSweepSegment(
        canvas,
        size,
        phase: (phase + 0.48) % 1,
        widthFraction: 0.26,
        alpha: 0.55,
      );
      return;
    }

    if (progress <= 0) return;
    final filledWidth = size.width * progress.clamp(0.0, 1.0);
    final rect = Rect.fromLTWH(0, 0, filledWidth, size.height);
    final shader = LinearGradient(
      colors: [
        accent.withValues(alpha: highContrast ? 0.95 : 0.78),
        accent,
      ],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  void _drawSweepSegment(
    Canvas canvas,
    Size size, {
    required double phase,
    required double widthFraction,
    required double alpha,
  }) {
    final segmentWidth = size.width * widthFraction;
    final startX = -segmentWidth + (size.width + segmentWidth) * phase;
    final rect = Rect.fromLTWH(startX, 0, segmentWidth, size.height);
    final shader = LinearGradient(
      colors: [
        accent.withValues(alpha: 0),
        accent.withValues(alpha: alpha),
        accent.withValues(alpha: alpha),
        accent.withValues(alpha: 0),
      ],
      stops: const [0, 0.3, 0.72, 1],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _RefreshLinePainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.highContrast != highContrast ||
        oldDelegate.progress != progress ||
        oldDelegate.phase != phase ||
        oldDelegate.indeterminate != indeterminate ||
        oldDelegate.animate != animate;
  }
}
