import '../../../core/format/festival_labels.dart';
import '../../../utils/tithi_localization.dart';
import '../../countdown/providers/countdown_providers.dart';

// Payload builder for the festival-countdown home-screen widget.
//
// The native widget is a dumb renderer: every user-visible string is resolved
// here, in the app language, and the day counts are the app's own
// (place-clock) values. The native side only recomputes what it safely can
// without the ephemeris: the day count from the ISO date, relative to the
// place clock's zone, so a midnight rollover keeps matching the app.
//
// Kept free of Riverpod/BuildContext so the payload is unit-testable and the
// sync provider stays a thin composition layer.

/// SharedPreferences key for the countdown-widget payload.
const String kCountdownWidgetDataKey = 'festival_widget_data';

/// IPC/memory cap: each item is ~120 bytes, so 20 items stay ~2.5 KB.
const int kCountdownWidgetMaxItems = 20;

/// Builds the countdown-widget payload.
///
/// [dateLabels] carries the primary-calendar date line per target id (the
/// same `primaryCalendarDateLine` the in-app countdown tile paints). A missing
/// entry falls back to the Gregorian "EEE, MMM d" line in [lang].
///
/// [timeZoneId] is the place clock's IANA zone (null = device zone). The
/// native side uses it to compute "today" for the midnight recompute, so a
/// manually picked place in another zone keeps the same day count as the app.
Map<String, dynamic> buildCountdownWidgetPayload({
  required List<FestivalCountdownTarget> targets,
  required String title,
  required String emptyLabel,
  required String lang,
  String? timeZoneId,
  Map<String, String> dateLabels = const {},
  int maxItems = kCountdownWidgetMaxItems,
}) {
  final items = targets.take(maxItems).map((target) {
    return <String, dynamic>{
      'title': target.title,
      'name': festivalDisplayName(festival: target.festival, locale: lang),
      'date': _isoDate(target.date),
      'dateLabel':
          dateLabels[target.id] ??
          formatLocalizedDate(target.date, 'EEE, MMM d', lang),
      'daysRemaining': target.daysRemaining,
      'statusLabel': _statusLabel(target, lang),
      'lang': lang,
    };
  }).toList(growable: false);

  return <String, dynamic>{
    'title': title,
    'emptyLabel': emptyLabel,
    'lang': lang,
    'timeZone': timeZoneId ?? '',
    'items': items,
  };
}

/// Locale-independent ISO date: `DateFormat` would follow the device calendar
/// (a Thai device would emit a Buddhist year and the native parse would land
/// centuries away).
String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

const _statusToday = {
  'en': 'Today',
  'hi': 'आज',
  'bn': 'আজ',
  'sa': 'अद्य',
};

const _statusTomorrow = {
  'en': 'Tomorrow',
  'hi': 'कल',
  'bn': 'আগামীকাল',
  'sa': 'श्वः',
};

const _statusDaysToGo = {
  'en': '{days} days to go',
  'hi': '{days} दिन बाकी',
  'bn': '{days} দিন বাকি',
  'sa': '{days} दिनानि शेषाणि',
};

String _statusLabel(FestivalCountdownTarget target, String lang) {
  if (target.isToday) return _statusToday[lang] ?? _statusToday['en']!;
  if (target.isTomorrow) return _statusTomorrow[lang] ?? _statusTomorrow['en']!;
  final template = _statusDaysToGo[lang] ?? _statusDaysToGo['en']!;
  return template.replaceFirst('{days}', target.daysRemaining.toString());
}
