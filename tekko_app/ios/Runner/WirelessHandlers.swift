// Wi-Fi connection details and Bluetooth LE scanning, within what iOS allows.
import CoreBluetooth
import NetworkExtension

final class WifiHandler {
  /// The Wi-Fi interface on every iPhone and iPad.
  private static let interfaceName = "en0"

  func status(completion: @escaping ([String: Any]) -> Void) {
    guard let address = Self.ipAddress() else {
      return completion(["isConnected": false])
    }
    var values: [String: Any] = ["isConnected": true, "ipAddress": address]
    guard #available(iOS 14.0, *) else { return completion(values) }
    // Gives only the name and security type; iOS leaves signal strength empty.
    NEHotspotNetwork.fetchCurrent { network in
      if let network = network {
        values["ssid"] = network.ssid
      }
      DispatchQueue.main.async { completion(values) }
    }
  }

  private static func ipAddress() -> String? {
    var first: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&first) == 0 else { return nil }
    defer { freeifaddrs(first) }
    var next = first
    while let entry = next?.pointee {
      next = entry.ifa_next
      guard let address = entry.ifa_addr,
        address.pointee.sa_family == UInt8(AF_INET),
        String(cString: entry.ifa_name) == interfaceName
      else { continue }
      var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
      let status = getnameinfo(
        address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count), nil, 0,
        NI_NUMERICHOST)
      if status == 0 { return String(cString: host) }
    }
    return nil
  }
}

final class BluetoothHandler: NSObject, CBCentralManagerDelegate {
  /// iOS reports this when it has no reading.
  private static let missingSignal = 127

  private var manager: CBCentralManager?
  private var wantsScan = false
  private var found = [UUID: [String: Any]]()

  func status() -> [String: Any] {
    let manager = activeManager()
    return [
      "isSupported": manager.state != .unsupported,
      // The state arrives a moment after launch, so unknown is not "off".
      "isEnabled": manager.state == .poweredOn || manager.state == .unknown,
    ]
  }

  func startScan() throws {
    let manager = activeManager()
    if manager.state == .poweredOff {
      throw UnsupportedHardwareError(message: "Turn on Bluetooth, then scan again.")
    }
    found.removeAll()
    wantsScan = true
    scanIfReady(manager)
  }

  func devices() -> [[String: Any]] {
    Array(found.values)
  }

  func stopScan() {
    wantsScan = false
    if manager?.state == .poweredOn { manager?.stopScan() }
  }

  private func activeManager() -> CBCentralManager {
    if let manager = manager { return manager }
    let created = CBCentralManager(delegate: self, queue: nil)
    manager = created
    return created
  }

  private func scanIfReady(_ central: CBCentralManager) {
    guard wantsScan, central.state == .poweredOn else { return }
    central.scanForPeripherals(
      withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    scanIfReady(central)
  }

  func centralManager(
    _ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
    advertisementData: [String: Any], rssi RSSI: NSNumber
  ) {
    guard RSSI.intValue != Self.missingSignal else { return }
    var device: [String: Any] = [
      "id": peripheral.identifier.uuidString,
      "signalDbm": RSSI.intValue,
    ]
    let advertised = advertisementData[CBAdvertisementDataLocalNameKey] as? String
    if let name = advertised ?? peripheral.name {
      device["name"] = name
    }
    found[peripheral.identifier] = device
  }
}
