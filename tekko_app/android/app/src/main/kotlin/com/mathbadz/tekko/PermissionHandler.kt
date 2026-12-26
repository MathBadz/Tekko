// Asks for one permission at a time, when its test starts.
package com.mathbadz.tekko

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.MethodChannel

class PermissionHandler(private val activity: Activity) {
    private var pending: MethodChannel.Result? = null
    private var requested: Array<String> = emptyArray()

    /** Android cannot tell "never asked" from "blocked", so remember what was asked. */
    private val history = activity.getSharedPreferences("permissions", Context.MODE_PRIVATE)

    fun request(name: String, result: MethodChannel.Result) {
        val needed = when (name) {
            "microphone" -> arrayOf(Manifest.permission.RECORD_AUDIO)
            "camera" -> arrayOf(Manifest.permission.CAMERA)
            // Android 12+ requires both to be requested together.
            "location" -> arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            )
            "bluetooth" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
            } else {
                arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
            }
            else -> throw IllegalArgumentException("Unknown permission: $name")
        }
        when {
            isGranted(needed) -> result.success("granted")
            pending != null -> result.success("denied")
            else -> {
                pending = result
                requested = needed
                activity.requestPermissions(needed, REQUEST_CODE)
            }
        }
    }

    fun onResult(requestCode: Int) {
        if (requestCode != REQUEST_CODE) return
        val result = pending ?: return
        pending = null
        val key = requested.first()
        val askedBefore = history.getBoolean(key, false)
        history.edit().putBoolean(key, true).apply()
        val state = when {
            isGranted(requested) -> "granted"
            askedBefore && !activity.shouldShowRequestPermissionRationale(key) -> "blocked"
            else -> "denied"
        }
        result.success(state)
    }

    private fun isGranted(permissions: Array<String>): Boolean {
        // For location, only the precise permission (listed first) unlocks Wi-Fi details.
        val required = if (permissions.first() == Manifest.permission.ACCESS_FINE_LOCATION) {
            permissions.take(1)
        } else {
            permissions.toList()
        }
        return required.all {
            activity.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
        }
    }

    private companion object {
        const val REQUEST_CODE = 4107
    }
}
