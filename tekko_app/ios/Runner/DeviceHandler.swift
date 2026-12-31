// Device facts, battery and thermal state, vibration, and sharing.
import CoreHaptics
import CoreMotion
import Metal
import UIKit
import os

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
    if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
      info["appVersion"] = version
    }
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
    // Zero means the system would not say.
    let memory = os_proc_available_memory()
    if memory > 0 {
      values["availableRamBytes"] = Int64(memory)
    }
    return values
  }

  /// iOS only says how full the battery is and whether it is charging.
  func battery() -> [String: Any] {
    let level = UIDevice.current.batteryLevel
    let state = UIDevice.current.batteryState
    var values: [String: Any] = ["isPlugged": state == .charging || state == .full]
    // A negative level means iOS does not know it.
    if level >= 0 {
      values["percent"] = Int((level * 100).rounded())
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

/// Deeper facts for the phone details page. iOS gives no clock speeds, battery
/// voltage, or screen density, so those are left out rather than guessed.
extension DeviceHandler {
  func details() -> [String: Any] {
    let screen = UIScreen.main
    var values: [String: Any] = [
      "screenWidth": Int(screen.nativeBounds.width),
      "screenHeight": Int(screen.nativeBounds.height),
      "refreshRates": [Double(screen.maximumFramesPerSecond)],
      "uptimeSeconds": Int(ProcessInfo.processInfo.systemUptime),
      "sensors": Self.motionSensors(),
    ]
    if let graphics = MTLCreateSystemDefaultDevice() {
      values["gpuName"] = graphics.name
    }
    if let cores = Self.systemNumber("hw.perflevel0.physicalcpu") {
      values["performanceCores"] = cores
    }
    if let cores = Self.systemNumber("hw.perflevel1.physicalcpu") {
      values["efficiencyCores"] = cores
    }
    if let kernel = Self.systemText("kern.osrelease") {
      values["kernel"] = kernel
    }
    if let build = Self.systemText("kern.osversion") {
      values["build"] = build
    }
    return values
  }

  private static func motionSensors() -> [[String: Any]] {
    let motion = CMMotionManager()
    let sensors = [
      ("Accelerometer", motion.isAccelerometerAvailable),
      ("Gyroscope", motion.isGyroAvailable),
      ("Magnetometer", motion.isMagnetometerAvailable),
      ("Barometer", CMAltimeter.isRelativeAltitudeAvailable()),
    ]
    return sensors.map { ["name": $0.0, "isPresent": $0.1] }
  }

  private static func systemNumber(_ name: String) -> Int? {
    var value: Int32 = 0
    var size = MemoryLayout<Int32>.size
    return sysctlbyname(name, &value, &size, nil, 0) == 0 ? Int(value) : nil
  }

  private static func systemText(_ name: String) -> String? {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
    var buffer = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
    return String(cString: buffer)
  }
}
