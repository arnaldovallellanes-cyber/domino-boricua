package com.dominopr.domino_pr

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max

class MainActivity : FlutterActivity() {
    private val sfxChannelName = "com.dominopr/sfx"
    private val customChannelName = "com.dominopr/customization"
    private val prefsName = "capicu_pr_prefs"
    private val prefsKey = "theme_json"
    private val requestPickPhoto = 7401

    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedIds = mutableSetOf<Int>()
    private val pendingPlay = mutableMapOf<Int, Pair<Float, Float>>()

    private var pendingPhotoResult: MethodChannel.Result? = null
    private var pendingPhotoTarget: String = "table_bg"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        setupSfxChannel(flutterEngine)
        setupCustomizationChannel(flutterEngine)
    }

    private fun setupSfxChannel(flutterEngine: FlutterEngine) {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        soundPool = SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(attrs)
            .build()
            .apply {
                setOnLoadCompleteListener { pool, sampleId, status ->
                    if (status == 0) {
                        loadedIds.add(sampleId)
                        pendingPlay.remove(sampleId)?.let { (vol, rate) ->
                            pool.play(sampleId, vol, vol, 1, 0, rate)
                        }
                    }
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, sfxChannelName)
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
                        val rate = (call.argument<Double>("rate") ?: 1.0).toFloat().coerceIn(0.5f, 2.0f)
                        if (asset != null) {
                            playAsset(asset, volume, rate)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun setupCustomizationChannel(flutterEngine: FlutterEngine) {
        val prefs = getSharedPreferences(prefsName, Context.MODE_PRIVATE)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, customChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loadPrefs" -> {
                        result.success(prefs.getString(prefsKey, null))
                    }
                    "savePrefs" -> {
                        val json = call.argument<String>("json")
                        prefs.edit().putString(prefsKey, json).apply()
                        result.success(null)
                    }
                    "pickPhoto" -> {
                        if (pendingPhotoResult != null) {
                            result.error("BUSY", "Selector de fotos ya abierto", null)
                            return@setMethodCallHandler
                        }
                        pendingPhotoTarget = call.argument<String>("target") ?: "table_bg"
                        pendingPhotoResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, requestPickPhoto)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Handled for universal Android compatibility without extra plugins")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != requestPickPhoto) return

        val pending = pendingPhotoResult ?: return
        pendingPhotoResult = null

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            pending.success(null)
            return
        }

        val uri = data.data!!
        val savedPath = copyAndScaleImage(uri, pendingPhotoTarget)
        if (savedPath != null) {
            pending.success(savedPath)
        } else {
            pending.error("DECODE_ERROR", "No se pudo procesar la imagen seleccionada", null)
        }
    }

    private fun copyAndScaleImage(uri: Uri, target: String): String? {
        return try {
            val themesDir = File(filesDir, "themes").apply { mkdirs() }
            // Remove older versions for this target to save space and bust image caches.
            themesDir.listFiles()?.forEach { f ->
                if (f.name.startsWith("${target}_")) {
                    f.delete()
                }
            }

            // Read dimensions first so large camera photos don't OOM.
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, bounds)
            }
            val maxDim = 1440
            var sampleSize = 1
            val largest = max(bounds.outWidth, bounds.outHeight)
            while (largest / sampleSize > maxDim * 2) {
                sampleSize *= 2
            }

            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            val decoded = contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, decodeOpts)
            } ?: return null

            val finalBitmap = if (max(decoded.width, decoded.height) > maxDim) {
                val scale = maxDim.toFloat() / max(decoded.width, decoded.height).toFloat()
                val scaled = Bitmap.createScaledBitmap(
                    decoded,
                    (decoded.width * scale).toInt().coerceAtLeast(1),
                    (decoded.height * scale).toInt().coerceAtLeast(1),
                    true
                )
                if (scaled != decoded) decoded.recycle()
                scaled
            } else {
                decoded
            }

            val outFile = File(themesDir, "${target}_${System.currentTimeMillis()}.jpg")
            FileOutputStream(outFile).use { fos ->
                finalBitmap.compress(Bitmap.CompressFormat.JPEG, 88, fos)
            }
            finalBitmap.recycle()
            outFile.absolutePath
        } catch (_: Exception) {
            null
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

    private fun playAsset(assetPath: String, volume: Float, rate: Float) {
        val pool = soundPool ?: return
        val id = ensureLoaded(assetPath) ?: return
        if (loadedIds.contains(id)) {
            pool.play(id, volume, volume, 1, 0, rate)
        } else {
            pendingPlay[id] = Pair(volume, rate)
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
