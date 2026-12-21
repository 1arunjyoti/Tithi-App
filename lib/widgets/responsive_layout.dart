import 'package:material_ui/material_ui.dart';

/// Screen type enumeration for responsive layouts
enum ScreenType { mobile, tablet, desktop }

/// Responsive layout helper widget for different screen sizes
/// Use this to adapt UI for mobile, tablet, and desktop
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  /// Breakpoints for different screen sizes
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;

  /// Shortest side a window needs before the tablet/desktop layouts apply,
  /// on top of its width. Width alone misclassifies a rotated phone
  /// (915x412dp) as a tablet, squeezing the permanent 280dp sidebar into a
  /// ~400dp-tall viewport; a real tablet's shortest side is >= 600dp in
  /// either orientation.
  static const double tabletMinShortestSide = 600;

  /// Reading width cap for a landscape phone's compact column, matching the
  /// tablet column ([ScreenBody] uses the same 800 app-wide).
  static const double landscapePhoneMaxWidth = 800;

  /// Get the current screen type for a window [size].
  static ScreenType screenTypeForSize(Size size) {
    if (size.shortestSide < tabletMinShortestSide) return ScreenType.mobile;
    if (size.width >= desktopBreakpoint) return ScreenType.desktop;
    if (size.width >= tabletBreakpoint) return ScreenType.tablet;
    return ScreenType.mobile;
  }

  /// Get the current screen type based on width and shortest side
  static ScreenType getScreenType(BuildContext context) =>
      screenTypeForSize(MediaQuery.sizeOf(context));

  /// Check if current screen is mobile
  static bool isMobile(BuildContext context) =>
      getScreenType(context) == ScreenType.mobile;

  /// Check if current screen is tablet or larger
  static bool isTabletOrLarger(BuildContext context) =>
      getScreenType(context) != ScreenType.mobile;

  /// Check if current screen is desktop or larger
  static bool isDesktopOrLarger(BuildContext context) =>
      getScreenType(context) == ScreenType.desktop;

  /// Whether a window [size] is a phone held sideways: wider than tall, but
  /// with a phone-sized shortest side (a tablet held sideways is not this).
  static bool isLandscapePhoneSize(Size size) =>
      size.width > size.height && size.shortestSide < tabletMinShortestSide;

  /// Check if the current window is a landscape phone (see
  /// [isLandscapePhoneSize]).
  static bool isLandscapePhone(BuildContext context) =>
      isLandscapePhoneSize(MediaQuery.sizeOf(context));

  /// Get responsive value based on screen type
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    final screenType = getScreenType(context);
    switch (screenType) {
      case ScreenType.desktop:
        return desktop ?? tablet ?? mobile;
      case ScreenType.tablet:
        return tablet ?? mobile;
      case ScreenType.mobile:
        return mobile;
    }
  }

  /// Get max content width for different screen sizes. A landscape phone is
  /// on the mobile layout but its home cards must not stretch full-bleed
  /// across the rotated width, so it caps at the tablet reading width.
  static double maxContentWidth(BuildContext context) {
    switch (getScreenType(context)) {
      case ScreenType.desktop:
        return 1200;
      case ScreenType.tablet:
        return landscapePhoneMaxWidth;
      case ScreenType.mobile:
        return isLandscapePhone(context)
            ? landscapePhoneMaxWidth
            : double.infinity;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenType = getScreenType(context);

    switch (screenType) {
      case ScreenType.desktop:
        return desktop ?? tablet ?? mobile;
      case ScreenType.tablet:
        return tablet ?? mobile;
      case ScreenType.mobile:
        return mobile;
    }
  }
}

/// Responsive grid that adapts columns based on screen size
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;
  final double spacing;
  final double runSpacing;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.mobileColumns = 1,
    this.tabletColumns = 2,
    this.desktopColumns = 3,
    this.spacing = 16,
    this.runSpacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    final columns = ResponsiveLayout.value(
      context,
      mobile: mobileColumns,
      tablet: tabletColumns,
      desktop: desktopColumns,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children.map((child) {
            return SizedBox(width: itemWidth, child: child);
          }).toList(),
        );
      },
    );
  }
}
