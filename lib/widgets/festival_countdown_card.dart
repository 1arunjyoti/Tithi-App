import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../core/format/festival_labels.dart';
import '../models/festival.dart';
import '../core/feedback/app_haptics.dart';
import '../features/countdown/providers/countdown_providers.dart';
import '../providers/primary_date_label_provider.dart';
import '../theme/app_theme.dart';
import '../theme/app_metrics.dart';
import '../theme/app_motion.dart';
import '../theme/app_typography.dart';
import '../utils/tithi_localization.dart';
import '../features/sheets/sheet_launcher.dart';
import 'app_card.dart';
import 'inset_row_divider.dart';
import 'skeleton.dart';

class FestivalCountdownCard extends ConsumerWidget {
  const FestivalCountdownCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countdowns = ref.watch(homeFestivalCountdownTargetsProvider);

    // Size glides from a pinned top edge on first launch and whenever the
    // pinned set changes, instead of snapping the column below.
    return AnimatedSize(
      alignment: Alignment.topCenter,
      duration: AppMotion.of(context, AppMotion.emphasized),
      curve: AppMotion.emphasizedCurve,
      child: countdowns.when(
        data: (targets) {
          if (targets.isEmpty) return const SizedBox.shrink();
          // One base card grouping the pinned countdowns — same pattern as
          // the Festivals & Events card (glass base + title + rows).
          return AppCard(
            // Side padding is smaller than the heading gutter: the embedded
            // rows add `homeCardRowInset` inside their own highlight, so the
            // day badge still lines up with the heading while the highlight
            // gets left/right breathing room.
            padding: const EdgeInsets.fromLTRB(
              AppTheme.homeCardRowPadding,
              AppSpacing.s16,
              AppTheme.homeCardRowPadding,
              AppSpacing.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.homeCardRowInset,
                  ),
                  child: Text(
                    AppLocalizations.of(context)?.countdownHeading ??
                        'Festival Countdowns',
                    style: AppTypography.display(
                      fontSize: AppTypography.sizeHeading,
                      fontWeight: AppTypography.bold,
                      height: 1.3,
                      color: context.colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                for (var i = 0; i < targets.length; i++) ...[
                  // Flush rows on the base card: hairline only between them.
                  if (i > 0)
                    const InsetRowDivider(
                      leadingInset:
                          FestivalCountdownTile.textColumnInset +
                          AppTheme.homeCardRowInset,
                      trailingInset: AppTheme.homeCardRowInset,
                    ),
                  FestivalCountdownTile(
                    target: targets[i],
                    showTitle: false,
                    horizontalPadding: AppTheme.homeCardRowInset,
                  ),
                ],
              ],
            ),
          );
        },
        loading: () => const _CountdownLoadingCard(),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class FestivalCountdownTile extends ConsumerWidget {
  const FestivalCountdownTile({
    super.key,
    required this.target,
    this.isPinnedToHome = false,
    this.showActions = false,
    this.showTitle = true,
    this.horizontalPadding,
    this.onToggleHome,
    this.onRemove,
  });

  final FestivalCountdownTarget target;
  final bool isPinnedToHome;

  /// Standalone countdown screen: pin/delete are swipe actions on the card
  /// (right-to-left pins, left-to-right deletes) instead of trailing
  /// buttons. The home embedded rows leave this false and keep the chevron.
  final bool showActions;

  /// Whether to show the "<title> Countdown" eyebrow. The home base card
  /// carries its own "Festival Countdowns" heading, so embedded rows hide
  /// it; the standalone countdown screen keeps it.
  final bool showTitle;

  /// Horizontal padding inside an embedded row's tappable surface, between
  /// its press highlight edge and the content. The home base card passes
  /// [AppTheme.homeCardRowInset] so the title and chevron never sit on the
  /// highlight edge; standalone tiles keep their own 16dp card padding.
  final double? horizontalPadding;
  final VoidCallback? onToggleHome;
  final VoidCallback? onRemove;

  /// Distance from the row's leading edge to the text column. The title now
  /// leads the row (the day count is a trailing pill), so the home card's
  /// inter-row divider starts at the row's leading edge.
  static const double textColumnInset = 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    // Festival-gold accent shared with the Festivals & Events rows and the
    // calendar's festival marks — NOT scheme primary (purple in Krishna).
    final accent = AppTheme.festivalAccent(context);
    // Small text (eyebrow, date line, pill) uses the AA-safe text depth.
    final accentText = AppTheme.festivalAccentText(context);
    // Embedded rows (home base card) sit flush on the card surface like the
    // festival rows; the standalone countdown screen keeps the glass card.
    final embedded = !showTitle;
    final radius = BorderRadius.circular(embedded ? 14 : 24);
    final l10n = AppLocalizations.of(context);
    final locale =
        l10n?.localeName ?? Localizations.localeOf(context).languageCode;
    final dateLabel = primaryCalendarDateLine(
      ref,
      target.date,
      locale,
      gregorianPattern: 'MMM d',
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTitle) ...[
          Text(
            l10n?.festivalCountdownTitle(target.title) ??
                '${target.title} Countdown',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelMedium?.copyWith(
              color: accentText,
              fontWeight: AppTypography.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
        ],
        Text(
          festivalDisplayName(
            festival: target.festival,
            locale: AppLocalizations.of(context)?.localeName ?? 'en',
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: AppTypography.bold,
          ),
        ),
      ],
    );

    // Same voice as the event rows' date line (FestivalRowTile gold line):
    // the date is data, not dim chrome.
    final dateRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.calendar_today_rounded,
          size: AppIconSize.inline,
          color: accent,
        ),
        const SizedBox(width: AppSpacing.s6),
        Flexible(
          child: Text(
            dateLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodySmall?.copyWith(
              color: accentText,
              fontWeight: AppTypography.semibold,
            ),
          ),
        ),
      ],
    );

