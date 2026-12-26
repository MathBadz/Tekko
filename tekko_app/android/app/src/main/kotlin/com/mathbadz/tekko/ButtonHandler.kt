// Notices the side buttons while their test is open. Volume presses are taken
// before the system sees them, so testing them does not change the volume.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Intent
import android.view.KeyEvent

class ButtonHandler(activity: Activity) {
    // The power button shows itself by switching the screen off.
    private val screenOff = BroadcastCounter(activity, Intent.ACTION_SCREEN_OFF)
    private val volume = mutableSetOf<String>()
    private var isWatching = false

    fun start(): Nothing? {
        volume.clear()
        screenOff.start()
        isWatching = true
        return null
    }

    fun pressed(): List<String> =
        (if (screenOff.count > 0) volume + "power" else volume).toList()

    fun stop(): Nothing? {
        isWatching = false
        screenOff.stop()
        return null
    }

    /** True when the key is one under test and should go no further. */
    fun onKey(event: KeyEvent): Boolean {
        if (!isWatching) return false
        val button = when (event.keyCode) {
            KeyEvent.KEYCODE_VOLUME_UP -> "volumeUp"
            KeyEvent.KEYCODE_VOLUME_DOWN -> "volumeDown"
            else -> return false
        }
        if (event.action == KeyEvent.ACTION_DOWN) volume.add(button)
        return true
    }
}
