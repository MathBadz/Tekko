// Counts how often the system announces one event while a test is open. Used for
// the power button (the screen going off) and the charger (power being lost).
package com.mathbadz.tekko

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter

class BroadcastCounter(private val activity: Activity, private val action: String) {
    private var receiver: BroadcastReceiver? = null

    var count = 0
        private set

    fun start(): Nothing? {
        stop()
        count = 0
        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                count++
            }
        }.also { activity.registerReceiver(it, IntentFilter(action)) }
        return null
    }

    fun stop(): Nothing? {
        receiver?.let(activity::unregisterReceiver)
        receiver = null
        return null
    }
}
