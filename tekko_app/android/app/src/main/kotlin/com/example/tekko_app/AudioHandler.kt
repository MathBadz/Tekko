// Plays PCM audio through a chosen speaker and records from the microphone.
package com.example.tekko_app

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread
import kotlin.math.log10
import kotlin.math.sqrt

class AudioHandler(activity: Activity) {
    private val manager = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private var track: AudioTrack? = null
    private var recorder: AudioRecord? = null
    private var recorderThread: Thread? = null
    private var captured = ByteArrayOutputStream()

    @Volatile
    private var isRecording = false

    /** Loudness of the latest block, in dB below full scale. */
    @Volatile
    var level = SILENCE_DB
        private set

    fun play(samples: ByteArray, sampleRate: Int, channels: Int, route: String): Nothing? {
        stopPlayback()
        val usesEarpiece = route == "earpiece"
        val output = manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).firstOrNull {
            it.type == if (usesEarpiece) {
                AudioDeviceInfo.TYPE_BUILTIN_EARPIECE
            } else {
                AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
            }
        }
        if (usesEarpiece && output == null) {
            throw UnsupportedHardwareException("This device has no earpiece.")
        }
        val attributes = AudioAttributes.Builder()
            .setUsage(
                if (usesEarpiece) {
                    AudioAttributes.USAGE_VOICE_COMMUNICATION
                } else {
                    AudioAttributes.USAGE_MEDIA
                },
            )
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(sampleRate)
            .setChannelMask(
                if (channels == 2) AudioFormat.CHANNEL_OUT_STEREO else AudioFormat.CHANNEL_OUT_MONO,
            )
            .build()
        track = AudioTrack.Builder()
            .setAudioAttributes(attributes)
            .setAudioFormat(format)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .setBufferSizeInBytes(samples.size)
            .build()
            .apply {
                // Bypasses headphones, so a plugged-in jack cannot hide a dead speaker.
                if (output != null) preferredDevice = output
                write(samples, 0, samples.size)
                play()
            }
        return null
    }

    fun stopPlayback(): Nothing? {
        track?.release()
        track = null
        return null
    }

    // PermissionHandler has already been asked; without it the constructor fails safely.
    @SuppressLint("MissingPermission")
    fun startRecording(): Nothing? {
        stopCapture()
        val minimum = AudioRecord.getMinBufferSize(
            RECORD_RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
        )
        if (minimum <= 0) throw UnsupportedHardwareException("This device has no usable microphone.")
        val source = AudioRecord(
            // Android requires this source to skip noise suppression, which would remove test tones.
            MediaRecorder.AudioSource.VOICE_RECOGNITION,
            RECORD_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            minimum * 2,
        )
        if (source.state != AudioRecord.STATE_INITIALIZED) {
            source.release()
            throw UnsupportedHardwareException("The microphone could not be opened.")
        }
        captured = ByteArrayOutputStream()
        level = SILENCE_DB
        isRecording = true
        recorder = source
        source.startRecording()
        recorderThread = thread(name = "tekko-recorder") { capture(source) }
        return null
    }

    private fun capture(source: AudioRecord) {
        val block = ShortArray(RECORD_RATE / BLOCKS_PER_SECOND)
        val limit = RECORD_RATE * Short.SIZE_BYTES * MAX_SECONDS
        while (isRecording && captured.size() < limit) {
            val count = source.read(block, 0, block.size)
            if (count <= 0) break
            val bytes = ByteBuffer.allocate(count * Short.SIZE_BYTES).order(ByteOrder.nativeOrder())
            bytes.asShortBuffer().put(block, 0, count)
            captured.write(bytes.array())
            var sum = 0.0
            for (i in 0 until count) {
                val value = block[i] / FULL_SCALE
                sum += value * value
            }
            val loudness = sqrt(sum / count)
            level = if (loudness <= 0) SILENCE_DB else maxOf(SILENCE_DB, 20 * log10(loudness))
        }
    }

    fun stopRecording(): Map<String, Any> {
        stopCapture()
        return mapOf("samples" to captured.toByteArray(), "sampleRate" to RECORD_RATE)
    }

    private fun stopCapture() {
        isRecording = false
        recorderThread?.join(JOIN_TIMEOUT_MS)
        recorderThread = null
        recorder?.release()
        recorder = null
    }

    fun dispose() {
        stopPlayback()
        stopCapture()
    }

    private companion object {
        const val RECORD_RATE = 48000
        const val BLOCKS_PER_SECOND = 20
        const val MAX_SECONDS = 30
        const val JOIN_TIMEOUT_MS = 500L
        const val FULL_SCALE = 32768.0
        const val SILENCE_DB = -96.0
    }
}
