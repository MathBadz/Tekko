// Asks for one permission at a time, when its test starts.
import AVFoundation
import CoreBluetooth
import CoreLocation

final class PermissionHandler: NSObject, CLLocationManagerDelegate, CBCentralManagerDelegate {
  private var location: CLLocationManager?
  private var bluetooth: CBCentralManager?
  private var finishLocation: ((String) -> Void)?
  private var finishBluetooth: ((String) -> Void)?

  func request(_ name: String, completion: @escaping (String) -> Void) {
    switch name {
    case "microphone":
      AVAudioSession.sharedInstance().requestRecordPermission { isGranted in
        // iOS asks once, so a refusal can only be changed in Settings.
        DispatchQueue.main.async { completion(isGranted ? "granted" : "blocked") }
      }
    case "location":
      requestLocation(completion)
    case "bluetooth":
      requestBluetooth(completion)
    default:
      completion("denied")
    }
  }

  private func requestLocation(_ completion: @escaping (String) -> Void) {
    guard finishLocation == nil else { return completion("denied") }
    let manager = location ?? CLLocationManager()
    location = manager
    manager.delegate = self
    let status = CLLocationManager.authorizationStatus()
    if status == .notDetermined {
      finishLocation = completion
      manager.requestWhenInUseAuthorization()
    } else {
      completion(Self.name(of: status))
    }
  }

  func locationManager(
    _ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus
  ) {
    guard status != .notDetermined, let finish = finishLocation else { return }
    finishLocation = nil
    finish(Self.name(of: status))
  }

  private static func name(of status: CLAuthorizationStatus) -> String {
    status == .authorizedWhenInUse || status == .authorizedAlways ? "granted" : "blocked"
  }

  private func requestBluetooth(_ completion: @escaping (String) -> Void) {
    guard finishBluetooth == nil else { return completion("denied") }
    finishBluetooth = completion
    // Creating a manager shows the system prompt when it is still undecided.
    bluetooth = CBCentralManager(delegate: self, queue: nil)
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    guard central.state != .unknown, central.state != .resetting,
      let finish = finishBluetooth
    else { return }
    finishBluetooth = nil
    bluetooth = nil
    finish(central.state == .unauthorized ? "blocked" : "granted")
  }
}
