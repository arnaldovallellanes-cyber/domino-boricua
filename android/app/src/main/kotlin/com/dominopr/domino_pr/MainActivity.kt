package com.dominopr.domino_pr

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.dominopr/sfx"
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedIds = mutableSetOf<Int>()
    private val pendingPlay = mutableMapOf<Int, Float>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        soundPool = SoundPool.Builder()
            .setMaxStreams(6)
            .setAudioAttributes(attrs)
            .build()
            .apply {
                setOnLoadCompleteListener { pool, sampleId, status ->
                    if (status == 0) {
                        loadedIds.add(sampleId)
                        pendingPlay.remove(sampleId)?.let { vol ->
                            pool.play(sampleId, vol, vol, 1, 0, 1.0f)
                        }
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "preload" -> {
                        val paths = call.argument<List<String>>("assets") ?: emptyList()
                        for (path in paths) {
                            ensureLoaded(path)
                        }
                        result.success(null)
                    }
                    "play" -> {
                        val asset = call.argument<String>("asset")
                        val volume = (call.argument<Double>("volume") ?: 1.0).toFloat()
                        if (asset != null) {
                            playAsset(asset, volume)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun ensureLoaded(assetPath: String): Int? {
        soundIds[assetPath]?.let { return it }
        val pool = soundPool ?: return null
        return try {
            val afd = assets.openFd("flutter_assets/$assetPath")
            val id = pool.load(afd, 1)
            afd.close()
            soundIds[assetPath] = id
            id
        } catch (_: Exception) {
            null
        }
    }

    private fun playAsset(assetPath: String, volume: Float) {
        val pool = soundPool ?: return
        val id = ensureLoaded(assetPath) ?: return
        if (loadedIds.contains(id)) {
            pool.play(id, volume, volume, 1, 0, 1.0f)
        } else {
            pendingPlay[id] = volume
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        loadedIds.clear()
        pendingPlay.clear()
        super.onDestroy()
    }
}
