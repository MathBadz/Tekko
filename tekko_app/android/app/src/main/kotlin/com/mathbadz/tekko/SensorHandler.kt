// Reads the proximity and motion sensors while their test is open, keeping the
// lowest and highest value of each axis so a quick movement is not missed.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import kotlin.math.max
import kotlin.math.min

class SensorHandler(activity: Activity) : SensorEventListener {
    private val manager = activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val traces = mutableMapOf<String, Trace>()

    private class Trace(val sensor: Sensor) {
        var values: List<Double>? = null
        var lowest: List<Double>? = null
        var highest: List<Double>? = null

        fun add(event: FloatArray) {
            val now = event.take(AXES).map(Float::toDouble)
            values = now
            lowest = lowest?.zip(now, ::min) ?: now
            highest = highest?.zip(now, ::max) ?: now
        }
    }

    /** Sensors the phone does not have are left out of what [read] returns. */
    fun start(names: List<String>): Nothing? {
        stop()
        for (name in names) {
            val sensor = manager.getDefaultSensor(typeOf(name)) ?: continue
            traces[name] = Trace(sensor)
            manager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
        }
        return null
    }

    fun read(): Map<String, Any?> = traces.mapValues { (_, trace) ->
        mapOf(
            "maxRange" to trace.sensor.maximumRange.toDouble(),
            "values" to trace.values,
            "lowest" to trace.lowest,
            "highest" to trace.highest,
        )
    }

    fun stop(): Nothing? {
        manager.unregisterListener(this)
        traces.clear()
        return null
    }

    override fun onSensorChanged(event: SensorEvent) {
        traces.values.firstOrNull { it.sensor.type == event.sensor.type }?.add(event.values)
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit

    private fun typeOf(name: String): Int =
        when (name) {
            "proximity" -> Sensor.TYPE_PROXIMITY
            "accelerometer" -> Sensor.TYPE_ACCELEROMETER
            "gyroscope" -> Sensor.TYPE_GYROSCOPE
            else -> throw IllegalArgumentException("Unknown sensor: $name")
        }

    private companion object {
        const val AXES = 3
    }
}
