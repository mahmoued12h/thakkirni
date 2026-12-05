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
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Plain Fajr alarm: rings like an ordinary alarm clock, with a stop button and
 * a snooze button. The phone's own alarm tone loops until it is stopped; the
 * chosen adhan plays once. Nothing runs while the screen is off and no alarm is
 * due: the system alarm clock starts this service and it stops itself.
 */
class FajrAlarmService : Service() {
    companion object {
        /** The alarm never rings longer than this, so the phone stays light. */
        const val MAX_RING_MS = 10 * 60 * 1000L
        private const val CHANNEL_ID = "thakkirni_fajr_alarm"
        private const val NOTIFICATION_ID = 7300
        private const val REQ_STOP = 7301
        private const val REQ_SNOOZE = 7302
        private const val REQ_OPEN = 7303
    }

    private var player: MediaPlayer? = null
    private var wake: PowerManager.WakeLock? = null
    private var vibrator: Vibrator? = null
    private var focus: AudioFocusRequest? = null
    private val handler = Handler(Looper.getMainLooper())
    private val stopRunnable = Runnable { finish() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            AdhanNative.ACTION_ALARM_STOP -> {
                finish()
                return START_NOT_STICKY
            }
            AdhanNative.ACTION_ALARM_SNOOZE -> {
                AdhanNative.armAlarmSnooze(this, AdhanNative.alarmSnoozeMinutes(this))
                finish()
                return START_NOT_STICKY
            }
        }
        startAsForeground()
        play()
        if (AdhanNative.alarmVibrate(this)) startVibration()
        handler.removeCallbacks(stopRunnable)
        handler.postDelayed(stopRunnable, MAX_RING_MS)
        return START_NOT_STICKY
    }

    private fun startAsForeground() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(CHANNEL_ID, "منبه الفجر", NotificationManager.IMPORTANCE_HIGH)
            channel.setSound(null, null)
            channel.enableVibration(false)
            channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(channel)
        }
        val stop = PendingIntent.getService(
            this, REQ_STOP,
            Intent(this, FajrAlarmService::class.java).setAction(AdhanNative.ACTION_ALARM_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val snooze = PendingIntent.getService(
            this, REQ_SNOOZE,
            Intent(this, FajrAlarmService::class.java).setAction(AdhanNative.ACTION_ALARM_SNOOZE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val open = PendingIntent.getActivity(
            this, REQ_OPEN, packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val snoozeMinutes = AdhanNative.alarmSnoozeMinutes(this)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL_ID) else Notification.Builder(this)
        val n = builder
            .setSmallIcon(R.drawable.ic_stat_thakkirni)
            .setContentTitle("منبه الفجر")
            .setContentText("حان وقت الاستعداد لصلاة الفجر")
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(Notification.Action.Builder(null, "إيقاف", stop).build())
            .addAction(Notification.Action.Builder(null, "غفوة $snoozeMinutes دقائق", snooze).build())
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, n)
        }
    }

    private fun play() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "thakkirni:fajr_alarm").apply { acquire(MAX_RING_MS + 60_000L) }
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= 26) {
            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
                .setAudioAttributes(attrs)
                .setOnAudioFocusChangeListener { /* the alarm keeps ringing */ }
                .build()
            am.requestAudioFocus(focus!!)
        }
        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(attrs)
            if (AdhanNative.alarmSound(this) == "adhan") {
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
                mp.setOnCompletionListener { finish() }
            } else {
                val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                if (uri == null) { finish(); return }
                mp.setDataSource(this, uri)
                mp.isLooping = true
            }
            mp.setOnErrorListener { _, _, _ -> finish(); true }
            mp.prepare()
            mp.start()
            player = mp
        } catch (_: Exception) {
            finish()
        }
    }

    @Suppress("DEPRECATION")
    private fun startVibration() {
        try {
            vibrator = if (Build.VERSION.SDK_INT >= 31) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                manager.defaultVibrator
            } else {
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            val pattern = longArrayOf(0, 800, 600)
            if (Build.VERSION.SDK_INT >= 26) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                vibrator?.vibrate(pattern, 0)
            }
        } catch (_: Exception) {
            vibrator = null
        }
    }

    private fun finish() {
        handler.removeCallbacks(stopRunnable)
        try { player?.stop() } catch (_: Exception) {}
        try { player?.release() } catch (_: Exception) {}
        player = null
        try { vibrator?.cancel() } catch (_: Exception) {}
        vibrator = null
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= 26) focus?.let { am.abandonAudioFocusRequest(it) }
        } catch (_: Exception) {}
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        stopForeground(true)
        stopSelf()
    }

    override fun onDestroy() {
        try { player?.release() } catch (_: Exception) {}
        player = null
        try { vibrator?.cancel() } catch (_: Exception) {}
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        super.onDestroy()
    }
}
