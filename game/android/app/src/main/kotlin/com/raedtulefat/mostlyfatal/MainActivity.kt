package com.raedtulefat.mostlyfatal

import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val cards = CardAudio()
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mostly_fatal/card_audio")
        channel?.setMethodCallHandler { call, result -> cards.handle(call, result, assets) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        cards.dispose()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

private class CardAudio {
    private val handler = Handler(Looper.getMainLooper())
    private val samples = mutableMapOf<String, Int>()
    private val streams = mutableMapOf<Int, Int>()
    private var pool: SoundPool? = null
    private var loading: MethodChannel.Result? = null

    fun handle(call: MethodCall, result: MethodChannel.Result, assets: android.content.res.AssetManager) {
        when (call.method) {
            "load" -> {
                dispose()
                val paths = call.arguments<List<String>>().orEmpty()
                if (paths.isEmpty()) return result.success(null)
                val bank = SoundPool.Builder()
                    .setMaxStreams(4)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_GAME)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    ).build()
                pool = bank
                var remaining = paths.size
                loading = result
                bank.setOnLoadCompleteListener { _, id, status ->
                    if (bank !== pool) return@setOnLoadCompleteListener
                    if (status != 0) samples.values.remove(id)
                    if (--remaining == 0) {
                        loading?.success(null)
                        loading = null
                    }
                }
                try {
                    val loader = FlutterInjector.instance().flutterLoader()
                    for (path in paths) {
                        assets.openFd(loader.getLookupKeyForAsset(path)).use { file ->
                            val id = bank.load(file, 1)
                            check(id != 0) { "Failed to load $path" }
                            samples[path] = id
                        }
                    }
                } catch (error: Exception) {
                    loading = null
                    dispose()
                    result.error("card_audio", error.message, null)
                }
                return
            }
            "play" -> {
                val start = SystemClock.uptimeMillis()
                for ((path, ms) in call.arguments<Map<String, Int>>().orEmpty()) {
                    val sample = samples[path] ?: continue
                    handler.postAtTime({
                        val stream = pool?.play(sample, 1f, 1f, 1, 0, 1f) ?: 0
                        if (stream != 0) {
                            // Keep one voice per take and let different takes overlap.
                            streams.put(sample, stream)?.let { pool?.stop(it) }
                        }
                    }, start + ms)
                }
            }
            "stop" -> stop()
            "dispose" -> dispose()
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun stop() {
        handler.removeCallbacksAndMessages(null)
        for (id in streams.values) pool?.stop(id)
        streams.clear()
    }

    fun dispose() {
        stop()
        loading?.success(null)
        loading = null
        pool?.release()
        pool = null
        samples.clear()
    }
}
