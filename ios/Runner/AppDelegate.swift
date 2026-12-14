import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  private var didNotifyMessagingPlugin = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    self.launchOptions = launchOptions
    // Required so flutter_local_notifications / FCM can show notifications in the foreground
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Workaround for firebase_messaging 15.x with UISceneDelegate / FlutterImplicitEngineDelegate:
    // UIApplication.didFinishLaunchingNotification fires before plugins are registered here,
    // which otherwise leaves FLTFirebaseMessagingPlugin._initialNotificationGathered == NO
    // and causes getInitialMessage() to hang indefinitely on cold start.
    if !didNotifyMessagingPlugin,
       let messagingPlugin = engineBridge.pluginRegistry.valuePublished(
         byPlugin: "FLTFirebaseMessagingPlugin"
       ) as? NSObject {
      let selector = NSSelectorFromString("application_onDidFinishLaunchingNotification:")
      if messagingPlugin.responds(to: selector) {
        didNotifyMessagingPlugin = true
        let note = Notification(
          name: UIApplication.didFinishLaunchingNotification,
          object: UIApplication.shared,
          userInfo: launchOptions
        )
        messagingPlugin.perform(selector, with: note)
      }
    }
  }
}
