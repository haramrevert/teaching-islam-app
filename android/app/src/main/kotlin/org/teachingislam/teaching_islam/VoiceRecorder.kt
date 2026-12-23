package org.teachingislam.teaching_islam

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Records the learner reading aloud and plays it back (lib/features/voice/).
 * There is only ever one recording, in the app's cache: it is never sent anywhere, Android does
 * not back that folder up, and it is deleted when the learner leaves the page or the app starts.
 */
class VoiceRecorder(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "org.teachingislam/voice")
    private val folder = File(activity.cacheDir, "voice")
    private val file = File(folder, "voice.m4a")
    private var recorder: MediaRecorder? = null
    private var player: MediaPlayer? = null

    /** Answered when the learner has replied to Android's microphone question. */
    private var asking: MethodChannel.Result? = null

    /** Answered when the recording has played to its end or was stopped. */
    private var playing: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
        folder.deleteRecursively()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "ask" -> ask(result)
                "start" -> {
                    start()
                    result.success(null)
                }
                "level" -> result.success(recorder?.maxAmplitude ?: 0)
                "stop" -> result.success(stop())
                "play" -> play(result)
                "stopPlaying" -> {
                    stopPlaying()
                    result.success(null)
                }
                "clear" -> {
                    clear()
                    result.success(null)
                }
                "openSettings" -> {
                    activity.startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${activity.packageName}")
                        )
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("voice", e.message, null)
        }
    }

    private fun mayRecord() =
        activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    private fun ask(result: MethodChannel.Result) {
        if (mayRecord()) {
            result.success("granted")
            return
        }
        asking?.success("denied")
        asking = result
        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST)
    }

    /** Called by [AppActivity] with Android's answer. */
    fun onPermissionAnswer(requestCode: Int) {
        if (requestCode != REQUEST) return
        val answer = when {
            mayRecord() -> "granted"
            // Android will show the question again next time.
            activity.shouldShowRequestPermissionRationale(Manifest.permission.RECORD_AUDIO) ->
                "denied"
            // Android no longer asks: only its settings can allow it now.
            else -> "blocked"
        }
        asking?.success(answer)
        asking = null
    }

    private fun start() {
        clear()
        folder.mkdirs()
        val r =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(activity)
            else @Suppress("DEPRECATION") MediaRecorder()
        try {
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioSamplingRate(44100)
            r.setAudioEncodingBitRate(96000)
            r.setOutputFile(file.absolutePath)
            r.prepare()
            r.start()
        } catch (e: Exception) {
            r.release()
            file.delete()
            throw e
        }
        recorder = r
    }

    /** Whether there is now a recording to listen to. */
    private fun stop(): Boolean {
        val r = recorder ?: return file.exists()
        recorder = null
        return try {
            r.stop()
            true
        } catch (e: RuntimeException) {
            // Android throws when nothing was recorded, such as after a very short tap.
            file.delete()
            false
        } finally {
            r.release()
        }
    }

    private fun play(result: MethodChannel.Result) {
        stopPlaying()
        val p = MediaPlayer()
        try {
            p.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            p.setDataSource(file.absolutePath)
            p.setOnCompletionListener { stopPlaying() }
            p.setOnErrorListener { _, _, _ ->
                stopPlaying()
                true
            }
            p.prepare()
            p.start()
        } catch (e: Exception) {
            p.release()
            throw e
        }
        player = p
        playing = result
    }

    private fun stopPlaying() {
        player?.release()
        player = null
        playing?.success(null)
        playing = null
    }

    private fun clear() {
        stopPlaying()
        stop()
        folder.deleteRecursively()
    }

    fun close() {
        clear()
        channel.setMethodCallHandler(null)
    }

    private companion object {
        const val REQUEST = 7301
    }
}
