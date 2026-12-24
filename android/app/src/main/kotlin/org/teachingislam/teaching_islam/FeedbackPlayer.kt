package org.teachingislam.teaching_islam

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Plays the sounds and vibrations of lib/features/feedback/. Sounds count as interface
 * sounds: they follow the ringer's volume and don't interrupt music.
 */
class FeedbackPlayer(private val context: Context) : MethodChannel.MethodCallHandler {
    private class Beat(val at: Int, val touch: String, val strength: Float)

    private val handler = Handler(Looper.getMainLooper())
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val vibrator: Vibrator =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager)
                .defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

    private var pool: SoundPool? = null
    private val sounds = mutableMapOf<String, Int>()
    private val ready = mutableSetOf<Int>()
    private var wanted = 0
    private var stream = 0

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "play") {
            result.notImplemented()
            return
        }
        try {
            result.success(play(call))
        } catch (e: Exception) {
            result.error("play-failed", e.message, null)
        }
    }

    private fun play(call: MethodCall): String {
        val sound = call.argument<String>("sound")
        val beats = call.argument<List<Map<String, Any>>>("beats")?.map {
            Beat(
                (it["at"] as Number).toInt(),
                it["touch"] as String,
                (it["strength"] as Number).toFloat().coerceIn(0f, 1f)
            )
        }
        val mode = audio.ringerMode
        val hear = sound != null && mode == AudioManager.RINGER_MODE_NORMAL &&
            audio.getStreamVolume(AudioManager.STREAM_SYSTEM) > 0
        val mayFeel = beats != null && mode != AudioManager.RINGER_MODE_SILENT
        val feel = mayFeel && vibrator.hasVibrator()
        // A new moment replaces the one before it.
        handler.removeCallbacksAndMessages(null)
        val load = if (hear) load(sound!!) else 0
        handler.postDelayed({
            if (hear) start(load)
            if (feel) vibrate(beats!!)
        }, (call.argument<Number>("delay") ?: 0).toLong())
        return when {
            hear || feel -> "played"
            mayFeel && sound == null -> "noVibrator"
            else -> "phoneSilent"
        }
    }

    private fun load(asset: String): Int {
        val p = pool ?: SoundPool.Builder()
            .setMaxStreams(2)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
            .also {
                it.setOnLoadCompleteListener { _, id, status ->
                    if (status == 0) {
                        ready.add(id)
                        if (id == wanted) start(id)
                    }
                }
                pool = it
            }
        return sounds.getOrPut(asset) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            context.assets.openFd(key).use { p.load(it, 1) }
        }
    }

    /** Starts a loaded sound, or remembers to start it as soon as it is loaded. */
    private fun start(id: Int) {
        val p = pool ?: return
        if (id !in ready) {
            wanted = id
            return
        }
        wanted = 0
        if (stream != 0) p.stop(stream)
        stream = p.play(id, 1f, 1f, 1, 0, 1f)
    }

    private fun vibrate(beats: List<Beat>) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = composed(beats) ?: waveform(beats) ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                vibrator.vibrate(
                    effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH)
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(
                    effect,
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                        .build()
                )
            }
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(onOff(beats), -1)
        }
    }

    /** The phone maker's own tuned touches, on phones that have all the ones needed. */
    private fun composed(beats: List<Beat>): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        val ids = beats.map {
            when (it.touch) {
                "tick" -> VibrationEffect.Composition.PRIMITIVE_TICK
                "thud" -> VibrationEffect.Composition.PRIMITIVE_THUD
                "rise" -> VibrationEffect.Composition.PRIMITIVE_QUICK_RISE
                "fall" -> VibrationEffect.Composition.PRIMITIVE_QUICK_FALL
                else -> VibrationEffect.Composition.PRIMITIVE_CLICK
            }
        }.toIntArray()
        if (ids.isEmpty() || !vibrator.areAllPrimitivesSupported(*ids)) return null
        val lengths = vibrator.getPrimitiveDurations(*ids)
        val effect = VibrationEffect.startComposition()
        var end = 0
        for ((i, b) in beats.withIndex()) {
            // The pause is counted from the end of the touch before it.
            val pause = (b.at - end).coerceAtLeast(0)
            effect.addPrimitive(ids[i], b.strength, pause)
            end += pause + lengths[i]
        }
        return effect.compose()
    }

    /** The same rhythm on phones that can only set a strength, or only switch on and off. */
    private fun waveform(beats: List<Beat>): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        if (!vibrator.hasAmplitudeControl()) {
            return VibrationEffect.createWaveform(onOff(beats), -1)
        }
        val times = mutableListOf<Long>()
        val levels = mutableListOf<Int>()
        var end = 0
        for (b in beats) {
            val shape = when (b.touch) {
                "tick" -> listOf(12 to 0.5f)
                "thud" -> listOf(25 to 0.8f, 25 to 0.5f)
                "rise" -> (1..5).map { 28 to 0.12f * it }
                "fall" -> (4 downTo 1).map { 28 to 0.12f * it }
                else -> listOf(20 to 1f)
            }
            val pause = (b.at - end).coerceAtLeast(0)
            times.add(pause.toLong())
            levels.add(0)
            end += pause
            for ((ms, level) in shape) {
                times.add(ms.toLong())
                levels.add((255 * level * b.strength).toInt().coerceIn(1, 255))
                end += ms
            }
        }
        return VibrationEffect.createWaveform(times.toLongArray(), levels.toIntArray(), -1)
    }

    /** Pauses and pulses in turn. Rises and falls are left out: they would only buzz. */
    private fun onOff(beats: List<Beat>): LongArray {
        val times = mutableListOf<Long>()
        var end = 0
        for (b in beats) {
            val ms = when (b.touch) {
                "tick" -> 12
                "thud" -> 35
                "click" -> 20
                else -> continue
            }
            val pause = (b.at - end).coerceAtLeast(0)
            times.add(pause.toLong())
            times.add(ms.toLong())
            end += pause + ms
        }
        return times.toLongArray()
    }

    fun release() {
        handler.removeCallbacksAndMessages(null)
        pool?.release()
        pool = null
        sounds.clear()
        ready.clear()
    }
}
