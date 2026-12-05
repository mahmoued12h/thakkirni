// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "thakkirni/adhan_native")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "arm" -> result.success(AdhanNative.armNext(applicationContext))
                        "test" -> result.success(AdhanNative.armTest(applicationContext, (call.argument<Int>("seconds") ?: 10)))
                        "stop" -> {
                            startService(Intent(applicationContext, AdhanService::class.java).setAction(AdhanNative.ACTION_STOP))
                            result.success(true)
                        }
                        "alarmTest" -> result.success(AdhanNative.armAlarmTest(applicationContext, (call.argument<Int>("seconds") ?: 60)))
                        "alarmStop" -> {
                            startService(Intent(applicationContext, FajrAlarmService::class.java).setAction(AdhanNative.ACTION_ALARM_STOP))
                            result.success(true)
                        }
                        "keepAwake" -> {
                            val on = call.argument<Boolean>("on") ?: false
                            runOnUiThread {
                                if (on) window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                else window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                            result.success(true)
                        }
                        "updateWidget" -> {
                            val mgr = android.appwidget.AppWidgetManager.getInstance(applicationContext)
                            val ids = mgr.getAppWidgetIds(android.content.ComponentName(applicationContext, ThakkirniWidgetProvider::class.java))
                            val i = Intent(applicationContext, ThakkirniWidgetProvider::class.java)
                                .setAction(android.appwidget.AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                                .putExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                            sendBroadcast(i)
                            result.success(ids.size)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("adhan_native", e.message, null)
                }
            }
    }
}
