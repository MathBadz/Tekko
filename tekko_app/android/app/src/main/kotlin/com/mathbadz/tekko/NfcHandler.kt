// Notices a card or tag held against the phone. Nothing is read from it, and
// its serial number is not kept.
package com.mathbadz.tekko

import android.app.Activity
import android.nfc.NfcAdapter
import android.nfc.Tag
import java.util.concurrent.atomic.AtomicInteger

class NfcHandler(private val activity: Activity) {
    private val adapter: NfcAdapter? = NfcAdapter.getDefaultAdapter(activity)
    private val taps = AtomicInteger()

    @Volatile private var kind: String? = null
    private var isWanted = false
    private var isReading = false

    fun start(): Nothing? {
        if (adapter == null) throw UnsupportedHardwareException("This phone has no NFC.")
        taps.set(0)
        kind = null
        isWanted = true
        isReading = false
        readWhenOn()
        return null
    }

    fun read(): Map<String, Any?> {
        readWhenOn()
        return mapOf(
            "enabled" to (adapter?.isEnabled == true),
            "taps" to taps.get(),
            "kind" to kind,
        )
    }

    fun stop(): Nothing? {
        if (isReading) adapter?.disableReaderMode(activity)
        isWanted = false
        isReading = false
        return null
    }

    /** NFC may be switched on from the status bar while the test is open. */
    private fun readWhenOn() {
        val nfc = adapter ?: return
        if (!nfc.isEnabled) {
            isReading = false
            return
        }
        if (!isWanted || isReading) return
        nfc.enableReaderMode(activity, ::onTag, READ_FLAGS, null)
        isReading = true
    }

    private fun onTag(tag: Tag) {
        kind = tag.techList.firstOrNull()?.substringAfterLast('.')
        taps.incrementAndGet()
    }

    private companion object {
        const val READ_FLAGS = NfcAdapter.FLAG_READER_NFC_A or
            NfcAdapter.FLAG_READER_NFC_B or
            NfcAdapter.FLAG_READER_NFC_F or
            NfcAdapter.FLAG_READER_NFC_V or
            NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK
    }
}
