import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../features/countdown/providers/countdown_providers.dart';
import '../features/home_widget/domain/countdown_widget_payload.dart';
import '../features/home_widget/domain/panchang_widget_payload.dart';
import 'storage_service.dart';

/// Every Android home-screen widget the app ships.
///
/// The native class names are the contract with the manifest receivers; a
/// mismatch fails silently in the launcher, so they live in one place.
enum HomeWidgetKind {
  countdowns(
    androidName: 'FestivalCountdownWidgetProvider',
    qualifiedName: 'app.tithi.pro.widget.FestivalCountdownWidgetProvider',
  ),
  hero(
    androidName: 'HeroWidgetProvider',
    qualifiedName: 'app.tithi.pro.widget.HeroWidgetProvider',
  ),
  auspicious(
    androidName: 'AuspiciousTimingsWidgetProvider',
    qualifiedName: 'app.tithi.pro.widget.AuspiciousTimingsWidgetProvider',
  ),
  inauspicious(
    androidName: 'InauspiciousTimingsWidgetProvider',
    qualifiedName: 'app.tithi.pro.widget.InauspiciousTimingsWidgetProvider',
  ),
  combined(
    androidName: 'CombinedTimingsWidgetProvider',
    qualifiedName: 'app.tithi.pro.widget.CombinedTimingsWidgetProvider',
  );

  const HomeWidgetKind({
    required this.androidName,
    required this.qualifiedName,
  });

  final String androidName;
  final String qualifiedName;
}

/// Syncs panchang data to the Android home screen widgets.
///
/// Festival countdowns are stored as one JSON object under
/// [kCountdownWidgetDataKey] (`title`, `emptyLabel`, `lang`, `timeZone`,
/// `items`); the panchang widgets read two more documents:
/// [kHeroWidgetDataKey] (one object) and [kTimingsWidgetDataKey] (today and
/// tomorrow, all windows). All keys are read natively from
/// `HomeWidgetPreferences`.
///
/// Every user-visible string is localized on the Dart side at sync time. The
/// native widgets only recompute what they safely can without the ephemeris:
/// countdown day counts (from ISO dates) and which timing window is current
/// (from ISO instants).
///
/// The widget theme (`widget_theme_override`) is owned solely by the widget
/// itself (configure screen on add, long-press → Reconfigure on API 31+).
/// App syncs never write it — see [_migrateWidgetThemeOnce].
class HomeWidgetService {
  const HomeWidgetService();

  static const String _themeKey = 'widget_theme_override';
  static const String _themeMigrationKey = 'widget_theme_own_migration_v1';

  /// Dedup caches: skip platform-channel IPC when a payload is unchanged.
  /// Guarded by Dart's single-threaded event loop — no locking needed.
  static String? _lastSyncedPayload;
  static String? _lastHeroPayload;
  static String? _lastTimingsPayload;

  /// Persists and repaints the festival-countdown widget.
  ///
  /// [title], [emptyLabel] and [lang] are the app's localized strings, so the
  /// widget never falls back to the device language. [dateLabels] carries the
  /// primary-calendar date line per target id (see
  /// `features/home_widget/domain/countdown_widget_payload.dart`).
  /// [timeZoneId] is the place clock's zone, used by the native midnight
  /// recompute so the day counts stay on the app's calendar day.
  Future<void> updateFestivalCountdownWidget(
    List<FestivalCountdownTarget> targets, {
    required String title,
    required String emptyLabel,
    required String lang,
    String? timeZoneId,
    Map<String, String> dateLabels = const {},
  }) async {
    if (!Platform.isAndroid) return;

    try {
      await _migrateWidgetThemeOnce();

      final payload = buildCountdownWidgetPayload(
        targets: targets,
        title: title,
        emptyLabel: emptyLabel,
        lang: lang,
        timeZoneId: timeZoneId,
        dateLabels: dateLabels,
      );

      final jsonString = jsonEncode(payload);
      if (jsonString == _lastSyncedPayload) return;

      await HomeWidget.saveWidgetData<String>(
        kCountdownWidgetDataKey,
        jsonString,
      );
      // Cache only after the repaint broadcast succeeds: a failed notify
      // must be retried by the next sync, not masked by the dedup cache.
      if (await _notify(HomeWidgetKind.countdowns)) {
        _lastSyncedPayload = jsonString;
      }
    } catch (e) {
      debugPrint('HomeWidgetService.update failed: $e');
    }
  }

