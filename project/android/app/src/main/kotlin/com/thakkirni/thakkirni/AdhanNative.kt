// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/**
 * Native adhan engine. The Dart side stores a rolling window of precomputed
 * prayer times in shared preferences (key flutter.adhan_native_plan_v1). This
 * object arms ONE system alarm clock for the next time, and every fired alarm
 * arms the following one, so the adhan keeps coming without the app being open.
 */
object AdhanNative {
    const val ACTION_FIRE = "com.thakkirni.thakkirni.ADHAN_FIRE"
    const val ACTION_STOP = "com.thakkirni.thakkirni.ADHAN_STOP"
    const val ACTION_ARM = "com.thakkirni.thakkirni.ADHAN_ARM"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val PLAN_KEY = "flutter.adhan_native_plan_v1"
    private const val OWN_PREFS = "thakkirni_adhan_native"
    private const val KEY_LAST_FIRED = "last_fired"
    private const val REQ_NEXT = 7101
    private const val REQ_TEST = 7102
    /** An alarm that fires later than this after its time (phone was off or asleep) is skipped. */
    const val MAX_LATE_MS = 10 * 60 * 1000L

    data class Entry(val at: Long, val prayer: String, val arabic: String)

    private fun plan(context: Context): JSONObject? {
        val raw = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(PLAN_KEY, null) ?: return null
        return try { JSONObject(raw) } catch (_: Exception) { null }
    }

    fun sound(context: Context): String = plan(context)?.optString("sound", "") ?: ""
    fun silent(context: Context): Boolean = plan(context)?.optBoolean("silent", false) ?: false

    fun entries(context: Context): List<Entry> {
        val arr = plan(context)?.optJSONArray("times") ?: return emptyList()
        val out = ArrayList<Entry>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            out.add(Entry(o.optLong("t"), o.optString("p"), o.optString("ar")))
        }
        return out
    }

    fun nextEntry(context: Context, after: Long): Entry? {
        val lastFired = context.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE).getLong(KEY_LAST_FIRED, 0L)
        val floor = maxOf(after, lastFired)
        return entries(context).filter { it.at > floor + 1000 }.minByOrNull { it.at }
    }

    fun markFired(context: Context, at: Long) {
        context.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE).edit().putLong(KEY_LAST_FIRED, at).apply()
    }

    private fun firePending(context: Context, req: Int, e: Entry?, test: Boolean): PendingIntent {
        val i = Intent(context, AdhanReceiver::class.java).setAction(ACTION_FIRE)
            .putExtra("t", e?.at ?: 0L).putExtra("p", e?.prayer ?: "test")
            .putExtra("ar", e?.arabic ?: "تجربة الأذان").putExtra("test", test)
        return PendingIntent.getBroadcast(context, req, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /** Arms the next alarm; returns its time in epoch ms, or 0 when none is left. */
    fun armNext(context: Context): Long {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val next = nextEntry(context, System.currentTimeMillis())
        val pi = firePending(context, REQ_NEXT, next, false)
        if (next == null) {
            am.cancel(pi)
            return 0L
        }
        val open = PendingIntent.getActivity(
            context, 7103,
            context.packageManager.getLaunchIntentForPackage(context.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.setAlarmClock(AlarmManager.AlarmClockInfo(next.at, open), pi)
        return next.at
    }

    fun armTest(context: Context, seconds: Int): Long {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val at = System.currentTimeMillis() + seconds * 1000L
        val open = PendingIntent.getActivity(
            context, 7104,
            context.packageManager.getLaunchIntentForPackage(context.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val pi = firePending(context, REQ_TEST, Entry(at, "test", "تجربة الأذان"), true)
        am.setAlarmClock(AlarmManager.AlarmClockInfo(at, open), pi)
        return at
    }
}
