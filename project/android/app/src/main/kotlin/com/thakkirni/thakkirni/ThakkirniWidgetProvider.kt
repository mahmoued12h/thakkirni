package com.thakkirni.thakkirni

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray

/**
 * Home-screen widget that rotates through ayat, hadith and sunnah items the app
 * itself wrote into its shared preferences (key flutter.widget_items_v1).
 * The widget never contains text of its own, and every item is labelled pending review.
 */
class ThakkirniWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            render(context, manager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT) {
            val prefs = context.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE)
            prefs.edit().putInt(KEY_OFFSET, prefs.getInt(KEY_OFFSET, 0) + 1).apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, ThakkirniWidgetProvider::class.java))
            for (id in ids) {
                render(context, manager, id)
            }
        }
    }

    private fun render(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.thakkirni_widget)
        var kind = "ذَكِّرْنِي"
        var text = "افتح التطبيق مرة لتجهيز الآيات والأحاديث هنا"
        var source = ""
        try {
            val raw = context
                .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                .getString(FLUTTER_KEY, null)
            if (raw != null) {
                val items = JSONArray(raw)
                if (items.length() > 0) {
                    val offset = context.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE).getInt(KEY_OFFSET, 0)
                    val slot = (System.currentTimeMillis() / slotMillis(context)).toInt()
                    val index = Math.floorMod(slot + offset, items.length())
                    val item = items.getJSONObject(index)
                    kind = item.optString("kind", kind)
                    text = item.optString("text", text)
                    source = item.optString("source", "")
                }
            }
        } catch (e: Exception) {
            // Keep the placeholder text if the stored data cannot be read.
        }
        views.setTextViewTextSize(R.id.thakkirni_widget_text, android.util.TypedValue.COMPLEX_UNIT_SP, textSp(context))
        views.setTextViewText(R.id.thakkirni_widget_kind, kind)
        views.setTextViewText(R.id.thakkirni_widget_text, text)
        views.setTextViewText(R.id.thakkirni_widget_source, source)

        val next = Intent(context, ThakkirniWidgetProvider::class.java).apply { action = ACTION_NEXT }
        val nextPending = PendingIntent.getBroadcast(
            context, 0, next, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.thakkirni_widget_text, nextPending)
        views.setOnClickPendingIntent(R.id.thakkirni_widget_source, nextPending)

        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        if (launch != null) {
            val openPending = PendingIntent.getActivity(
                context, 1, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.thakkirni_widget_kind, openPending)
        }
        manager.updateAppWidget(id, views)
    }

    private fun longPref(context: Context, key: String, default: Long): Long = try {
        context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE).getLong(key, default)
    } catch (e: Exception) {
        default
    }

    /** Rotation interval chosen in the app's widget settings (minutes, 15 to 720). */
    private fun slotMillis(context: Context): Long =
        longPref(context, "flutter.widget_slot_minutes", 30L).coerceIn(15L, 720L) * 60L * 1000L

    /** Text size chosen in the app's widget settings (sp, 12 to 26). */
    private fun textSp(context: Context): Float =
        longPref(context, "flutter.widget_text_sp", 17L).coerceIn(12L, 26L).toFloat()

    companion object {
        const val ACTION_NEXT = "com.thakkirni.thakkirni.WIDGET_NEXT"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val FLUTTER_KEY = "flutter.widget_items_v1"
        private const val OWN_PREFS = "thakkirni_widget"
        private const val KEY_OFFSET = "offset"
        private const val SLOT_MILLIS = 30L * 60L * 1000L
    }
}
