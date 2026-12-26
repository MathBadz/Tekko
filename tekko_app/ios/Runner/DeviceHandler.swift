// Device facts, battery and thermal state, vibration, and sharing.
import CoreHaptics
import UIKit

final class DeviceHandler {
  private var haptics: CHHapticEngine?

  init() {
    UIDevice.current.isBatteryMonitoringEnabled = true
  }

  func info() throws -> [String: Any] {
    let files = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    let caches = try FileManager.default.url(
      for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    let capacity = try files.resourceValues(forKeys: [.volumeTotalCapacityKey])
    var info: [String: Any] = [
      "manufacturer": "Apple",
      "model": Self.modelIdentifier(),
      "osName": UIDevice.current.systemName,
      "osVersion": UIDevice.current.systemVersion,
      "cores": ProcessInfo.processInfo.activeProcessorCount,
      "ramBytes": Int64(ProcessInfo.processInfo.physicalMemory),
      "maxRefreshRate": Double(UIScreen.main.maximumFramesPerSecond),
      "filesDirectory": files.path,
      "cacheDirectory": caches.path,
    ]
    if let total = capacity.volumeTotalCapacity {
      info["storageTotalBytes"] = Int64(total)
    }
    #if targetEnvironment(simulator)
      info["isEmulator"] = true
    #else
      info["isEmulator"] = false
    #endif
    return info
  }

  /// For example "iPhone16,1". iOS has no public API for the marketing name.
  private static func modelIdentifier() -> String {
    var system = utsname()
    uname(&system)
    return withUnsafePointer(to: &system.machine) {
      $0.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) {
        String(cString: $0)
      }
    }
  }

  func conditions() -> [String: Any] {
    let process = ProcessInfo.processInfo
    let level = UIDevice.current.batteryLevel
    let state = UIDevice.current.batteryState
    var values: [String: Any] = [
      "isCharging": state == .charging || state == .full,
      "isLowPowerMode": process.isLowPowerModeEnabled,
      "thermalLevel": Self.name(of: process.thermalState),
    ]
    // A negative level means iOS does not know it.
    if level >= 0 {
      values["batteryPercent"] = Int((level * 100).rounded())
    }
    let home = URL(fileURLWithPath: NSHomeDirectory())
    let key = URLResourceKey.volumeAvailableCapacityForImportantUsageKey
    if let free = try? home.resourceValues(forKeys: [key]).volumeAvailableCapacityForImportantUsage {
      values["storageFreeBytes"] = free
    }
    return values
  }

  private static func name(of state: ProcessInfo.ThermalState) -> String {
    switch state {
    case .nominal: return "normal"
    case .fair: return "warm"
    case .serious: return "hot"
    case .critical: return "critical"
    @unknown default: return "unknown"
    }
  }

  func vibrate(milliseconds: Int) throws {
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
      throw UnsupportedHardwareError(message: "This device has no vibration motor.")
    }
    let engine = try CHHapticEngine()
    try engine.start()
    let event = CHHapticEvent(
      eventType: .hapticContinuous,
      parameters: [
        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4),
      ],
      relativeTime: 0,
      duration: Double(milliseconds) / 1000)
    let player = try engine.makePlayer(with: CHHapticPattern(events: [event], parameters: []))
    try player.start(atTime: CHHapticTimeImmediate)
    haptics = engine
  }

  func share(text: String) throws {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    guard let root = window?.rootViewController else {
      throw UnsupportedHardwareError(message: "The share sheet could not be opened.")
    }
    let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    // iPad shows this as a popover and needs a place to anchor it.
    sheet.popoverPresentationController?.sourceView = root.view
    sheet.popoverPresentationController?.sourceRect = CGRect(
      x: root.view.bounds.midX, y: root.view.bounds.maxY - 80, width: 1, height: 1)
    root.present(sheet, animated: true)
  }
}
