// Device facts, battery and thermal state, vibration, and sharing.
package com.mathbadz.tekko

import android.app.Activity
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.os.StatFs
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.Display
import android.view.WindowManager

class DeviceHandler(private val activity: Activity) {
    private val power = activity.getSystemService(Context.POWER_SERVICE) as PowerManager

    fun info(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        (activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager)
            .getMemoryInfo(memory)
        val storage = StatFs(activity.filesDir.path)
        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "osName" to "Android",
            "osVersion" to Build.VERSION.RELEASE,
            "chip" to chipName(),
            "cores" to Runtime.getRuntime().availableProcessors(),
            "ramBytes" to memory.totalMem,
            "storageTotalBytes" to storage.totalBytes,
            "maxRefreshRate" to maxRefreshRate(),
            "filesDirectory" to activity.filesDir.path,
            "cacheDirectory" to activity.cacheDir.path,
            "isEmulator" to (Build.HARDWARE == "ranchu" || Build.HARDWARE == "goldfish"),
            "appVersion" to appVersion(),
        )
    }

    @Suppress("DEPRECATION")
    private fun appVersion(): String? =
        activity.packageManager.getPackageInfo(activity.packageName, 0).versionName

    private fun chipName(): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return Build.HARDWARE
        val name = "${Build.SOC_MANUFACTURER} ${Build.SOC_MODEL}"
        return if (name.contains(Build.UNKNOWN, ignoreCase = true)) Build.HARDWARE else name
    }

    private fun maxRefreshRate(): Double? =
        currentDisplay()?.supportedModes?.maxOfOrNull { it.refreshRate }?.toDouble()

    private fun currentDisplay(): Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        }

    /** Many phones hold apps at 60 Hz unless they ask for the faster mode. */
    fun preferFastestDisplay(enabled: Boolean): Nothing? {
        val display = currentDisplay() ?: return null
        val active = display.mode
        val fastest = display.supportedModes
            .filter { it.physicalWidth == active.physicalWidth && it.physicalHeight == active.physicalHeight }
            .maxByOrNull { it.refreshRate }
        activity.window.attributes = activity.window.attributes.apply {
            preferredDisplayModeId = if (enabled && fastest != null) fastest.modeId else 0
        }
        return null
    }

    fun conditions(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        (activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager)
            .getMemoryInfo(memory)
        val battery = activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        val tenths = battery?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE)
            ?: Int.MIN_VALUE
        return mapOf(
            "batteryPercent" to if (level >= 0 && scale > 0) level * 100 / scale else null,
            "isCharging" to ((battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0),
            "isLowPowerMode" to power.isPowerSaveMode,
            "storageFreeBytes" to StatFs(activity.filesDir.path).availableBytes,
            "availableRamBytes" to memory.availMem,
            "batteryCelsius" to if (tenths == Int.MIN_VALUE) null else tenths / 10.0,
            "thermalLevel" to thermalLevel(),
            "thermalHeadroom" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                power.getThermalHeadroom(0).toDouble()
            } else {
                null
            },
        )
    }

    fun thermalLevel(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return "unknown"
        return when (power.currentThermalStatus) {
            PowerManager.THERMAL_STATUS_NONE -> "normal"
            PowerManager.THERMAL_STATUS_LIGHT, PowerManager.THERMAL_STATUS_MODERATE -> "warm"
            PowerManager.THERMAL_STATUS_SEVERE -> "hot"
            else -> "critical"
        }
    }

    fun keepAwake(enabled: Boolean): Nothing? {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (enabled) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
        return null
    }

    fun vibrate(milliseconds: Long): Nothing? {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (activity.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager)
                .defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            activity.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) {
            throw UnsupportedHardwareException("This device has no vibration motor.")
        }
        buzzAsAlarm(vibrator, milliseconds)
        return null
    }

    // Filed as an alarm, so turning touch feedback off does not silence the
    // motor under test and make a working one look broken.
    @Suppress("DEPRECATION")
    private fun buzzAsAlarm(vibrator: Vibrator, milliseconds: Long) {
        val alarm = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            vibrator.vibrate(milliseconds, alarm)
            return
        }
        val buzz = VibrationEffect.createOneShot(milliseconds, VibrationEffect.DEFAULT_AMPLITUDE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            vibrator.vibrate(
                buzz,
                VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM),
            )
        } else {
            vibrator.vibrate(buzz, alarm)
        }
    }

    fun share(text: String): Nothing? {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        activity.startActivity(Intent.createChooser(send, null))
        return null
    }

    fun openLink(link: String): Nothing? {
        val address = Uri.parse(link)
        // SENDTO reaches mail apps only, not everything that can share text.
        val action = if (address.scheme == "mailto") Intent.ACTION_SENDTO else Intent.ACTION_VIEW
        try {
            activity.startActivity(Intent(action, address))
        } catch (error: ActivityNotFoundException) {
            throw UnsupportedHardwareException("No app on this phone can open that.")
        }
        return null
    }

    fun openSettings(): Nothing? {
        activity.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", activity.packageName, null),
            ),
        )
        return null
    }
}
