// Lists the cameras, keeps one preview open at a time, and drives the flash.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Handler
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

class CameraHandler(
    activity: Activity,
    private val textures: TextureRegistry,
    private val mainThread: Handler,
) {
    private val manager = activity.getSystemService(Context.CAMERA_SERVICE) as CameraManager
    private var preview: CameraPreview? = null
    private var litCamera: String? = null

    fun list(): List<Map<String, Any?>> = manager.cameraIdList.map { id ->
        mapOf("id" to id, "facing" to facing(manager.getCameraCharacteristics(id)))
    }

    fun open(id: String, result: MethodChannel.Result) {
        close()
        val opening = CameraPreview(manager, textures, mainThread, id)
        preview = opening
        try {
            opening.open(result)
        } catch (error: Exception) {
            close()
            throw error
        }
    }

    fun capture(result: MethodChannel.Result) {
        val current = preview ?: throw UnsupportedHardwareException("The camera is not open.")
        current.capture(result)
    }

    fun close(): Nothing? {
        preview?.close()
        preview = null
        return null
    }

    fun setFlash(enabled: Boolean): Nothing? {
        if (enabled) {
            val id = flashCamera() ?: throw UnsupportedHardwareException("This phone has no flash.")
            manager.setTorchMode(id, true)
            litCamera = id
        } else {
            litCamera?.let { manager.setTorchMode(it, false) }
            litCamera = null
        }
        return null
    }

    fun dispose() {
        close()
        // Turning the light off must not stop the rest of the clean-up.
        runCatching { setFlash(false) }
    }

    /** The flash beside the back camera, or any flash if there is no other. */
    private fun flashCamera(): String? {
        val lit = manager.cameraIdList.filter {
            manager.getCameraCharacteristics(it)
                .get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        }
        return lit.firstOrNull { facing(manager.getCameraCharacteristics(it)) == "back" }
            ?: lit.firstOrNull()
    }

    private fun facing(info: CameraCharacteristics): String =
        when (info.get(CameraCharacteristics.LENS_FACING)) {
            CameraCharacteristics.LENS_FACING_FRONT -> "front"
            CameraCharacteristics.LENS_FACING_BACK -> "back"
            else -> "external"
        }
}
