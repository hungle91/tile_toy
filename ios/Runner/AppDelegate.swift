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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TileToyConsent") {
      // The TCF data the UMP form stores in the standard user defaults.
      FlutterMethodChannel(name: "tile_toy/consent", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in
          guard call.method == "tcf" else {
            result(FlutterMethodNotImplemented)
            return
          }
          let defaults = UserDefaults.standard
          var tcf: [String: Any] = [:]
          // string(forKey:) also reads a number, which is what the TCF spec stores.
          tcf["gdprApplies"] = Int(defaults.string(forKey: "IABTCF_gdprApplies") ?? "")
          tcf["purposeConsents"] = defaults.string(forKey: "IABTCF_PurposeConsents")
          result(tcf)
        }
    }
  }
}
