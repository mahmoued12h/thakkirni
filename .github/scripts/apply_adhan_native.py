"""Writes MainActivity.kt with the adhan MethodChannel (run after flutter create).
Run from the project directory. Keeps the generated package name."""
from pathlib import Path
import re

kotlin_root = Path("android/app/src/main/kotlin")
existing = list(kotlin_root.rglob("MainActivity.kt")) + list(kotlin_root.rglob("MainActivity.java"))
for f in existing:
    f.unlink()
target = kotlin_root / "com/thakkirni/thakkirni/MainActivity.kt"
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text('''// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.content.Intent
import android.Manifest
import android.content.pm.PackageManager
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "thakkirni/tasmi")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(TasmiSpeech.availability(applicationContext))
                    "start" -> {
                        TasmiSpeech.start(applicationContext) { event ->
                            runOnUiThread {
                                MethodChannel(
                                    flutterEngine.dartExecutor.binaryMessenger,
                                    "thakkirni/tasmi",
                                ).invokeMethod("onTasmiEvent", event)
                            }
                        }
                        result.success(true)
                    }
                    "stop" -> {
                        TasmiSpeech.stop()
                        result.success(true)
                    }
                    "requestPermission" -> {
                        if (TasmiSpeech.hasPermission(applicationContext)) {
                            result.success(true)
                        } else {
                            pendingMicResult = result
                            requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), kMicRequest)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private var pendingMicResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == kMicRequest) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingMicResult?.success(granted)
            pendingMicResult = null
        }
    }

    private companion object {
        const val kMicRequest = 4711
    }
}
''')
manifest = Path("android/app/src/main/AndroidManifest.xml")
print("MainActivity written:", target, "manifest has service:", "AdhanService" in manifest.read_text())
