import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Clé Google Maps iOS : restreinte dans Google Cloud à l'identifiant de
    // bundle com.ntemoconsulting.kitunga et à « Maps SDK for iOS ».
    GMSServices.provideAPIKey("AIzaSyBn8pI9BbHJz1gVYtqGc79vijCq826zHVc")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
