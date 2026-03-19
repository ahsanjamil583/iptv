import Flutter
import UIKit
import AVKit
import Firebase

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    FirebaseApp.configure()
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {

      if let controller = window?.rootViewController as? FlutterViewController {

         let factory = AirPlayButtonFactory(messenger: controller.binaryMessenger)
           registrar(forPlugin: "AirPlayButtonPlugin")?
               .register(factory, withId: "AirPlayButton")

          // Other stuff you already have
          CustomPipPermissionHandler.register(with: controller)

          let airplayChannel = FlutterMethodChannel(
              name: "com.nimdechavest.iptvplayer/airplay",
              binaryMessenger: controller.binaryMessenger
          )
          AirPlayStatusBridge.shared.configure(binaryMessenger: controller.binaryMessenger)

          airplayChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
              if call.method == "showAirPlayDialog" {
                  let airplayVC = AirPlayDialogViewController()
                  airplayVC.modalPresentationStyle = .overCurrentContext
                  airplayVC.modalTransitionStyle = .crossDissolve
                  controller.present(airplayVC, animated: true, completion: nil)
                  AirPlayStatusBridge.shared.publishCurrentStatus()
                  result(nil)
              } else {
                  result(FlutterMethodNotImplemented)
              }
          }
      }

    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
