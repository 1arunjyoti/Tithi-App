package app.tithi.pro.widget

import org.json.JSONArray
import org.json.JSONObject
import java.text.NumberFormat
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale

/**
 * Shared parsing for the festival countdown widget, used by both the
 * [FestivalCountdownWidgetProvider] (header) and the
 * [FestivalCountdownWidgetService] factory (list rows).
 *
 * The Dart side sends one document:
 * `{ title, emptyLabel, lang, timeZone, items: [...] }`. Every user-visible
 * string is already localized there; the native side only recomputes the day
 * count from the ISO date, relative to the place clock's zone, so a midnight
 * rollover keeps matching the app. A legacy bare array is still accepted.
 *
 * Single-sourced so the midnight-recompute rule can't diverge between the two.
 * Bounded to [MAX_ITEMS]; payloads beyond that are truncated (memory cap).
 */
object WidgetCountdownData {

    const val KEY_DATA = "festival_widget_data"
    const val KEY_THEME = "widget_theme_override"
    const val PREFS_NAME = "HomeWidgetPreferences"
    const val MAX_ITEMS = 20

    private val ISO_FORMATTER: DateTimeFormatter =
        DateTimeFormatter.ofPattern("yyyy-MM-dd")

    data class WidgetItem(
        val title: String,
        val name: String,
        val daysRemaining: Int,
        val dateLabel: String,
        val statusLabel: String,
    )

    data class Payload(
        val title: String,
        val emptyLabel: String,
        val lang: String,
        val timeZoneId: String?,
        val items: List<WidgetItem>,
    )

    fun parsePayload(jsonString: String?): Payload {
        if (jsonString.isNullOrBlank()) return emptyPayload()
        val trimmed = jsonString.trim()
        return try {
            if (trimmed.startsWith("{")) {
                parseObject(JSONObject(trimmed))
            } else {
                parseLegacyArray(JSONArray(trimmed))
            }
        } catch (e: Exception) {
            emptyPayload()
        }
    }

    private fun emptyPayload(): Payload = Payload(
        title = "",
        emptyLabel = "",
        lang = "en",
        timeZoneId = null,
        items = emptyList(),
    )

    private fun parseObject(obj: JSONObject): Payload {
        val lang = obj.optString("lang", "en").ifBlank { "en" }
        val timeZoneId = obj.optString("timeZone", "").ifBlank { null }
        val today = todayInZone(timeZoneId)
        val array = obj.optJSONArray("items") ?: JSONArray()
        return Payload(
            title = obj.optString("title", ""),
            emptyLabel = obj.optString("emptyLabel", ""),
            lang = lang,
            timeZoneId = timeZoneId,
            items = parseItems(array, today, lang),
        )
    }

    /** Pre-object payloads were a bare array with no language/zone metadata. */
    private fun parseLegacyArray(array: JSONArray): Payload = Payload(
        title = "",
        emptyLabel = "",
        lang = "en",
        timeZoneId = null,
        items = parseItems(array, LocalDate.now(), "en"),
    )

    private fun parseItems(
        array: JSONArray,
        today: LocalDate,
        lang: String,
    ): List<WidgetItem> {
        // Per-item isolation: one malformed object must not blank the whole
        // widget (the Dart side isolates per-ID for the same reason).
        return (0 until minOf(array.length(), MAX_ITEMS)).mapNotNull { i ->
            try {
                parseOne(array.getJSONObject(i), today, lang)
            } catch (e: Exception) {
                null
            }
        }
    }

