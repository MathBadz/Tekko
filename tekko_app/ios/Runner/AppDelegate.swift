// Entry point. Connects Flutter to the native test handlers.
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var bridge: PlatformBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "TekkoPlatformBridge") {
      bridge = PlatformBridge(messenger: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
