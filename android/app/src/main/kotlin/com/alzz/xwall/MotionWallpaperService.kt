package com.alzz.xwall

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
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

        private val sensors by lazy {
            getSystemService(SENSOR_SERVICE) as SensorManager
        }

        private val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)

        private var backgroundBitmap: Bitmap? = null
        private var motionBitmap: Bitmap? = null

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

                sensor?.let {
                    sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME)
                }

                loadImages()
            } else {
                sensors.unregisterListener(this)
            }

            draw()
        }

        private fun loadImages() {
            backgroundBitmap?.recycle()
            motionBitmap?.recycle()
            backgroundBitmap = null
            motionBitmap = null

            val prefs = getSharedPreferences("xwall", MODE_PRIVATE)
            val imagePath = prefs.getString("image_path", null)
            val maskPath = prefs.getString("mask_path", null)

            try {
                if (imagePath.isNullOrBlank() || maskPath.isNullOrBlank()) return

                val original = BitmapFactory.decodeFile(imagePath) ?: return
                val maskOriginal = BitmapFactory.decodeFile(maskPath)

                if (maskOriginal == null) {
                    backgroundBitmap = original
                    return
                }

                val scale = minOf(
                    1f,
                    1280f / max(original.width, original.height)
                )

                val image = if (scale < 1f) {
                    Bitmap.createScaledBitmap(
                        original,
                        (original.width * scale).toInt().coerceAtLeast(1),
                        (original.height * scale).toInt().coerceAtLeast(1),
                        true
                    )
                } else original

                val mask = Bitmap.createScaledBitmap(
                    maskOriginal,
                    image.width,
                    image.height,
                    true
                )

                if (image !== original) original.recycle()
                maskOriginal.recycle()

                val w = image.width
                val h = image.height
                val count = w * h

                val pixels = IntArray(count)
                val maskPixels = IntArray(count)

                image.getPixels(pixels, 0, w, 0, 0, w, h)
                mask.getPixels(maskPixels, 0, w, 0, 0, w, h)

                val selected = BooleanArray(count)
                val visited = BooleanArray(count)
                val queue = IntArray(count)
                var head = 0
                var tail = 0

                for (i in 0 until count) {
                    selected[i] = (maskPixels[i] ushr 24) > 16

                    if (!selected[i]) {
                        visited[i] = true
                        queue[tail++] = i
                    }
                }

                // Isi area bekas seleksi dengan warna piksel terdekat.
                while (head < tail) {
                    val current = queue[head++]
                    val x = current % w
                    val y = current / w

                    val neighbors = intArrayOf(
                        if (x > 0) current - 1 else -1,
                        if (x < w - 1) current + 1 else -1,
                        if (y > 0) current - w else -1,
                        if (y < h - 1) current + w else -1
                    )

                    for (next in neighbors) {
                        if (next >= 0 && !visited[next]) {
                            visited[next] = true
                            pixels[next] = pixels[current]
                            queue[tail++] = next
                        }
                    }
                }

                val background = Bitmap.createBitmap(
                    w, h, Bitmap.Config.ARGB_8888
                )
                background.setPixels(pixels, 0, w, 0, 0, w, h)

                // Buat gambar objek dengan transparansi mengikuti mask.
                val moving = Bitmap.createBitmap(
                    w, h, Bitmap.Config.ARGB_8888
                )

                val movingCanvas = Canvas(moving)
                movingCanvas.drawBitmap(image, 0f, 0f, null)

                val maskPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN)
                }

                movingCanvas.drawBitmap(mask, 0f, 0f, maskPaint)
                maskPaint.xfermode = null

                backgroundBitmap = background
                motionBitmap = moving

                image.recycle()
                mask.recycle()

            } catch (_: Exception) {
                backgroundBitmap = null
                motionBitmap = null
            }
        }

        override fun onSurfaceChanged(
            holder: SurfaceHolder,
            format: Int,
            w: Int,
            h: Int
        ) {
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
            backgroundBitmap?.recycle()
            motionBitmap?.recycle()
            backgroundBitmap = null
            motionBitmap = null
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

                    val background = backgroundBitmap

                    if (background != null && !background.isRecycled) {
                        val scale = max(
                            width.toFloat() / background.width,
                            height.toFloat() / background.height
                        ) * 1.14f

                        val w = background.width * scale
                        val h = background.height * scale

                        val left = (width - w) / 2f
                        val top = (height - h) / 2f

                        val destination = RectF(left, top, left + w, top + h)

                        canvas.drawBitmap(background, null, destination, paint)

                        val moving = motionBitmap

                        if (moving != null && !moving.isRecycled) {
                            val moveX = dx * width * 0.07f
                            val moveY = dy * height * 0.07f

                            val movingDestination = RectF(
                                left + moveX,
                                top + moveY,
                                left + w + moveX,
                                top + h + moveY
                            )

                            canvas.drawBitmap(
                                moving,
                                null,
                                movingDestination,
                                paint
                            )
                        }
                    } else {
                        paint.color = android.graphics.Color.WHITE
                        paint.textAlign = Paint.Align.CENTER
                        paint.textSize = 52f
                        canvas.drawText(
                            "XWALL",
                            width / 2f,
                            height / 2f,
                            paint
                        )
                    }
                }
            } catch (_: Exception) {
            } finally {
                if (canvas != null) {
                    try {
                        holder.unlockCanvasAndPost(canvas)
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }
}