  /// Persists and repaints the hero and timing widgets.
  ///
  /// [hero] and [timings] are the payloads from
  /// `features/home_widget/domain/panchang_widget_payload.dart`. Each document
  /// dedups independently, so a language-only change repaints everything
  /// while an unchanged hero does not cost a second broadcast.
  Future<void> updatePanchangWidgets({
    required Map<String, dynamic> hero,
    required Map<String, dynamic> timings,
  }) async {
    if (!Platform.isAndroid) return;

    try {
      await _migrateWidgetThemeOnce();

      final heroJson = jsonEncode(hero);
      final timingsJson = jsonEncode(timings);
      final heroChanged = heroJson != _lastHeroPayload;
      final timingsChanged = timingsJson != _lastTimingsPayload;
      if (!heroChanged && !timingsChanged) return;

      if (heroChanged) {
        await HomeWidget.saveWidgetData<String>(kHeroWidgetDataKey, heroJson);
        // Cache only after the repaint broadcast succeeds, so a transient
        // platform-channel failure is retried instead of being deduped away.
        if (await _notify(HomeWidgetKind.hero)) {
          _lastHeroPayload = heroJson;
        }
      }
      if (timingsChanged) {
        await HomeWidget.saveWidgetData<String>(
          kTimingsWidgetDataKey,
          timingsJson,
        );
        // Notify every timing widget even if one host fails; only skip the
        // cache when any repaint was lost, so the next sync retries all three.
        var repainted = true;
        for (final kind in const [
          HomeWidgetKind.auspicious,
          HomeWidgetKind.inauspicious,
          HomeWidgetKind.combined,
        ]) {
          final ok = await _notify(kind);
          repainted = ok && repainted;
        }
        if (repainted) _lastTimingsPayload = timingsJson;
      }
    } catch (e) {
      debugPrint('HomeWidgetService panchang update failed: $e');
    }
  }

  /// One-time migration: the widget theme used to mirror the app theme and was
  /// overwritten on every sync. It is now owned by the widget's own theme
  /// picker, so clear any stale value once (missing key = Auto) and never
  /// touch the key again. Flagged in Hive so it runs exactly once ever —
  /// a static would re-run (and wipe the user's choice) on every restart.
  Future<void> _migrateWidgetThemeOnce() async {
    try {
      final box = StorageService().getSettingsBox();
      if (box.get(_themeMigrationKey) == true) return;
      // Null data deletes the key on the native side.
      await HomeWidget.saveWidgetData<String>(_themeKey, null);
      await box.put(_themeMigrationKey, true);
    } catch (e) {
      debugPrint('HomeWidgetService theme migration skipped: $e');
    }
  }

  /// Returns false (instead of throwing) when the repaint broadcast fails, so
  /// callers can decide whether the payload is safe to dedup.
  Future<bool> _notify(HomeWidgetKind kind) async {
    try {
      await HomeWidget.updateWidget(
        name: kind.androidName,
        qualifiedAndroidName: kind.qualifiedName,
      );
      return true;
    } catch (e) {
      debugPrint('HomeWidgetService notify ${kind.name} failed: $e');
      return false;
    }
  }

  Future<bool> isRequestPinSupported() async {
    if (!Platform.isAndroid) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      return supported ?? false;
    } catch (e) {
      debugPrint('isRequestPinSupported failed: $e');
      return false;
    }
  }

  Future<bool> requestPinWidget([
    HomeWidgetKind kind = HomeWidgetKind.countdowns,
  ]) async {
    if (!Platform.isAndroid) return false;
    try {
      final supported = await isRequestPinSupported();
      if (!supported) return false;
      await HomeWidget.requestPinWidget(
        qualifiedAndroidName: kind.qualifiedName,
      );
      return true;
    } catch (e) {
      debugPrint('requestPinWidget failed: $e');
      return false;
    }
  }

  Future<bool> isWidgetSupported() async {
    if (!Platform.isAndroid) return false;
    return true;
  }
}
