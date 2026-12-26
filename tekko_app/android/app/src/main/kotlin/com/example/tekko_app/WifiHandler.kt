// Wi-Fi connection details and nearby network scans.
package com.example.tekko_app

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.ScanResult
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address

class WifiHandler(private val activity: Activity, private val mainThread: Handler) {
    private val wifi =
        activity.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
    private val connectivity =
        activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private var finishScan: ((List<Map<String, Any>>?) -> Unit)? = null

    fun status(): Map<String, Any?> {
        val network = connectivity.activeNetwork
        val isWifi = network != null && connectivity.getNetworkCapabilities(network)
            ?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        if (!isWifi) return mapOf("isEnabled" to wifi.isWifiEnabled, "isConnected" to false)

        // The replacement API needs a callback and hides the name in this direct form.
        @Suppress("DEPRECATION")
        val info = wifi.connectionInfo
        val link = connectivity.getLinkProperties(network)
        return mapOf(
            "isEnabled" to true,
            "isConnected" to true,
            "ssid" to info.ssid?.trim('"')?.takeUnless { it.isEmpty() || it == WifiManager.UNKNOWN_SSID },
            "signalDbm" to info.rssi.takeIf { it > MINIMUM_RSSI },
            "linkSpeedMbps" to info.linkSpeed.takeIf { it > 0 },
            "frequencyMhz" to info.frequency.takeIf { it > 0 },
            "standard" to standardName(info),
            "gateway" to link?.routes?.firstOrNull { it.isDefaultRoute && it.gateway is Inet4Address }
                ?.gateway?.hostAddress,
            "ipAddress" to link?.linkAddresses?.firstOrNull { it.address is Inet4Address }
                ?.address?.hostAddress,
        )
    }

    private fun standardName(info: WifiInfo): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return when (info.wifiStandard) {
            ScanResult.WIFI_STANDARD_11N -> "Wi-Fi 4"
            ScanResult.WIFI_STANDARD_11AC -> "Wi-Fi 5"
            ScanResult.WIFI_STANDARD_11AX -> "Wi-Fi 6"
            ScanResult.WIFI_STANDARD_11BE -> "Wi-Fi 7"
            ScanResult.WIFI_STANDARD_LEGACY -> "Older than Wi-Fi 4"
            else -> null
        }
    }

    fun scan(result: MethodChannel.Result) {
        if (!wifi.isWifiEnabled) throw UnsupportedHardwareException("Turn on Wi-Fi, then scan again.")
        val location = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && !location.isLocationEnabled) {
            throw UnsupportedHardwareException("Turn on Location, then scan again. Android requires it.")
        }
        finishScan?.invoke(null)

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val isFresh = intent.getBooleanExtra(WifiManager.EXTRA_RESULTS_UPDATED, false)
                finishScan?.invoke(if (isFresh) readResults() else null)
            }
        }
        val timeout = Runnable { finishScan?.invoke(null) }
        finishScan = { networks ->
            finishScan = null
            mainThread.removeCallbacks(timeout)
            activity.unregisterReceiver(receiver)
            if (networks != null) {
                result.success(networks)
            } else {
                result.error("scanFailed", SCAN_LIMIT_MESSAGE, null)
            }
        }
        activity.registerReceiver(
            receiver, IntentFilter(WifiManager.SCAN_RESULTS_AVAILABLE_ACTION),
        )
        mainThread.postDelayed(timeout, SCAN_TIMEOUT_MS)
        @Suppress("DEPRECATION")
        val started = wifi.startScan()
        if (!started) finishScan?.invoke(null)
    }

    private fun readResults(): List<Map<String, Any>>? = try {
        @Suppress("DEPRECATION")
        wifi.scanResults.map {
            mapOf("ssid" to it.SSID, "signalDbm" to it.level, "frequencyMhz" to it.frequency)
        }
    } catch (error: SecurityException) {
        null // Permission was withdrawn while the scan ran.
    }

    fun dispose() {
        finishScan?.invoke(null)
    }

    private companion object {
        const val MINIMUM_RSSI = -127
        const val SCAN_TIMEOUT_MS = 12_000L
        const val SCAN_LIMIT_MESSAGE =
            "Android refused the scan. It allows four every two minutes, so wait and try again."
    }
}
