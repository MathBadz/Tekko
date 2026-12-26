// Bluetooth radio state and Bluetooth LE scanning.
package com.example.tekko_app

import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.os.Build
import java.util.concurrent.ConcurrentHashMap

// PlatformBridge turns a missing permission into a message for the user.
@SuppressLint("MissingPermission")
class BluetoothHandler(activity: Activity) {
    private val adapter =
        (activity.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter
    private val found = ConcurrentHashMap<String, Map<String, Any?>>()
    private var callback: ScanCallback? = null

    fun status(): Map<String, Any?> {
        val radio = adapter ?: return mapOf("isSupported" to false, "isEnabled" to false)
        val isEnabled = radio.isEnabled
        // Android only reports these capabilities while the radio is on.
        val hasDetails = isEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
        return mapOf(
            "isSupported" to true,
            "isEnabled" to isEnabled,
            "pairedCount" to if (isEnabled) radio.bondedDevices?.size else null,
            "supports2M" to if (hasDetails) radio.isLe2MPhySupported else null,
            "supportsLongRange" to if (hasDetails) radio.isLeCodedPhySupported else null,
        )
    }

    fun startScan(): Nothing? {
        stopScan()
        found.clear()
        val scanner = adapter?.takeIf { it.isEnabled }?.bluetoothLeScanner
            ?: throw UnsupportedHardwareException("Turn on Bluetooth, then scan again.")
        val listener = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                found[result.device.address] = mapOf(
                    "id" to result.device.address,
                    "name" to result.scanRecord?.deviceName,
                    "signalDbm" to result.rssi,
                )
            }
        }
        val settings =
            ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
        scanner.startScan(null, settings, listener)
        callback = listener
        return null
    }

    fun devices(): List<Map<String, Any?>> = found.values.toList()

    fun stopScan(): Nothing? {
        val active = callback ?: return null
        callback = null
        adapter?.takeIf { it.isEnabled }?.bluetoothLeScanner?.stopScan(active)
        return null
    }

    fun dispose() {
        try {
            stopScan()
        } catch (error: SecurityException) {
            // Permission was withdrawn; the system has already ended the scan.
        }
    }
}
