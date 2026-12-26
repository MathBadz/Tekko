// The figures that change from second to second, for the live stats page.
package com.mathbadz.tekko

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.net.TrafficStats
import android.os.SystemClock

class LiveHandler(
    activity: Activity,
    private val device: DeviceHandler,
    private val details: DetailsHandler,
) {
    private val activities =
        activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager

    fun live(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        activities.getMemoryInfo(memory)
        return mapOf(
            // Lets rates be worked out from the real gap between two readings.
            "uptimeMillis" to SystemClock.elapsedRealtime(),
            "cpuCores" to details.cpuCores(),
            "totalRamBytes" to memory.totalMem,
            "availableRamBytes" to memory.availMem,
            // Whole phone, since it started. Negative means not counted.
            "receivedBytes" to TrafficStats.getTotalRxBytes().takeIf { it >= 0 },
            "sentBytes" to TrafficStats.getTotalTxBytes().takeIf { it >= 0 },
            "thermalLevel" to device.thermalLevel(),
        )
    }
}
