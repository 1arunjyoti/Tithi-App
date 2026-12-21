import 'package:flutter_test/flutter_test.dart';
import 'package:tithi/features/countdown/providers/countdown_providers.dart';
import 'package:tithi/features/home_widget/domain/countdown_widget_payload.dart';
import 'package:tithi/models/festival.dart';
import 'package:tithi/utils/tithi_localization.dart';

Festival _festival(String id, String name, {String? hindi}) => Festival(
  id: id,
  name: name,
  category: 'major',
  nameRegional: NameRegional(nameEnglish: name, nameHindi: hindi),
  visuals: const Visuals(),
  purpose: const Purpose(description: 'Test description'),
  panchangRules: const PanchangRules(
    masa: '',
    paksha: 'Shukla',
    tithi: 1,
    conditions: '',
  ),
  rituals: const Rituals(steps: []),
  media: const Media(),
);

FestivalCountdownTarget _target({
  required String id,
  required String title,
  required DateTime date,
  required int days,
  String? hindi,
}) => FestivalCountdownTarget(
  id: id,
  title: title,
  festival: _festival(id, title, hindi: hindi),
  date: date,
  daysRemaining: days,
);

void main() {
  setUpAll(initializeLocalizedDateFormatting);

  group('Countdown widget payload', () {
    test('wraps items with the localized title, empty copy, language and zone',
        () {
      // Arrange / Act
      final payload = buildCountdownWidgetPayload(
        targets: [
          _target(
            id: 'diwali',
            title: 'Diwali',
            date: DateTime(2026, 11, 8),
            days: 12,
          ),
        ],
        title: 'Festival Countdowns',
        emptyLabel: 'No countdowns yet',
        lang: 'en',
        timeZoneId: 'Asia/Kolkata',
      );

      // Assert
      expect(payload['title'], 'Festival Countdowns');
      expect(payload['emptyLabel'], 'No countdowns yet');
      expect(payload['lang'], 'en');
      expect(payload['timeZone'], 'Asia/Kolkata');
      final items = payload['items'] as List;
      expect(items, hasLength(1));
      final item = items.single as Map<String, dynamic>;
      // Locale-independent ISO date: the native side parses this with
      // LocalDate, so a device calendar must never leak into it.
      expect(item['date'], '2026-11-08');
      expect(item['daysRemaining'], 12);
      expect(item['statusLabel'], '12 days to go');
      expect(item['dateLabel'], 'Sun, Nov 8');
    });

    test('uses the primary-calendar date line when supplied', () {
      // Arrange / Act
      final payload = buildCountdownWidgetPayload(
        targets: [
          _target(
            id: 'diwali',
            title: 'Diwali',
            date: DateTime(2026, 11, 8),
            days: 12,
          ),
        ],
        title: 'Festival Countdowns',
        emptyLabel: 'No countdowns yet',
        lang: 'en',
        dateLabels: {'diwali': 'Sun, Kartik Shukla Amavasya'},
      );

      // Assert
      final item = (payload['items'] as List).single as Map<String, dynamic>;
      expect(item['dateLabel'], 'Sun, Kartik Shukla Amavasya');
    });

    test('localizes the festival name and status labels', () {
      // Arrange / Act
      final payload = buildCountdownWidgetPayload(
        targets: [
          _target(
            id: 'diwali',
            title: 'Diwali',
            date: DateTime(2026, 11, 8),
            days: 0,
            hindi: 'दीपावली',
          ),
          _target(
            id: 'holi',
            title: 'Holi',
            date: DateTime(2026, 11, 9),
            days: 1,
            hindi: 'होली',
          ),
          _target(
            id: 'dussehra',
            title: 'Dussehra',
            date: DateTime(2026, 11, 20),
            days: 12,
            hindi: 'दशहरा',
          ),
        ],
        title: 'त्योहारों की उलटी गिनती',
        emptyLabel: 'अभी कोई उलटी गिनती नहीं',
        lang: 'hi',
      );

      // Assert
      final items = (payload['items'] as List).cast<Map<String, dynamic>>();
      expect(items[0]['name'], 'दीपावली');
      expect(items[0]['statusLabel'], 'आज');
      expect(items[1]['name'], 'होली');
      expect(items[1]['statusLabel'], 'कल');
      expect(items[2]['name'], 'दशहरा');
      expect(items[2]['statusLabel'], '12 दिन बाकी');
    });

    test('caps the list at maxItems', () {
      // Arrange
      final targets = List.generate(
        25,
        (i) => _target(
          id: 'f$i',
          title: 'F$i',
          date: DateTime(2026, 11, 8),
          days: i,
        ),
      );

      // Act
      final payload = buildCountdownWidgetPayload(
        targets: targets,
        title: 'Festival Countdowns',
        emptyLabel: 'No countdowns yet',
        lang: 'en',
      );

      // Assert
      expect(payload['items'] as List, hasLength(kCountdownWidgetMaxItems));
    });

    test('empty payload keeps the device zone marker and no items', () {
      // Arrange / Act
      final payload = buildCountdownWidgetPayload(
        targets: const [],
        title: 'Festival Countdowns',
        emptyLabel: 'No countdowns yet',
        lang: 'en',
      );

      // Assert
      expect(payload['timeZone'], '');
      expect(payload['items'], isEmpty);
    });
  });
}
