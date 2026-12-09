import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../widgets/app_buttons.dart';
import '../../../theme/app_metrics.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/app_typography.dart';

/// Card header, editorial broadsheet style: just the bold title (no icon
/// tile, no day-label pill/dateline underneath), a filled "Today" reset
/// while browsing, and a tinted circular share button.
class QuoteCardHeader extends StatelessWidget {
  const QuoteCardHeader({
    super.key,
    required this.showTodayReset,
    required this.onJumpToToday,
    required this.onShare,
    required this.l10n,
  });

  final bool showTodayReset;
  final VoidCallback onJumpToToday;
  final VoidCallback onShare;
  final AppLocalizations? l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 4dp explicit top padding + ~12dp from the row centering the title
      // against the share button's 48dp target = the 16dp top inset the
      // neighbouring home cards use (Festivals & Events, Countdowns).
      // More explicit padding double-counts the centering and leaves the
      // inside top edge deeper than the bottom.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s4,
        AppSpacing.s12,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n?.dailyWisdom ?? 'Daily Wisdom',
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: AppTypography.bold,
                color: context.colors.onSurface,
              ),
            ),
          ),
          if (showTodayReset) ...[
            AppButton(
              onPressed: onJumpToToday,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              label: Text(l10n?.today ?? 'Today'),
            ),
            const SizedBox(width: AppSpacing.s8),
          ],
          AppIconButton(
            onPressed: onShare,
            tooltip: l10n?.share ?? 'Share',
            icon: const Icon(Icons.share_rounded, size: AppIconSize.dense),
          ),
        ],
      ),
    );
  }
}
