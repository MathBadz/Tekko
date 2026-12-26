// One open camera: the live picture in a Flutter texture, and still photos.
// Nothing is saved; a photo goes to the screen and is then dropped.
package com.mathbadz.tekko

import android.annotation.SuppressLint
import android.graphics.ImageFormat
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureFailure
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.CaptureResult
import android.hardware.camera2.TotalCaptureResult
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import android.util.Size
import android.view.Surface
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import kotlin.math.abs

class CameraPreview(
    private val manager: CameraManager,
    textures: TextureRegistry,
    private val mainThread: Handler,
    private val id: String,
) {
    private val info = manager.getCameraCharacteristics(id)
    private val streams = info.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        ?: throw UnsupportedHardwareException("This camera cannot be previewed.")
    private val sensorOrientation = info.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
    private val photoSize = largest(streams.getOutputSizes(ImageFormat.JPEG), MAX_PHOTO_PIXELS)
    private val previewSize = previewSizeFor(photoSize)

    private val texture = textures.createSurfaceTexture()
    private val thread = HandlerThread("camera").apply { start() }
    private val background = Handler(thread.looper)

    // Touched only on the camera thread.
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var reader: ImageReader? = null
    private var previewSurface: Surface? = null
    private var focusState: Int? = null
    private var hasFailed = false

    // Touched only on the main thread.
    private var pendingOpen: MethodChannel.Result? = null
    private var pendingPhoto: MethodChannel.Result? = null

    @Volatile private var isClosed = false

    /** Dart asks for the permission first; without it this throws. */
    @SuppressLint("MissingPermission")
    fun open(result: MethodChannel.Result) {
        texture.surfaceTexture().setDefaultBufferSize(previewSize.width, previewSize.height)
        reader = ImageReader.newInstance(photoSize.width, photoSize.height, ImageFormat.JPEG, 2)
            .also { it.setOnImageAvailableListener(::onPhoto, background) }
        pendingOpen = result
        manager.openCamera(id, deviceCallback, background)
    }

    fun capture(result: MethodChannel.Result) {
        if (pendingPhoto != null) {
            result.error("failed", "A photo is already being taken.", null)
            return
        }
        pendingPhoto = result
        background.post { attempt(::takePhoto) }
    }

    fun close() {
        if (isClosed) return
        isClosed = true
        replyToOpen { it.error("failed", "The camera was closed.", null) }
        replyToPhoto { it.error("failed", "The camera was closed.", null) }
        background.post(::release)
    }

    private val deviceCallback = object : CameraDevice.StateCallback() {
        override fun onOpened(camera: CameraDevice) {
            // Closed while still opening, so it has to be closed here.
            if (isClosed) {
                camera.close()
                thread.quitSafely()
                return
            }
            device = camera
            attempt { startPreview(camera) }
        }

        override fun onDisconnected(camera: CameraDevice) = lose(camera)

        override fun onError(camera: CameraDevice, error: Int) {
            Log.w(TAG, "Camera $id reported error $error")
            lose(camera)
        }

        private fun lose(camera: CameraDevice) {
            camera.close()
            device = null
            hasFailed = true
            fail()
            if (isClosed) thread.quitSafely()
        }
    }

    private fun startPreview(camera: CameraDevice) {
        val surface = Surface(texture.surfaceTexture()).also { previewSurface = it }
        val outputs = listOf(surface, reader!!.surface)
        // The newer call needs Android 9; this one works on every version here.
        @Suppress("DEPRECATION")
        camera.createCaptureSession(
            outputs,
            object : CameraCaptureSession.StateCallback() {
                override fun onConfigured(configured: CameraCaptureSession) {
                    if (isClosed) return
                    session = configured
                    attempt {
                        repeatPreview(camera, configured, surface)
                        replyToOpen { it.success(description()) }
                    }
                }

                override fun onConfigureFailed(failed: CameraCaptureSession) = fail()
            },
            background,
        )
    }

    private fun repeatPreview(
        camera: CameraDevice,
        configured: CameraCaptureSession,
        surface: Surface,
    ) {
        val request = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
            addTarget(surface)
            continuousFocus()
        }.build()
        configured.setRepeatingRequest(
            request,
            object : CameraCaptureSession.CaptureCallback() {
                override fun onCaptureCompleted(
                    session: CameraCaptureSession,
                    request: CaptureRequest,
                    result: TotalCaptureResult,
                ) {
                    focusState = result.get(CaptureResult.CONTROL_AF_STATE)
                }
            },
            background,
        )
    }

    private fun takePhoto() {
        val camera = device
        val open = session
        val target = reader?.surface
        if (camera == null || open == null || target == null) return failPhoto()
        val request = camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply {
            addTarget(target)
            continuousFocus()
            // The test holds the screen upright while the camera is open.
            set(CaptureRequest.JPEG_ORIENTATION, sensorOrientation)
        }.build()
        open.capture(
            request,
            object : CameraCaptureSession.CaptureCallback() {
                override fun onCaptureFailed(
                    session: CameraCaptureSession,
                    request: CaptureRequest,
                    failure: CaptureFailure,
                ) = failPhoto()
            },
            background,
        )
    }

    private fun onPhoto(source: ImageReader) {
        val image = source.acquireLatestImage() ?: return
        val photo = image.use {
            val buffer = it.planes[0].buffer
            val bytes = ByteArray(buffer.remaining()).also(buffer::get)
            mapOf(
                "bytes" to bytes,
                "width" to it.width,
                "height" to it.height,
                "focus" to focusName(),
            )
        }
        replyToPhoto { it.success(photo) }
    }

    private fun CaptureRequest.Builder.continuousFocus() {
        if (hasAutofocus()) {
            set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
        }
    }

    private fun hasAutofocus(): Boolean =
        info.get(CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES)
            ?.contains(CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE) == true

    private fun focusName(): String? {
        if (!hasAutofocus()) return "fixed"
        return when (focusState) {
            CameraMetadata.CONTROL_AF_STATE_PASSIVE_FOCUSED,
            CameraMetadata.CONTROL_AF_STATE_FOCUSED_LOCKED,
            -> "focused"
            CameraMetadata.CONTROL_AF_STATE_PASSIVE_UNFOCUSED,
            CameraMetadata.CONTROL_AF_STATE_NOT_FOCUSED_LOCKED,
            -> "unfocused"
            else -> null
        }
    }

    private fun description(): Map<String, Any> {
        // Sensors are usually mounted sideways, which swaps the shape on screen.
        val isSideways = sensorOrientation % 180 != 0
        val width = if (isSideways) previewSize.height else previewSize.width
        val height = if (isSideways) previewSize.width else previewSize.height
        return mapOf("textureId" to texture.id(), "aspectRatio" to width.toDouble() / height)
    }

    /** Camera calls throw if the camera goes away part way through. */
    private fun attempt(action: () -> Unit) {
        try {
            action()
        } catch (error: CameraAccessException) {
            Log.w(TAG, "Camera $id stopped", error)
            fail()
        } catch (error: IllegalStateException) {
            Log.w(TAG, "Camera $id was already closed", error)
            fail()
        }
    }

    private fun fail() {
        replyToOpen {
            it.error(
                "failed",
                "The camera did not open. Close other apps that use it and try again.",
                null,
            )
        }
        failPhoto()
    }

    private fun failPhoto() = replyToPhoto {
        it.error("failed", "The camera could not take a photo.", null)
    }

    private fun replyToOpen(reply: (MethodChannel.Result) -> Unit) {
        mainThread.post {
            pendingOpen?.let(reply)
            pendingOpen = null
        }
    }

    private fun replyToPhoto(reply: (MethodChannel.Result) -> Unit) {
        mainThread.post {
            pendingPhoto?.let(reply)
            pendingPhoto = null
        }
    }

    private fun release() {
        session?.close()
        val wasOpen = device != null
        device?.close()
        device = null
        reader?.close()
        previewSurface?.release()
        mainThread.post { texture.release() }
        // A camera still opening is closed, and the thread ended, when it arrives.
        if (wasOpen || hasFailed) thread.quitSafely()
    }

    private fun previewSizeFor(photo: Size): Size {
        val sizes = streams.getOutputSizes(SurfaceTexture::class.java)
        val shape = photo.width.toDouble() / photo.height
        val sameShape = sizes.filter { abs(it.width.toDouble() / it.height - shape) < SHAPE_TOLERANCE }
        return largest(if (sameShape.isEmpty()) sizes else sameShape.toTypedArray(), MAX_PREVIEW_PIXELS)
    }

    private fun largest(sizes: Array<Size>, limit: Int): Size =
        sizes.filter { it.width.toLong() * it.height <= limit }
            .maxByOrNull { it.width.toLong() * it.height }
            ?: sizes.minByOrNull { it.width.toLong() * it.height }
            ?: throw UnsupportedHardwareException("This camera offers no usable picture size.")

    private companion object {
        const val TAG = "Tekko"

        /** Enough to judge a lens by, small enough to hand to the app quickly. */
        const val MAX_PHOTO_PIXELS = 16_000_000
        const val MAX_PREVIEW_PIXELS = 1920 * 1440
        const val SHAPE_TOLERANCE = 0.02
    }
}
