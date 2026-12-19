package com.alzz.xwall

import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import kotlin.math.max

class MotionWallpaperService : WallpaperService() {
    override fun onCreateEngine(): Engine = MotionEngine()

    inner class MotionEngine : Engine(), SensorEventListener {
        private val sensors by lazy { getSystemService(SENSOR_SERVICE) as SensorManager }
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        private var bitmap: android.graphics.Bitmap? = null
        private var dx = 0f
        private var dy = 0f
        private var width = 1
        private var height = 1
        private var visible = false

        override fun onVisibilityChanged(isVisible: Boolean) {
            visible = isVisible
            if (visible) {
                val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
                    ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                sensor?.let { sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME) }
                loadImage()
            } else {
                sensors.unregisterListener(this)
            }
            draw()
        }

        private fun loadImage() {
            val path = getSharedPreferences("xwall", MODE_PRIVATE).getString("image_path", null)
            bitmap?.recycle()
            bitmap = try {
                if (path == null) null else BitmapFactory.decodeFile(path)
            } catch (_: Exception) { null }
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, w: Int, h: Int) {
            super.onSurfaceChanged(holder, format, w, h)
            width = w.coerceAtLeast(1)
            height = h.coerceAtLeast(1)
            draw()
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            visible = false
            sensors.unregisterListener(this)
            super.onSurfaceDestroyed(holder)
        }

        override fun onDestroy() {
            sensors.unregisterListener(this)
            bitmap?.recycle()
            bitmap = null
            super.onDestroy()
        }

        override fun onSensorChanged(event: SensorEvent) {
            if (event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
                val matrix = FloatArray(9)
                val orientation = FloatArray(3)
                SensorManager.getRotationMatrixFromVector(matrix, event.values)
                SensorManager.getOrientation(matrix, orientation)
                dx = (-orientation[2] / 0.55f).coerceIn(-1f, 1f)
                dy = (orientation[1] / 0.55f).coerceIn(-1f, 1f)
            } else {
                dx = (event.values[0] / 6f).coerceIn(-1f, 1f)
                dy = (event.values[1] / 6f).coerceIn(-1f, 1f)
            }
            draw()
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

        private fun draw() {
            if (!visible) return
            val holder = surfaceHolder
            var canvas: Canvas? = null
            try {
                canvas = holder.lockCanvas()
                if (canvas != null) {
                    canvas.drawColor(0xFF101827.toInt())
                    val image = bitmap
                    if (image != null && !image.isRecycled) {
                        val scale = max(width.toFloat() / image.width, height.toFloat() / image.height) * 1.14f
                        val w = image.width * scale
                        val h = image.height * scale
                        val extraX = (w - width).coerceAtLeast(0f)
                        val extraY = (h - height).coerceAtLeast(0f)
                        val left = (width - w) / 2f + dx * extraX * 0.48f
                        val top = (height - h) / 2f + dy * extraY * 0.48f
                        canvas.drawBitmap(image, null, RectF(left, top, left + w, top + h), paint)
                    } else {
                        paint.color = android.graphics.Color.WHITE
                        paint.textAlign = Paint.Align.CENTER
                        paint.textSize = 52f
                        canvas.drawText("XWALL", width / 2f, height / 2f, paint)
                    }
                }
            } catch (_: Exception) {
            } finally {
                if (canvas != null) try { holder.unlockCanvasAndPost(canvas) } catch (_: Exception) {}
            }
        }
    }
}
