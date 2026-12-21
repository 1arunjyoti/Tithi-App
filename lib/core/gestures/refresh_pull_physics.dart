import 'package:flutter/widgets.dart';

/// Scroll physics that makes the top-edge pull used by `RefreshIndicator`
/// heavier, so ordinary scrolling or a casual downward swipe does not
/// accidentally trigger a location refresh.
///
/// Material's refresh indicator arms once accumulated overscroll reaches 25%
/// of the viewport. Scaling top-edge pull deltas by [pullResistance] means the
/// finger has to travel roughly `0.25 / 0.45 ≈ 56%` of the viewport before a
/// refresh could arm. In-range scrolling and all other directions are
/// untouched.
class RefreshPullScrollPhysics extends AlwaysScrollableScrollPhysics {
  const RefreshPullScrollPhysics({super.parent});

  /// Share of the finger's top-edge pull that reaches the refresh indicator.
  static const double pullResistance = 0.45;

  @override
  RefreshPullScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return RefreshPullScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final applied = super.applyPhysicsToUserOffset(position, offset);
    if (applied > 0 &&
        position.axisDirection == AxisDirection.down &&
        position.pixels <= position.minScrollExtent) {
      return applied * pullResistance;
    }
    return applied;
  }
}
