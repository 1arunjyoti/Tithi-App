package app.tithi.pro.widget

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import androidx.core.content.ContextCompat
import app.tithi.pro.R

/**
 * Collection backing for the festival countdown widget ListView.
 *
 * Every pinned countdown gets a row; the ListView scrolls internally when the
 * widget is too small, so cards are never hidden and no blank gap appears —
 * leftover space belongs to the list itself.
 *
 * The row mirrors the in-app `FestivalCountdownTile`: name + primary-calendar
 * date line on the left, a compact accent day-count pill on the right. The
 * pill text is recomputed from the ISO date so a midnight rollover keeps the
 * app's day count without the app running.
 *
 * Memory: the factory caches at most [WidgetCountdownData.MAX_ITEMS] small
 * data objects, re-parsed only in [onCreate]/[onDataSetChanged] (i.e. on
 * notifyAppWidgetViewDataChanged). [onDestroy] drops the reference.
 * No static Context or views are held.
 */
class FestivalCountdownWidgetService : RemoteViewsService() {

    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        CountdownFactory(applicationContext)

    class CountdownFactory(
        private val context: Context,
    ) : RemoteViewsFactory {

        private var items: List<WidgetCountdownData.WidgetItem> = emptyList()
        private var lang: String = "en"
        private var forceDark: Boolean? = null // null = system (night resources)

        override fun onCreate() = load()

        override fun onDataSetChanged() = load()

        private fun load() {
            // Runs on the host's binder thread: never let a locked/broken
            // prefs store kill the factory — keep the last good rows so the
            // widget degrades to "stale" instead of going blank/crashing.
            try {
                val prefs = context.getSharedPreferences(
                    WidgetCountdownData.PREFS_NAME,
                    Context.MODE_PRIVATE,
                )
                val payload = WidgetCountdownData.parsePayload(
                    prefs.getString(WidgetCountdownData.KEY_DATA, null),
                )
                items = payload.items
                lang = payload.lang
                forceDark = when (prefs.getString(WidgetCountdownData.KEY_THEME, "system")) {
                    "dark" -> true
                    "light" -> false
                    else -> null
                }
            } catch (_: Exception) {
                // Keep previous items/lang/forceDark.
            }
        }

        override fun onDestroy() {
            items = emptyList()
        }

        override fun getCount(): Int = items.size

        override fun getViewAt(position: Int): RemoteViews {
            val item = items.getOrNull(position)
            val views = RemoteViews(context.packageName, R.layout.widget_festival_item)
            if (item != null) {
                views.setTextViewText(
                    R.id.widget_name,
                    if (item.name.isNotBlank()) item.name else item.title,
                )
                views.setTextViewText(R.id.widget_date, item.dateLabel)
                views.setTextViewText(
                    R.id.widget_days_pill,
                    "${WidgetCountdownData.formatNumber(item.daysRemaining, lang)} " +
                        WidgetCountdownData.dayUnitLabel(item.daysRemaining, lang),
                )
                // Screen readers hear the full "N days to go" wording, like
                // the in-app pill's semantics label.
                views.setContentDescription(R.id.widget_days_pill, item.statusLabel)

                // Tap a row opens the app via the template PendingIntent (launcher-
                // style, reuses the existing task). The fill-in carries no
                // data/extra so every row resolves to the identical intent as
                // the launcher tap — per-row data URIs would make each tap a
                // distinct intent and risk a separate task/window.
                val fillIn = Intent()
                views.setOnClickFillInIntent(R.id.widget_row, fillIn)
            }

            // Theme applies to EVERY row view, including the out-of-range
            // fallback above — otherwise a recycled blank row can keep the
            // previous palette while the rest of the widget has switched.
            // System (null) uses night resources as-is.
            when (forceDark) {
                true -> applyRowTheme(views, isDark = true)
                false -> applyRowTheme(views, isDark = false)
                null -> Unit
            }
            return views
        }

        private fun applyRowTheme(views: RemoteViews, isDark: Boolean) {
            fun c(light: Int, dark: Int): Int =
                ContextCompat.getColor(context, if (isDark) dark else light)
            views.setInt(
                R.id.widget_days_pill,
                "setBackgroundResource",
                if (isDark) R.drawable.widget_pill_background_dark
                else R.drawable.widget_pill_background_light,
            )
            val title = c(
                R.color.widget_title_text_light,
                R.color.widget_title_text_dark,
            )
            val accent = c(
                R.color.widget_accent_text_light,
                R.color.widget_accent_text_dark,
            )
            views.setTextColor(R.id.widget_name, title)
            views.setTextColor(R.id.widget_date, accent)
            views.setTextColor(R.id.widget_days_pill, accent)
            // The calendar glyph follows the accent in forced themes; system
            // mode keeps the night-aware `android:tint` from the layout.
            views.setInt(R.id.widget_date_icon, "setColorFilter", accent)
        }

        override fun getLoadingView(): RemoteViews? = null

        override fun getViewTypeCount(): Int = 1

        override fun getItemId(position: Int): Long = position.toLong()

        // Must be false: rows are filtered by date (passed festivals drop),
        // so positions shift on every midnight refresh. Stable IDs bound to
        // positions would make the launcher animate/recycle the wrong rows.
        override fun hasStableIds(): Boolean = false
    }
}
