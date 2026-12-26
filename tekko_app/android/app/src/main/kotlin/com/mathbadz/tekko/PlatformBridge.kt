// Routes method calls from Dart to the handler for each hardware area.
package com.mathbadz.tekko

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Thrown when the phone cannot do what was asked. The message is shown to the user. */
class UnsupportedHardwareException(message: String) : Exception(message)

class PlatformBridge(activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "tekko/platform")
    private val mainThread = Handler(Looper.getMainLooper())
    private val device = DeviceHandler(activity)
    private val details = DetailsHandler(activity)
    private val battery = BatteryHandler(activity)
    private val live = LiveHandler(activity, device, details)
    private val permissions = PermissionHandler(activity)
    private val audio = AudioHandler(activity)
    private val wifi = WifiHandler(activity, mainThread)
    private val bluetooth = BluetoothHandler(activity)

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "device.info" -> result.success(device.info())
                "device.conditions" -> result.success(device.conditions())
                "device.details" -> result.success(details.details())
                "device.battery" -> result.success(battery.battery())
                "device.live" -> result.success(live.live())
                "device.keepAwake" -> result.success(device.keepAwake(call.arguments as Boolean))
                "device.preferFastestDisplay" ->
                    result.success(device.preferFastestDisplay(call.arguments as Boolean))
                "device.claimScreenEdges" ->
                    result.success(device.claimScreenEdges(call.arguments as Boolean))
                "device.vibrate" -> result.success(device.vibrate((call.arguments as Int).toLong()))
                "device.share" -> result.success(device.share(call.arguments as String))
                "device.openSettings" -> result.success(device.openSettings())
                "permission.request" -> permissions.request(call.arguments as String, result)
                "audio.play" -> result.success(
                    audio.play(
                        call.argument<ByteArray>("samples")!!,
                        call.argument<Int>("sampleRate")!!,
                        call.argument<Int>("channels")!!,
                        call.argument<String>("route")!!,
                    ),
                )
                "audio.stop" -> result.success(audio.stopPlayback())
                "audio.startRecording" -> result.success(audio.startRecording())
                "audio.level" -> result.success(audio.level)
                "audio.stopRecording" -> result.success(audio.stopRecording())
                "wifi.status" -> result.success(wifi.status())
                "wifi.scan" -> wifi.scan(result)
                "bluetooth.status" -> result.success(bluetooth.status())
                "bluetooth.startScan" -> result.success(bluetooth.startScan())
                "bluetooth.devices" -> result.success(bluetooth.devices())
                "bluetooth.stopScan" -> result.success(bluetooth.stopScan())
                else -> result.notImplemented()
            }
        } catch (error: UnsupportedHardwareException) {
            result.error("unsupported", error.message, null)
        } catch (error: SecurityException) {
            Log.w(TAG, "${call.method} needs a permission", error)
            result.error("permission", "Permission is needed for this test.", null)
        } catch (error: RuntimeException) {
            Log.e(TAG, "${call.method} failed", error)
            result.error("failed", "This phone could not run the test.", null)
        }
    }

    fun onPermissionResult(requestCode: Int) = permissions.onResult(requestCode)

    fun dispose() {
        channel.setMethodCallHandler(null)
        audio.dispose()
        wifi.dispose()
        bluetooth.dispose()
    }

    private companion object {
        const val TAG = "Tekko"
    }
}
