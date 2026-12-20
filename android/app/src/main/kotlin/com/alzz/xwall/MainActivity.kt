package com.alzz.xwall

import android.app.WallpaperManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channel = "com.alzz.xwall/wallpaper"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channel
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "setImagePath" -> {
                    val path = call.argument<String>("path")
                    val maskPath = call.argument<String>("maskPath")

                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "Path gambar tidak valid", null)
                    } else if (maskPath.isNullOrBlank()) {
                        result.error("INVALID_MASK", "Path mask tidak valid", null)
                    } else {
                        getSharedPreferences("xwall", MODE_PRIVATE)
                            .edit()
                            .putString("image_path", path)
                            .putString("mask_path", maskPath)
                            .apply()

                        result.success(true)
                    }
                }

                "applyWallpaper" -> {
                    try {
                        val intent = Intent(
                            WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER
                        ).apply {
                            putExtra(
                                WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                                ComponentName(
                                    this@MainActivity,
                                    MotionWallpaperService::class.java
                                )
                            )
                        }

                        startActivity(intent)
                        result.success(true)

                    } catch (e: Exception) {
                        result.error("WALLPAPER_ERROR", e.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
