// Routes method calls from Dart to the handler for each hardware area.
import Flutter
import UIKit

/// The phone cannot do what was asked. The message is shown to the user.
struct UnsupportedHardwareError: Error {
  let message: String
}

final class PlatformBridge {
  private let channel: FlutterMethodChannel
  private let device = DeviceHandler()
  private let permissions = PermissionHandler()
  private let audio = AudioHandler()
  private let wifi = WifiHandler()
  private let bluetooth = BluetoothHandler()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "tekko/platform", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      do {
        try self.handle(call, result)
      } catch let error as UnsupportedHardwareError {
        result(FlutterError(code: "unsupported", message: error.message, details: nil))
      } catch {
        NSLog("Tekko: %@ failed: %@", call.method, error.localizedDescription)
        result(
          FlutterError(
            code: "failed", message: "This phone could not run the test.", details: nil))
      }
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) throws {
    switch call.method {
    case "device.info":
      result(try device.info())
    case "device.conditions":
      result(device.conditions())
    case "device.details":
      result(device.details())
    case "device.battery":
      result(device.battery())
    case "device.live":
      throw UnsupportedHardwareError(message: "iPhone does not let apps read live load figures.")
    case "device.keepAwake":
      UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
      result(nil)
    case "device.preferFastestDisplay":
      // Info.plist already lets Flutter use the fastest rate on iPhone.
      result(nil)
    case "device.claimScreenEdges":
      // iPhone has no system gesture on the side edges.
      result(nil)
    case "device.vibrate":
      try device.vibrate(milliseconds: call.arguments as? Int ?? 0)
      result(nil)
    case "device.share":
      try device.share(text: call.arguments as? String ?? "")
      result(nil)
    case "device.openSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
      }
      result(nil)
    case "device.openLink":
      guard let url = URL(string: call.arguments as? String ?? "") else {
        throw UnsupportedHardwareError(message: "That address could not be read.")
      }
      UIApplication.shared.open(url) { opened in
        result(
          opened
            ? nil
            : FlutterError(
              code: "unsupported", message: "No app on this phone can open that.", details: nil))
      }
    case "permission.request":
      permissions.request(call.arguments as? String ?? "") { result($0) }
    case "audio.play":
      guard let arguments = call.arguments as? [String: Any],
        let samples = arguments["samples"] as? FlutterStandardTypedData,
        let sampleRate = arguments["sampleRate"] as? Int,
        let channels = arguments["channels"] as? Int
      else {
        throw UnsupportedHardwareError(message: "The test sound could not be prepared.")
      }
      try audio.play(
        samples: samples.data, sampleRate: sampleRate, channels: channels,
        usesEarpiece: arguments["route"] as? String == "earpiece")
      result(nil)
    case "audio.stop":
      audio.stopPlayback()
      result(nil)
    case "audio.startRecording":
      try audio.startRecording()
      result(nil)
    case "audio.level":
      result(audio.level)
    case "audio.stopRecording":
      result(audio.stopRecording())
    case "wifi.status":
      wifi.status { result($0) }
    case "wifi.scan":
      throw UnsupportedHardwareError(
        message: "iPhone does not let apps list nearby networks. Check the list in Settings.")
    case "bluetooth.status":
      result(bluetooth.status())
    case "bluetooth.startScan":
      try bluetooth.startScan()
      result(nil)
    case "bluetooth.devices":
      result(bluetooth.devices())
    case "bluetooth.stopScan":
      bluetooth.stopScan()
      result(nil)
    case "camera.list", "camera.open", "camera.capture", "camera.close", "flash.set",
      "buttons.watch", "buttons.pressed", "buttons.stop",
      "charger.watch", "charger.drops", "charger.stop",
      "sensors.watch", "sensors.read", "sensors.stop",
      "biometric.status", "biometric.authenticate", "biometric.cancel",
      "biometric.openSettings", "sim.status",
      "gps.watch", "gps.read", "gps.stop",
      "nfc.watch", "nfc.read", "nfc.stop":
      throw UnsupportedHardwareError(message: "This test is not built for iPhone yet.")
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
