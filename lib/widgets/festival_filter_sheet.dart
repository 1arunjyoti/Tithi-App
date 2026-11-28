import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/calendar/festival_year_window.dart';
import '../core/format/date_only.dart';
import '../features/settings/widgets/region_settings.dart';
import '../l10n/app_localizations.dart';
import '../models/festival_filter.dart';
import '../models/festival_region.dart';
import '../core/feedback/app_haptics.dart';
import '../providers/calendar_provider.dart';
import '../theme/app_metrics.dart';
import '../theme/app_typography.dart';
import 'app_bottom_sheet.dart';
import 'app_buttons.dart';
import 'festival_filter_chip.dart';
import 'settings_widgets.dart';

/// What the filter sheet hands back: the staged filters plus the chosen year.
typedef FestivalFilterResult = ({FestivalFilterSelection filters, int year});

/// Opens the year + category + region sheet for the all-festivals list.
///
/// Returns the staged [FestivalFilterResult], or `null` when the sheet is
/// dismissed without applying — the caller keeps its current selection in that
/// case. Choices are staged locally, so tapping chips does not disturb the
/// list behind the sheet.
Future<FestivalFilterResult?> showFestivalFilterSheet(
  BuildContext context, {
  required FestivalFilterSelection initial,
  required int initialYear,
}) {
  return AppBottomSheet.show<FestivalFilterResult>(
    context,
    builder: (_) => _FestivalFilterSheet(
      initial: initial,
      initialYear: initialYear,
    ),
  );
}

class _FestivalFilterSheet extends ConsumerStatefulWidget {
  const _FestivalFilterSheet({required this.initial, required this.initialYear});

  final FestivalFilterSelection initial;
  final int initialYear;

  @override
  ConsumerState<_FestivalFilterSheet> createState() =>
      _FestivalFilterSheetState();
}

class _FestivalFilterSheetState extends ConsumerState<_FestivalFilterSheet> {
  late FestivalCategoryFilter _category = widget.initial.category;
  late FestivalRegion _region = widget.initial.region;
  late int _year = widget.initialYear;

  /// The year the list opens on, which Reset returns to.
  int get _currentYear => dateOnly(ref.read(todayDateProvider)).year;

  bool get _isActive =>
      _category != FestivalCategoryFilter.all ||
      _region != FestivalRegion.all ||
      _year != _currentYear;

  void _haptic() {
    AppHaptics.tap(ref);
  }

  void _selectCategory(FestivalCategoryFilter category) {
    if (category == _category) return;
    _haptic();
    setState(() => _category = category);
  }

  void _selectRegion(FestivalRegion region) {
    if (region == _region) return;
    _haptic();
    setState(() => _region = region);
  }

  void _shiftYear(int delta) {
    final next = (_year + delta).clamp(kFestivalFirstYear, kFestivalLastYear);
    if (next == _year) return;
    _haptic();
    setState(() => _year = next);
  }

  Future<void> _pickYear() async {
    _haptic();
    final picked = await M3EDatePicker.show(
      context,
      initialDate: DateTime(_year),
      firstDate: DateTime(kFestivalFirstYear),
      lastDate: DateTime(kFestivalLastYear, 12, 31),
      initialCalendarMode: M3EDatePickerMode.year,
    );
    if (picked == null || picked.year == _year || !mounted) return;
    _haptic();
    setState(() => _year = picked.year);
  }

  void _reset() {
    if (!_isActive) return;
    _haptic();
    setState(() {
      _category = FestivalCategoryFilter.all;
      _region = FestivalRegion.all;
      _year = _currentYear;
    });
  }

  void _apply() {
    _haptic();
    Navigator.pop(
      context,
      (
        filters: FestivalFilterSelection(category: _category, region: _region),
        year: _year,
      ),
    );
  }

  String _regionLabel(AppLocalizations? l10n, FestivalRegion region) {
    if (region == FestivalRegion.all) {
      return l10n?.festivalFilterAllRegions ?? 'All regions';
    }
    return festivalRegionLabel(l10n, region);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget chip({
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return FestivalFilterChip(label: label, selected: selected, onTap: onTap);
    }

    final m3e = M3ETheme.of(context);
    return SingleChildScrollView(
      key: const Key('festival-filter-sheet'),
      primary: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s20,
        AppSpacing.s12,
        AppSpacing.s20,
        AppSpacing.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n?.festivalFilterTitle ?? 'Filter festivals',
            textAlign: TextAlign.center,
            style: m3e.typeScale.headlineSmall.copyWith(
              color: m3e.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.s6),
          Text(
            l10n?.festivalFilterSubtitle ??
                'Narrow the list by year, category and region',
            textAlign: TextAlign.center,
            style: m3e.typeScale.bodySmall.copyWith(
              color: m3e.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          SettingsSectionHeader(l10n?.year ?? 'Year'),
          Row(
            key: festivalFilterYearKey,
            children: [
              AppIconButton(
                tooltip: l10n?.previousYear ?? 'Previous year',
                onPressed: _year > kFestivalFirstYear
                    ? () => _shiftYear(-1)
                    : null,
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  size: AppIconSize.medium,
                ),
              ),
              Expanded(
                child: AppButton(
                  style: M3EButtonStyle.text,
                  onPressed: _pickYear,
                  // _pickYear already buzzes.
                  haptic: false,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_year',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: AppTypography.semibold,
                        ),
                      ),
                      const Icon(
                        Icons.expand_more_rounded,
                        size: AppIconSize.small,
                      ),
                    ],
                  ),
                ),
              ),
              AppIconButton(
                tooltip: l10n?.nextYear ?? 'Next year',
                onPressed: _year < kFestivalLastYear
                    ? () => _shiftYear(1)
                    : null,
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  size: AppIconSize.medium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          SettingsSectionHeader(l10n?.category ?? 'Category'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in FestivalCategoryFilter.values)
                chip(
                  label: festivalCategoryFilterLabel(l10n, filter),
                  selected: _category == filter,
                  onTap: () => _selectCategory(filter),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          SettingsSectionHeader(l10n?.festivalFilterRegion ?? 'Region'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final region in FestivalRegion.values)
                chip(
                  label: _regionLabel(l10n, region),
                  selected: _region == region,
                  onTap: () => _selectRegion(region),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s28),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  style: M3EButtonStyle.text,
                  onPressed: _isActive ? _reset : null,
                  // _reset already buzzes through the shared haptic helper.
                  haptic: false,
                  child: Text(l10n?.reset ?? 'Reset'),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: AppButton(
                  onPressed: _apply,
                  // _apply already buzzes.
                  haptic: false,
                  child: Text(l10n?.done ?? 'Done'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Key of the sheet's year stepper, so tests can reach its arrows without
/// matching unrelated chevrons elsewhere.
const Key festivalFilterYearKey = ValueKey('festival-filter-year');
