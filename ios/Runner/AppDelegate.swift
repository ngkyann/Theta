import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ThetaPlatformChannel") {
      let channel = FlutterMethodChannel(
        name: "theta/apps",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "getTimeZone":
          result(TimeZone.current.identifier)
        case "getPlatformCapabilities":
          result([
            "platform": "ios",
            "supportsInstalledApps": false,
            "supportsForegroundTracking": false,
            "supportsBackgroundService": false,
            "supportsLocalNotifications": true,
          ])
        case "hasUsageAccess":
          result(false)
        case "getApps", "getDailyUsage":
          result([])
        case "openUsageAccessSettings":
          if let url = URL(string: UIApplication.openSettingsURLString) {
            DispatchQueue.main.async {
              UIApplication.shared.open(url)
            }
          }
          result(nil)
        case "saveAndStartMonitor", "stopMonitor":
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
