import Flutter
import UIKit

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // Opens the iOS share sheet (see lib/helpers/native_share.dart).
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "thestationerybox/share", binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler { call, result in
        guard call.method == "shareText",
          let args = call.arguments as? [String: Any],
          let text = args["text"] as? String, !text.isEmpty
        else {
          result(FlutterMethodNotImplemented)
          return
        }
        let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        // iPad needs an anchor for the popover.
        sheet.popoverPresentationController?.sourceView = controller.view
        sheet.popoverPresentationController?.sourceRect = CGRect(
          x: controller.view.bounds.midX, y: controller.view.bounds.maxY - 80, width: 0, height: 0)
        controller.present(sheet, animated: true)
        result(true)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