    private fun parseOne(
        obj: JSONObject,
        today: LocalDate,
        lang: String,
    ): WidgetItem? {
        val dateIso = obj.optString("date", "")
        // Recompute from dateIso so the widget stays accurate after
        // midnight without requiring the app to run. A missing/unparseable
        // date has no truthful count — drop the row instead of freezing a
        // stale fallback number forever.
        val computedDays = recomputeDaysRemaining(dateIso, today)
            ?: return null
        // Drop passed festivals natively: the next occurrence (often next
        // year) can only be computed by the Dart/Jyotish engine, so until
        // the app syncs again the row would otherwise sit on "Passed"
        // forever. Hiding keeps the widget truthful; the empty view covers
        // the all-passed case.
        if (computedDays < 0) return null
        val storedDays = obj.optInt("daysRemaining", 0)
        val storedStatus = obj.optString("statusLabel", "")
        val statusLabel = when {
            // Fresh sync (same day count): keep the app-language label
            // the Dart side sent (see HomeWidgetService lang/status).
            computedDays == storedDays && storedStatus.isNotBlank() -> storedStatus
            computedDays == 0 -> todayLabel(lang)
            computedDays == 1 -> tomorrowLabel(lang)
            computedDays > 1 -> daysToGoLabel(computedDays, lang)
            else -> storedStatus
        }
        return WidgetItem(
            title = obj.optString("title", obj.optString("name", "")),
            name = obj.optString("name", ""),
            daysRemaining = computedDays,
            dateLabel = obj.optString("dateLabel", ""),
            statusLabel = statusLabel,
        )
    }

    /**
     * Days from [today] to [dateIso], or null when the date is missing or
     * unparseable (the caller drops the row — a dateless row has no
     * truthful count, and keeping a stale fallback would freeze a wrong
     * number on the widget forever).
     */
    fun recomputeDaysRemaining(
        dateIso: String,
        today: LocalDate = LocalDate.now(),
    ): Int? {
        if (dateIso.isBlank()) return null
        return try {
            val target = LocalDate.parse(dateIso, ISO_FORMATTER)
            val days = ChronoUnit.DAYS.between(today, target)
            // Long→Int overflow guard (far-future dates): clamp instead of
            // wrapping to a negative that would wrongly drop the row.
            days.coerceIn(Int.MIN_VALUE.toLong(), Int.MAX_VALUE.toLong()).toInt()
        } catch (e: Exception) {
            null
        }
    }

    /**
     * "Today" in the place clock's zone. The app's day is the place clock's
     * date (a manually picked place can be in another zone), so the widget
     * must not fall back to the device date when a zone is known.
     */
    fun todayInZone(timeZoneId: String?): LocalDate =
        WidgetSupport.todayInZone(timeZoneId)

    fun todayLabel(lang: String): String = when (lang) {
        "hi" -> "आज"
        "bn" -> "আজ"
        "sa" -> "अद्य"
        else -> "Today"
    }

    fun tomorrowLabel(lang: String): String = when (lang) {
        "hi" -> "कल"
        "bn" -> "আগামীকাল"
        "sa" -> "श्वः"
        else -> "Tomorrow"
    }

    fun daysToGoLabel(days: Int, lang: String): String = when (lang) {
        "hi" -> "$days दिन बाकी"
        "bn" -> "$days দিন বাকি"
        "sa" -> "$days दिनानि शेषाणि"
        else -> "$days days to go"
    }

    fun dayUnitLabel(days: Int, lang: String): String {
        val singular = when (lang) {
            "hi", "bn" -> "दिन"
            "sa" -> "दिनम्"
            else -> "day"
        }
        val plural = when (lang) {
            "hi", "bn" -> "दिन"
            "sa" -> "दिनानि"
            else -> "days"
        }
        return if (days == 1) singular else plural
    }

    /**
     * Locale digits matching the app's pill: Devanagari for hi, Bengali for
     * bn, Latin for sa/en (CLDR `sa` numbering is Latin). The explicit
     * `-u-nu-` tag pins the numbering system so a JDK default cannot drift.
     */
    fun formatNumber(value: Int, lang: String): String {
        val tag = when (lang) {
            "hi" -> "hi-IN-u-nu-deva"
            "bn" -> "bn-BD-u-nu-beng"
            "sa" -> "sa-IN-u-nu-latn"
            else -> "en-u-nu-latn"
        }
        return try {
            NumberFormat.getIntegerInstance(Locale.forLanguageTag(tag))
                .format(value)
        } catch (e: Exception) {
            value.toString()
        }
    }
}
