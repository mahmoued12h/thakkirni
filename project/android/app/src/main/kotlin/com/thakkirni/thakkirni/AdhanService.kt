// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.IBinder
import android.os.PowerManager

/** Foreground service that plays the whole adhan, then stops itself. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var wake: PowerManager.WakeLock? = null
    private var focus: AudioFocusRequest? = null
    private var arabicTitle: String = ""
    private val handler = Handler(Looper.getMainLooper())
    private var restarts = 0
    private var lastPos = 0
    private var finished = false
    private var sourceName = ""
    private var lastDiag = ""
    private val watchdog = object : Runnable {
        override fun run() {
            val mp = player ?: return
            try {
                if (mp.isPlaying) {
                    lastPos = mp.currentPosition
                } else if (!finished) {
                    // Silently paused or stopped by the system before the end: resume.
                    restartFrom(lastPos, "paused")
                    return
                }
            } catch (_: Exception) {}
            handler.postDelayed(this, 1000)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == AdhanNative.ACTION_STOP) {
            finish()
            return START_NOT_STICKY
        }
        val arabic = intent?.getStringExtra("ar") ?: ""
        arabicTitle = arabic
        finished = false
        restarts = 0
        lastPos = 0
        lastDiag = ""
        startAsForeground(arabic)
        stopPlayer()
        play()
        return START_NOT_STICKY
    }

    private fun startAsForeground(arabic: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(
                NotificationChannel("thakkirni_adhan_playing", "تشغيل الأذان", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val stop = PendingIntent.getService(
            this, 7201, Intent(this, AdhanService::class.java).setAction(AdhanNative.ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val open = PendingIntent.getActivity(
            this, 7202, packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "thakkirni_adhan_playing") else Notification.Builder(this)
        val n = b.setSmallIcon(R.drawable.ic_stat_thakkirni)
            .setContentTitle(if (arabic.isEmpty()) "الأذان" else "حان وقت صلاة $arabic")
            .setContentText(if (lastDiag.isEmpty()) "اضغط لإيقاف الأذان" else lastDiag)
            .setContentIntent(open)
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, "إيقاف الأذان", stop).build())
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(7200, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(7200, n)
        }
    }

    private fun play() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "thakkirni:adhan").apply { acquire(6 * 60 * 1000L) }
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= 26) {
            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
                .setAudioAttributes(attrs)
                .setOnAudioFocusChangeListener { /* ignore: the adhan keeps playing */ }
                .build()
            am.requestAudioFocus(focus!!)
        }
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(attrs)
            val name = AdhanNative.sound(this)
            if (name.startsWith("file:")) {
                mp.setDataSource(name.removePrefix("file:"))
            } else {
                val id = resources.getIdentifier(name, "raw", packageName)
                if (id == 0) { finish(); return }
                val afd = resources.openRawResourceFd(id)
                mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
            }
            sourceName = name
            mp.setVolume(1f, 1f)
            mp.setOnCompletionListener {
                val dur = try { mp.duration } catch (_: Exception) { 0 }
                val pos = try { mp.currentPosition } catch (_: Exception) { 0 }
                if (dur > 0 && pos < dur * 0.9 && restarts < 3) restartFrom(pos, "early end $pos/$dur") else finish()
            }
            mp.setOnErrorListener { _, what, extra ->
                restartFrom(lastPos, "error $what/$extra"); true
            }
            mp.prepare()
            mp.start()
            player = mp
            handler.removeCallbacks(watchdog)
            handler.postDelayed(watchdog, 1500)
        } catch (_: Exception) {
            finish()
        }
    }

    private fun restartFrom(pos: Int, why: String) {
        handler.removeCallbacks(watchdog)
        if (finished) return
        if (restarts >= 3) {
            lastDiag = "توقف الأذان: $why"
            refreshNotification()
            finish()
            return
        }
        restarts++
        lastDiag = "أُعيد التشغيل ($why)"
        refreshNotification()
        stopPlayer()
        try {
            val mp = MediaPlayer()
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
            mp.setAudioAttributes(attrs)
            if (sourceName.startsWith("file:")) {
                mp.setDataSource(sourceName.removePrefix("file:"))
            } else {
                val id = resources.getIdentifier(sourceName, "raw", packageName)
                if (id == 0) { finish(); return }
                val afd = resources.openRawResourceFd(id)
                mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
            }
            mp.setVolume(1f, 1f)
            mp.setOnCompletionListener {
                val dur = try { mp.duration } catch (_: Exception) { 0 }
                val p = try { mp.currentPosition } catch (_: Exception) { 0 }
                if (dur > 0 && p < dur * 0.9 && restarts < 3) restartFrom(p, "early end $p/$dur") else finish()
            }
            mp.setOnErrorListener { _, w, e -> restartFrom(lastPos, "error $w/$e"); true }
            mp.prepare()
            if (pos > 0) mp.seekTo(pos)
            mp.start()
            player = mp
            handler.postDelayed(watchdog, 1500)
        } catch (_: Exception) {
            finish()
        }
    }

    private fun refreshNotification() {
        try { startAsForeground(arabicTitle) } catch (_: Exception) {}
    }

    private fun stopPlayer() {
        handler.removeCallbacks(watchdog)
        try { player?.stop() } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
    }

    private fun finish() {
        finished = true
        stopPlayer()
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= 26) focus?.let { am.abandonAudioFocusRequest(it) }
        } catch (_: Exception) {}
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        stopForeground(true)
        stopSelf()
    }

    override fun onDestroy() {
        stopPlayer()
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        super.onDestroy()
    }
}
