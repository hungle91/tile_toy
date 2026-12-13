import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TileToyBackup") {
      // Keeps the Photos folder out of iCloud and computer backups.
      FlutterMethodChannel(name: "tile_toy/backup", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in
          guard call.method == "exclude", let path = call.arguments as? String else {
            result(FlutterMethodNotImplemented)
            return
          }
          var url = URL(fileURLWithPath: path, isDirectory: true)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          do {
            try url.setResourceValues(values)
            result(nil)
          } catch {
            result(FlutterError(code: "exclude", message: error.localizedDescription, details: nil))
          }
        }
    }
  }
}
