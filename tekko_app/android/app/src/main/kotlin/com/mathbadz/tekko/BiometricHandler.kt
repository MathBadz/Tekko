// The fingerprint or face sensor, through the system's own unlock prompt. The
// app never sees the finger or face, only whether Android accepted it.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel

class BiometricHandler(private val activity: Activity) {
    private var pending: MethodChannel.Result? = null
    private var cancellation: CancellationSignal? = null
    private var rejections = 0

    fun status(): Map<String, Any?> {
        val packages = activity.packageManager
        return mapOf(
            "state" to state(),
            "hasFingerprint" to packages.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT),
            "hasFace" to
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    packages.hasSystemFeature(PackageManager.FEATURE_FACE)
                } else {
                    null
                },
        )
    }

    fun authenticate(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            throw UnsupportedHardwareException(
                "This Android version cannot run this test. Try the sensor from the lock screen.",
            )
        }
        if (pending != null) {
            result.error("failed", "The sensor is already waiting.", null)
            return
        }
        pending = result
        rejections = 0
        val signal = CancellationSignal().also { cancellation = it }
        val executor = activity.mainExecutor
        val builder = BiometricPrompt.Builder(activity)
            .setTitle("Test the sensor")
            .setDescription("Use a finger or face that is set up on this phone.")
            .setNegativeButton("Stop", executor) { _, _ -> finish(isAccepted = false) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // The widest set, so face unlock is included where Android allows it.
            builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        }
        builder.build().authenticate(
            signal,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(
                    outcome: BiometricPrompt.AuthenticationResult,
                ) = finish(isAccepted = true)

                // Not recognised. The prompt stays open for another try.
                override fun onAuthenticationFailed() {
                    rejections++
                }

                override fun onAuthenticationError(code: Int, message: CharSequence) {
                    val wasStopped = code == BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED ||
                        code == BiometricPrompt.BIOMETRIC_ERROR_CANCELED
                    finish(isAccepted = false, message = if (wasStopped) null else "$message")
                }
            },
        )
    }

    fun cancel(): Nothing? {
        cancellation?.cancel()
        return null
    }

    fun openSettings(): Nothing? {
        activity.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
        return null
    }

    private fun finish(isAccepted: Boolean, message: String? = null) {
        pending?.success(
            mapOf("accepted" to isAccepted, "rejected" to rejections, "message" to message),
        )
        pending = null
        cancellation = null
    }

    /** Null on Android 9, which cannot say before the prompt is shown. */
    private fun state(): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val manager = activity.getSystemService(Context.BIOMETRIC_SERVICE) as BiometricManager
        val answer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        } else {
            @Suppress("DEPRECATION")
            manager.canAuthenticate()
        }
        return when (answer) {
            BiometricManager.BIOMETRIC_SUCCESS -> "ready"
            BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED -> "noneEnrolled"
            BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE -> "noHardware"
            else -> "unavailable"
        }
    }
}
