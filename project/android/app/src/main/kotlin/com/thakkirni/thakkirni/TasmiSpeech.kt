// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
package com.thakkirni.thakkirni

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat

/**
 * On-device speech recognition for tasmi.
 *
 * Only the on-device recogniser is ever created here
 * (SpeechRecognizer.createOnDeviceSpeechRecognizer), so the audio is processed
 * by the phone's own model and is never sent to a network service. Nothing is
 * written to disk. When the phone has no on-device Arabic model the feature
 * reports that instead of falling back to the network recogniser.
 */
object TasmiSpeech {
    private var recognizer: SpeechRecognizer? = null
    private var emit: ((Map<String, Any>) -> Unit)? = null

    fun availability(context: Context): Map<String, Any> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return mapOf(
                "ok" to false,
                "reason" to "android_version",
                "detail" to "Android ${Build.VERSION.RELEASE}",
            )
        }
        return try {
            val probe = SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
            probe.destroy()
            mapOf("ok" to true, "reason" to "")
        } catch (t: Throwable) {
            mapOf(
                "ok" to false,
                "reason" to "no_service",
                "detail" to (t.message ?: ""),
            )
        }
    }

    fun hasPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    fun start(context: Context, sink: (Map<String, Any>) -> Unit) {
        emit = sink
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            sink(mapOf("type" to "error", "reason" to "android_version"))
            return
        }
        if (!hasPermission(context)) {
            sink(mapOf("type" to "error", "reason" to "permission_denied"))
            return
        }
        release()
        val r = try {
            SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
        } catch (t: Throwable) {
            sink(mapOf("type" to "error", "reason" to "no_service", "detail" to (t.message ?: "")))
            return
        }
        recognizer = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(eventType: Int, params: Bundle?) {}

            override fun onPartialResults(partialResults: Bundle?) {
                val words = words(partialResults)
                if (words.isNotEmpty()) emit?.invoke(mapOf("type" to "partial", "words" to words))
            }

            override fun onResults(results: Bundle?) {
                val words = words(results)
                emit?.invoke(mapOf("type" to "final", "words" to words))
                release()
            }

            override fun onError(error: Int) {
                emit?.invoke(mapOf("type" to "error", "reason" to reasonFor(error)))
                release()
            }
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, context.packageName)
        }
        try {
            r.startListening(intent)
        } catch (t: Throwable) {
            sink(mapOf("type" to "error", "reason" to "other", "detail" to (t.message ?: "")))
            release()
        }
    }

    fun stop() {
        val r = recognizer ?: return
        try {
            r.stopListening()
        } catch (_: Throwable) {
            // Already finished.
        }
        release()
    }

    private fun release() {
        val r = recognizer ?: return
        recognizer = null
        try {
            r.cancel()
            r.destroy()
        } catch (_: Throwable) {
            // Nothing left to release.
        }
    }

    private fun words(bundle: Bundle?): List<String> {
        val list = bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION) ?: return emptyList()
        val text = list.firstOrNull() ?: return emptyList()
        return text.split(Regex("\\s+")).filter { it.isNotBlank() }
    }

    private fun reasonFor(error: Int): String = when (error) {
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission_denied"
        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED -> "no_arabic_model"
        SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE -> "no_arabic_model"
        else -> "other"
    }
}
