// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Fires the adhan alarm and re-arms after boot, app update, clock or timezone change. */
class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            AdhanNative.ACTION_FIRE -> {
                val at = intent.getLongExtra("t", 0L)
                val test = intent.getBooleanExtra("test", false)
                val late = System.currentTimeMillis() - at
                if (!test) AdhanNative.markFired(context, at)
                if ((test || late <= AdhanNative.MAX_LATE_MS) && !AdhanNative.silent(context)) {
                    val svc = Intent(context, AdhanService::class.java)
                        .putExtra("p", intent.getStringExtra("p") ?: "")
                        .putExtra("ar", intent.getStringExtra("ar") ?: "")
                    try {
                        if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(svc) else context.startService(svc)
                    } catch (_: Exception) {
                        // Background start refused by the system; the silent text notification still shows.
                    }
                }
                if (!test) AdhanNative.armNext(context)
            }
            AdhanNative.ACTION_ALARM_FIRE -> {
                val at = intent.getLongExtra("t", 0L)
                val late = System.currentTimeMillis() - at
                AdhanNative.markFired(context, at)
                if (late <= AdhanNative.MAX_LATE_ALARM_MS) {
                    val svc = Intent(context, FajrAlarmService::class.java)
                    try {
                        if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(svc) else context.startService(svc)
                    } catch (_: Exception) {
                        // Background start refused; the system alarm clock still shows its own entry.
                    }
                }
                AdhanNative.armNext(context)
            }
            else -> AdhanNative.armNext(context)
        }
    }
}
