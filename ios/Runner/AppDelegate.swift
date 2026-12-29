import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Clé Google Maps iOS : restreinte dans Google Cloud à l'identifiant de
    // bundle com.ntemoconsulting.kitunga et à « Maps SDK for iOS ».
    GMSServices.provideAPIKey("AIzaSyBn8pI9BbHJz1gVYtqGc79vijCq826zHVc")
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Cycle de vie UIScene (obligatoire avec le SDK iOS 27 / Xcode 27, sinon
  // l'application plante au lancement) : les plugins s'enregistrent ici.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
