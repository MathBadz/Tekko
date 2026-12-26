// Battery state and health. Anything the phone withholds is sent as null.
package com.mathbadz.tekko

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build

class BatteryHandler(private val activity: Activity) {
    private val manager = activity.getSystemService(Context.BATTERY_SERVICE) as BatteryManager

    // Fixed for the life of the phone.
    private val designCapacity by lazy { readDesignCapacity() }

    fun battery(): Map<String, Any?> {
        val status = activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        fun extra(name: String): Int? =
            status?.getIntExtra(name, Int.MIN_VALUE)?.takeIf { it != Int.MIN_VALUE }

        val level = extra(BatteryManager.EXTRA_LEVEL)
        val scale = extra(BatteryManager.EXTRA_SCALE)
        return mapOf(
            "percent" to
                if (level != null && scale != null && scale > 0) level * 100 / scale else null,
            "isPlugged" to ((extra(BatteryManager.EXTRA_PLUGGED) ?: 0) != 0),
            "plug" to plugName(extra(BatteryManager.EXTRA_PLUGGED)),
            "chargeState" to chargeStateName(extra(BatteryManager.EXTRA_STATUS)),
            "health" to healthName(extra(BatteryManager.EXTRA_HEALTH)),
            "technology" to status?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY),
            "celsius" to extra(BatteryManager.EXTRA_TEMPERATURE)?.let { it / 10.0 },
            "volts" to extra(BatteryManager.EXTRA_VOLTAGE)?.let { it / 1000.0 },
            "currentRaw" to property(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW),
            "chargeMicroAmpHours" to property(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER),
            "cycleCount" to
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    extra(BatteryManager.EXTRA_CYCLE_COUNT)
                } else {
                    null
                },
            "designMah" to designCapacity,
        )
    }

    private fun plugName(plugged: Int?): String? =
        when (plugged) {
            BatteryManager.BATTERY_PLUGGED_AC -> "charger"
            BatteryManager.BATTERY_PLUGGED_USB -> "usb"
            BatteryManager.BATTERY_PLUGGED_WIRELESS -> "wireless"
            BatteryManager.BATTERY_PLUGGED_DOCK -> "dock"
            else -> null
        }

    private fun chargeStateName(status: Int?): String? =
        when (status) {
            BatteryManager.BATTERY_STATUS_CHARGING -> "charging"
            BatteryManager.BATTERY_STATUS_FULL -> "full"
            BatteryManager.BATTERY_STATUS_DISCHARGING -> "discharging"
            BatteryManager.BATTERY_STATUS_NOT_CHARGING -> "notCharging"
            else -> null
        }

    private fun healthName(health: Int?): String? =
        when (health) {
            BatteryManager.BATTERY_HEALTH_GOOD -> "good"
            BatteryManager.BATTERY_HEALTH_OVERHEAT -> "overheating"
            BatteryManager.BATTERY_HEALTH_DEAD -> "dead"
            BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "overVoltage"
            BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE -> "failing"
            BatteryManager.BATTERY_HEALTH_COLD -> "cold"
            else -> null
        }

    /** A phone without the reading answers with the smallest number, or zero. */
    private fun property(id: Int): Int? =
        manager.getIntProperty(id).takeIf { it != Int.MIN_VALUE && it != 0 }

    /**
     * The capacity the battery was designed for. Android has no public call for
     * it, so this asks the system's power profile and gives up if refused.
     */
    @SuppressLint("PrivateApi")
    private fun readDesignCapacity(): Double? =
        try {
            val profile = Class.forName("com.android.internal.os.PowerProfile")
            val instance = profile.getConstructor(Context::class.java).newInstance(activity)
            profile.getMethod("getBatteryCapacity").invoke(instance) as? Double
        } catch (error: ReflectiveOperationException) {
            null
        }
}