    // Day-count pill at the right edge (tabular "300 days"): tinted accent
    // fill with bold accent text at label size — clear without shouting
    // over the title, and spelled out in full ("days", not an abbreviated
    // "300d"). Screen readers get the full "N days to go" wording.
    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s10,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        // 6% tint: at 12% the deep-vermilion text on its own tint fell to
        // ~4.2:1; 6% keeps it above the AA 4.5:1 floor in light.
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Semantics(
        label:
            l10n?.daysRemaining(
              formatLocalizedNumber(target.daysRemaining, locale),
            ) ??
            '${target.daysRemaining} days to go',
        child: ExcludeSemantics(
          child: Text(
            '${formatLocalizedNumber(target.daysRemaining, locale)} '
            '${target.daysRemaining == 1 ? (l10n?.day ?? 'day') : (l10n?.days ?? 'days')}',
            style: context.textTheme.labelLarge?.copyWith(
              color: accentText,
              fontWeight: AppTypography.bold,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
      ),
    );

    // One layout for both hosts: title/date lead, day-count pill trails.
    // Embedded rows add the chevron; standalone rows end at the pill and
    // carry pin/delete as swipe actions instead of buttons (below).
    final content = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: AppSpacing.s8),
              dateRow,
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        // Pinned indicator (standalone only — embedded home rows are all
        // pinned by construction): a filled home glyph beside the pill,
        // so pinned cards stay findable in a long chronological list.
        // Unpinned shows nothing; swiping reveals the outline glyph.
        if (showActions && isPinnedToHome) ...[
          Icon(
            Icons.home_rounded,
            size: AppIconSize.inline,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
        pill,
        if (!showActions) ...[
          const SizedBox(width: AppSpacing.s8),
          Icon(
            Icons.chevron_right_rounded,
            color: colors.onSurface.withValues(
              alpha: AppTheme.contrastAlpha(context, 0.42),
            ),
          ),
        ],
      ],
    );

    if (embedded) {
      // Flush row inside the home base card: the base card owns the surface
      // and the dividers, so this branch only carries the tap target. The
      // Container stays (decoration-free) because the row's own padding and
      // its "no surface" state are what the home card relies on.
      return RepaintBoundary(
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              AppHaptics.tap(ref);
              _showFestivalDetail(context, target.festival, target.date);
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding ?? 0,
                vertical: AppSpacing.s12,
              ),
              child: content,
            ),
          ),
        ),
      );
    }

    // Standalone tile: the page card owns the surface, radius, ripple and
    // haptic, so the countdown screen cannot drift from the other pages.
    // Pin/delete are swipe actions on the card itself (right-to-left pins
    // or unpins, left-to-right deletes) instead of buttons competing with
    // the pill for the row, via [_SwipeActions] rather than Dismissible:
    // Dismissible slice-clips its background to a rectangle, which pokes
    // square corners past the moving card's rounded corner mid-swipe.
    // The same two actions are exposed as custom semantics actions so
    // swipe-less input keeps them.
    final scheme = colors;
    return RepaintBoundary(
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(
            label: isPinnedToHome
                ? (l10n?.removeFromHomeScreen ?? 'Remove from home screen')
                : (l10n?.homeWidgetCanPin ?? 'Pin to home screen'),
          ): () => onToggleHome?.call(),
          CustomSemanticsAction(
            label: l10n?.removeCountdown ?? 'Remove countdown',
          ): () => onRemove?.call(),
        },
        child: _SwipeActions(
          onPin: onToggleHome,
          onDelete: onRemove,
          pinBackground: _SwipeActionBackground(
            alignment: Alignment.centerRight,
            color: accent,
            iconColor: AppTheme.onFestivalAccent(context),
            icon: isPinnedToHome
                ? Icons.home_rounded
                : Icons.home_outlined,
          ),
          deleteBackground: _SwipeActionBackground(
            alignment: Alignment.centerLeft,
            color: scheme.error,
            iconColor: scheme.onError,
            icon: Icons.delete_outline_rounded,
          ),
          child: AppCard(
            onTap: () =>
                _showFestivalDetail(context, target.festival, target.date),
            child: content,
          ),
        ),
      ),
    );
  }

  void _showFestivalDetail(
    BuildContext context,
    Festival festival,
    DateTime date,
  ) {
    showEventDetailSheet(context, festival: festival, date: date);
  }
}

