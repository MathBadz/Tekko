// Routes method calls from Dart to the handler for each hardware area.
package com.mathbadz.tekko

import android.app.Activity
import android.content.Intent
import android.hardware.camera2.CameraAccessException
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.KeyEvent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

/** Thrown when the phone cannot do what was asked. The message is shown to the user. */
class UnsupportedHardwareException(message: String) : Exception(message)

class PlatformBridge(
    activity: Activity,
    messenger: BinaryMessenger,
    textures: TextureRegistry,
) : MethodChannel.MethodCallHandler {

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
    private val sensors = SensorHandler(activity)
    private val biometric = BiometricHandler(activity)
    private val sim = SimHandler(activity)
    private val gps = GpsHandler(activity, mainThread)
    private val nfc = NfcHandler(activity)
    private val camera = CameraHandler(activity, textures, mainThread)
    private val buttons = ButtonHandler(activity)
    private val charger = BroadcastCounter(activity, Intent.ACTION_POWER_DISCONNECTED)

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
                "device.openLink" -> result.success(device.openLink(call.arguments as String))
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
                "camera.list" -> result.success(camera.list())
                "camera.open" -> camera.open(call.arguments as String, result)
                "camera.capture" -> camera.capture(result)
                "camera.close" -> result.success(camera.close())
                "flash.set" -> result.success(camera.setFlash(call.arguments as Boolean))
                "buttons.watch" -> result.success(buttons.start())
                "buttons.pressed" -> result.success(buttons.pressed())
                "buttons.stop" -> result.success(buttons.stop())
                "charger.watch" -> result.success(charger.start())
                "charger.drops" -> result.success(charger.count)
                "charger.stop" -> result.success(charger.stop())
                "sensors.watch" -> result.success(sensors.start(call.arguments()!!))
                "sensors.read" -> result.success(sensors.read())
                "sensors.stop" -> result.success(sensors.stop())
                "biometric.status" -> result.success(biometric.status())
                "biometric.authenticate" -> biometric.authenticate(result)
                "biometric.cancel" -> result.success(biometric.cancel())
                "biometric.openSettings" -> result.success(biometric.openSettings())
                "sim.status" -> result.success(sim.status())
                "gps.watch" -> result.success(gps.start())
                "gps.read" -> result.success(gps.read())
                "gps.stop" -> result.success(gps.stop())
                "nfc.watch" -> result.success(nfc.start())
                "nfc.read" -> result.success(nfc.read())
                "nfc.stop" -> result.success(nfc.stop())
                else -> result.notImplemented()
            }
        } catch (error: UnsupportedHardwareException) {
            result.error("unsupported", error.message, null)
        } catch (error: SecurityException) {
            Log.w(TAG, "${call.method} needs a permission", error)
            result.error("permission", "Permission is needed for this test.", null)
        } catch (error: CameraAccessException) {
            Log.w(TAG, "${call.method} could not reach the camera", error)
            result.error(
                "failed",
                "The camera is busy. Close other apps that use it and try again.",
                null,
            )
        } catch (error: RuntimeException) {
            Log.e(TAG, "${call.method} failed", error)
            result.error("failed", "This phone could not run the test.", null)
        }
    }

    fun onPermissionResult(requestCode: Int) = permissions.onResult(requestCode)

    fun onKey(event: KeyEvent): Boolean = buttons.onKey(event)

    fun dispose() {
        channel.setMethodCallHandler(null)
        audio.dispose()
        wifi.dispose()
        bluetooth.dispose()
        camera.dispose()
        buttons.stop()
        charger.stop()
        sensors.stop()
        biometric.cancel()
        gps.stop()
        nfc.stop()
    }

    private companion object {
        const val TAG = "Tekko"
    }
}
