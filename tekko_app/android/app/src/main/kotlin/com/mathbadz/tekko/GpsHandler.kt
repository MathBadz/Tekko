// Satellite reception for the GPS test. The position itself is never kept or
// sent to the app; only how good the fix was and how long it took.
package com.mathbadz.tekko

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.GnssStatus
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.SystemClock

class GpsHandler(private val activity: Activity, private val mainThread: Handler) {
    private val manager =
        activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager

    private var isWatching = false
    private var startedAt = 0L
    private var seen: Int? = null
    private var used: Int? = null
    private var strongest: Double? = null
    private var accuracy: Double? = null
    private var secondsToFix: Int? = null

    private val fixes = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            if (secondsToFix == null) {
                secondsToFix = ((SystemClock.elapsedRealtime() - startedAt) / 1000).toInt()
            }
            accuracy = if (location.hasAccuracy()) location.accuracy.toDouble() else null
        }

        // Android 10 and older call these, and crash if they are missing.
        @Deprecated("Deprecated in Java")
        override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit

        override fun onProviderEnabled(provider: String) = Unit

        override fun onProviderDisabled(provider: String) = Unit
    }

    private val satellites = object : GnssStatus.Callback() {
        override fun onSatelliteStatusChanged(status: GnssStatus) {
            val all = 0 until status.satelliteCount
            seen = status.satelliteCount
            used = all.count(status::usedInFix)
            strongest = all.map(status::getCn0DbHz).maxOrNull()?.takeIf { it > 0 }?.toDouble()
        }
    }

    /** Dart asks for precise location first; without it this throws. */
    @SuppressLint("MissingPermission")
    fun start(): Nothing? {
        if (!activity.packageManager.hasSystemFeature(PackageManager.FEATURE_LOCATION_GPS)) {
            throw UnsupportedHardwareException("This device has no GPS receiver.")
        }
        stop()
        seen = null
        used = null
        strongest = null
        accuracy = null
        secondsToFix = null
        startedAt = SystemClock.elapsedRealtime()
        manager.requestLocationUpdates(
            LocationManager.GPS_PROVIDER,
            UPDATE_MILLIS,
            0f,
            fixes,
            mainThread.looper,
        )
        @Suppress("DEPRECATION")
        manager.registerGnssStatusCallback(satellites, mainThread)
        isWatching = true
        return null
    }

    fun read(): Map<String, Any?> = mapOf(
        "enabled" to manager.isProviderEnabled(LocationManager.GPS_PROVIDER),
        "satellitesSeen" to seen,
        "satellitesUsed" to used,
        "strongestSignal" to strongest,
        "accuracyMeters" to accuracy,
        "secondsToFix" to secondsToFix,
    )

    fun stop(): Nothing? {
        if (isWatching) {
            manager.removeUpdates(fixes)
            manager.unregisterGnssStatusCallback(satellites)
            isWatching = false
        }
        return null
    }

    private companion object {
        const val UPDATE_MILLIS = 1000L
    }
}
