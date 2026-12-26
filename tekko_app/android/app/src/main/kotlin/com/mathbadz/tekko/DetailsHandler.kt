// Deeper facts for the phone details page: processor, graphics, screen, battery,
// system, and sensors. Anything the phone withholds is sent as null.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.Sensor
import android.hardware.SensorManager
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.GLES20
import android.os.BatteryManager
import android.os.Build
import android.os.SystemClock
import android.view.Display
import java.io.File
import java.io.IOException

class DetailsHandler(private val activity: Activity) {
    // Neither changes while the phone is on, and both cost time to read.
    private val graphics by lazy { readGraphics() }
    private val processors by lazy { readProcessorInfo() }

    fun details(): Map<String, Any?> {
        val metrics = activity.resources.displayMetrics
        val display = currentDisplay()
        val battery = activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val millivolts = battery?.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) ?: 0
        return mapOf(
            "abis" to Build.SUPPORTED_ABIS.toList(),
            "cpuCores" to cpuCores(),
            "gpuName" to graphics?.renderer,
            "gpuMaker" to graphics?.vendor,
            "graphicsVersion" to graphics?.version,
            "screenWidth" to display?.mode?.physicalWidth,
            "screenHeight" to display?.mode?.physicalHeight,
            "densityDpi" to metrics.densityDpi,
            "xdpi" to metrics.xdpi.toDouble(),
            "ydpi" to metrics.ydpi.toDouble(),
            "refreshRates" to display?.supportedModes?.map { it.refreshRate.toDouble() },
            "batteryVolts" to if (millivolts > 0) millivolts / 1000.0 else null,
            "batteryTechnology" to battery?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY),
            "powerSource" to powerSource(battery),
            "swapTotalBytes" to memoryInfoBytes("SwapTotal"),
            "swapFreeBytes" to memoryInfoBytes("SwapFree"),
            "apiLevel" to Build.VERSION.SDK_INT,
            "securityPatch" to Build.VERSION.SECURITY_PATCH,
            "build" to Build.DISPLAY,
            "kernel" to System.getProperty("os.version"),
            "board" to Build.BOARD,
            "hardware" to Build.HARDWARE,
            "codename" to Build.DEVICE,
            "bootloader" to Build.BOOTLOADER,
            "uptimeSeconds" to SystemClock.elapsedRealtime() / 1000,
            "sensors" to sensors(),
        )
    }

    private fun currentDisplay(): Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        }

    private fun cpuCores(): List<Map<String, Any?>> {
        // "0-7" on an eight-core phone. Cores that are asleep are still listed.
        val last = read("/sys/devices/system/cpu/possible")?.substringAfterLast('-')?.toIntOrNull()
            ?: (Runtime.getRuntime().availableProcessors() - 1)
        return (0..last).map { core ->
            val folder = "/sys/devices/system/cpu/cpu$core/cpufreq"
            mapOf(
                "minKhz" to read("$folder/cpuinfo_min_freq")?.toIntOrNull(),
                "maxKhz" to read("$folder/cpuinfo_max_freq")?.toIntOrNull(),
                "currentKhz" to read("$folder/scaling_cur_freq")?.toIntOrNull(),
                "governor" to read("$folder/scaling_governor"),
                "implementer" to processors[core]?.get("CPU implementer"),
                "part" to processors[core]?.get("CPU part"),
            )
        }
    }

    /** The numeric fields of /proc/cpuinfo, keyed by core number. */
    private fun readProcessorInfo(): Map<Int, Map<String, Int>> {
        val cores = mutableMapOf<Int, MutableMap<String, Int>>()
        var current: MutableMap<String, Int>? = null
        for (line in read("/proc/cpuinfo").orEmpty().lineSequence()) {
            val name = line.substringBefore(':').trim()
            val value = line.substringAfter(':', "").trim()
            if (name == "processor") {
                val core = value.toIntOrNull() ?: continue
                current = cores.getOrPut(core) { mutableMapOf() }
            } else if (value.startsWith("0x")) {
                current?.let { fields -> value.drop(2).toIntOrNull(16)?.let { fields[name] = it } }
            }
        }
        return cores
    }

    private fun memoryInfoBytes(name: String): Long? =
        read("/proc/meminfo")
            ?.lineSequence()
            ?.firstOrNull { it.startsWith("$name:") }
            ?.filter(Char::isDigit)
            ?.toLongOrNull()
            ?.times(1024)

    private fun powerSource(battery: Intent?): String? =
        when (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1)) {
            0 -> "Battery"
            BatteryManager.BATTERY_PLUGGED_AC -> "Charger"
            BatteryManager.BATTERY_PLUGGED_USB -> "USB"
            BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless charger"
            else -> null
        }

    private fun sensors(): List<Map<String, Any?>> =
        (activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager)
            .getSensorList(Sensor.TYPE_ALL)
            .map { mapOf("name" to it.name, "maker" to it.vendor) }

    private fun read(path: String): String? =
        try {
            File(path).readText().trim()
        } catch (error: IOException) {
            // Many phones hide some of these files from apps.
            null
        }

    private class Graphics(val renderer: String?, val vendor: String?, val version: String?)

    /** Asks OpenGL for its name from a thread of its own, away from Flutter's. */
    private fun readGraphics(): Graphics? {
        var graphics: Graphics? = null
        val thread = Thread { graphics = queryOpenGl() }
        thread.start()
        thread.join(GRAPHICS_TIMEOUT_MILLISECONDS)
        return graphics
    }

    private fun queryOpenGl(): Graphics? {
        val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        val version = IntArray(2)
        if (!EGL14.eglInitialize(display, version, 0, version, 1)) return null
        val configs = arrayOfNulls<EGLConfig>(1)
        val count = IntArray(1)
        val wanted = intArrayOf(
            EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
            EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
            EGL14.EGL_NONE,
        )
        EGL14.eglChooseConfig(display, wanted, 0, configs, 0, 1, count, 0)
        val config = configs[0] ?: return null
        val context = EGL14.eglCreateContext(
            display, config, EGL14.EGL_NO_CONTEXT,
            intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0,
        )
        val surface = EGL14.eglCreatePbufferSurface(
            display, config,
            intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE), 0,
        )
        return try {
            if (!EGL14.eglMakeCurrent(display, surface, surface, context)) return null
            Graphics(
                GLES20.glGetString(GLES20.GL_RENDERER),
                GLES20.glGetString(GLES20.GL_VENDOR),
                GLES20.glGetString(GLES20.GL_VERSION),
            )
        } finally {
            // The display is shared with Flutter, so only this thread's parts go.
            EGL14.eglMakeCurrent(
                display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT,
            )
            EGL14.eglDestroySurface(display, surface)
            EGL14.eglDestroyContext(display, context)
            EGL14.eglReleaseThread()
        }
    }

    private companion object {
        const val GRAPHICS_TIMEOUT_MILLISECONDS = 1000L
    }
}
