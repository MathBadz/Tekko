// What each SIM slot holds and how well the mobile network comes in. No phone
// number, IMEI, or card number is read.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.TelephonyManager

class SimHandler(private val activity: Activity) {
    private val telephony =
        activity.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager

    fun status(): Map<String, Any?> {
        if (!activity.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY)) {
            throw UnsupportedHardwareException("This device has no mobile radio.")
        }
        val signal = signal()
        return mapOf(
            "slots" to (0 until slotCount()).map(::slotState),
            "carrier" to telephony.simOperatorName.ifBlank { null },
            "network" to telephony.networkOperatorName.ifBlank { null },
            "signalLevel" to signal?.first,
            "dbm" to signal?.second,
            "roaming" to telephony.isNetworkRoaming,
        )
    }

    private fun slotCount(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            telephony.activeModemCount
        } else {
            @Suppress("DEPRECATION")
            telephony.phoneCount
        }

    private fun slotState(slot: Int): String {
        val state = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            telephony.getSimState(slot)
        } else {
            telephony.simState
        }
        return when (state) {
            TelephonyManager.SIM_STATE_READY -> "ready"
            TelephonyManager.SIM_STATE_ABSENT -> "empty"
            TelephonyManager.SIM_STATE_PIN_REQUIRED,
            TelephonyManager.SIM_STATE_PUK_REQUIRED,
            -> "locked"
            TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "networkLocked"
            TelephonyManager.SIM_STATE_PERM_DISABLED -> "disabled"
            TelephonyManager.SIM_STATE_CARD_IO_ERROR -> "error"
            TelephonyManager.SIM_STATE_CARD_RESTRICTED -> "restricted"
            TelephonyManager.SIM_STATE_NOT_READY -> "notReady"
            else -> "unknown"
        }
    }

    /** Bars out of four, and dBm where Android gives it. Null before Android 9. */
    private fun signal(): Pair<Int, Int?>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
        val strength = try {
            telephony.signalStrength ?: return null
        } catch (error: SecurityException) {
            return null
        }
        val dbm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            strength.cellSignalStrengths.firstOrNull()?.dbm?.takeIf { it != Int.MAX_VALUE }
        } else {
            null
        }
        return strength.level to dbm
    }
}