/// Coloured reveal behind a swiping standalone tile: edge-aligned icon on
/// the action colour, radius matched to the card it hides behind.
class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.alignment,
    required this.color,
    required this.iconColor,
    required this.icon,
  });

  final Alignment alignment;
  final Color color;
  final Color iconColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Icon(icon, color: iconColor),
    );
  }
}

/// Swipe wrapper for the standalone tile: drags the card horizontally over
/// a full-size rounded reveal background, so the exposed region's boundary
/// follows the moving card's own rounded corner (a `Dismissible` slice
/// clip instead cuts square corners past it). Release past a quarter of
/// the card width (or on a fast fling) fires the action for that side and
/// snaps back; short drags just snap back. Vertical list scrolling still
/// wins diagonal drags via the gesture arena, as with `Dismissible`.
class _SwipeActions extends StatefulWidget {
  const _SwipeActions({
    required this.onPin,
    required this.onDelete,
    required this.pinBackground,
    required this.deleteBackground,
    required this.child,
  });

  /// Right-to-left swipe (pin/unpin toggle).
  final VoidCallback? onPin;

  /// Left-to-right swipe (delete).
  final VoidCallback? onDelete;

  /// Reveal shown while swiping right-to-left.
  final Widget pinBackground;

  /// Reveal shown while swiping left-to-right.
  final Widget deleteBackground;

  final Widget child;

  @override
  State<_SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<_SwipeActions>
    with SingleTickerProviderStateMixin {
  /// Fraction of card width a released drag must cross to activate.
  static const double _activateFraction = 0.25;

  /// Fling velocity (dp/s) that activates regardless of distance.
  static const double _flingVelocity = 600;

  double _offset = 0;
  double _snapFrom = 0;
  bool _dragging = false;

  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  double get _effectiveOffset =>
      _dragging ? _offset : _snapFrom * (1 - _snap.value);

  void _onDragStart(double width) {
    _dragging = true;
    _offset = 0;
    _snap.stop();
  }

  void _onDragEnd(double width) {
    final velocity = _lastVelocity;
    final goRight = _offset > 16 || (_offset.abs() <= 16 && velocity > 0);
    final activate =
        _offset.abs() > width * _activateFraction ||
        velocity.abs() > _flingVelocity;
    _dragging = false;
    _snapFrom = _offset;
    if (activate) {
      if (goRight) {
        widget.onDelete?.call();
      } else {
        widget.onPin?.call();
      }
    }
    _snap.forward(from: 0);
  }

  double _lastVelocity = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _onDragStart(width),
          onHorizontalDragUpdate: (details) {
            setState(() {
              _offset = (_offset + details.delta.dx).clamp(
                -width * 0.5,
                width * 0.5,
              );
            });
          },
          onHorizontalDragEnd: (details) {
            _lastVelocity = details.primaryVelocity ?? _lastVelocity;
            _onDragEnd(width);
          },
          child: AnimatedBuilder(
            animation: _snap,
            child: widget.child,
            builder: (context, child) {
              final offset = _effectiveOffset;
              return Stack(
                children: [
                  if (offset > 0)
                    Positioned.fill(child: widget.deleteBackground)
                  else if (offset < 0)
                    Positioned.fill(child: widget.pinBackground),
                  Transform.translate(
                    offset: Offset(offset, 0),
                    child: child,
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _CountdownLoadingCard extends StatelessWidget {
  const _CountdownLoadingCard();

  @override
  Widget build(BuildContext context) {
    // Title/date lines + trailing pill skeleton, like the loaded tile
    // (content ~52dp + 2x16dp card padding).
    return const AppCard(
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 130, height: 12, radius: AppRadius.chip),
                  SizedBox(height: AppSpacing.s12),
                  SkeletonBox(
                    width: double.infinity,
                    height: 16,
                    radius: AppRadius.chip,
                  ),
                ],
              ),
            ),
            SizedBox(width: AppSpacing.s12),
            SkeletonBox(width: 76, height: 32, radius: AppRadius.pill),
          ],
        ),
      ),
    );
  }
}
