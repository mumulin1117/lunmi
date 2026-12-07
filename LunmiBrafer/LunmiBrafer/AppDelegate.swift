import UIKit
import UserNotifications

@main
final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var window: UIWindow?
    private var pushRegistrationFailed = false

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        let cirriformCymeGauze = UIWindow(frame: UIScreen.main.bounds)
        cirriformCymeGauze.rootViewController = LunmiFlowController()
        cirriformCymeGauze.backgroundColor = UIColor(red: 23 / 255, green: 18 / 255, blue: 48 / 255, alpha: 1)
        self.window = cirriformCymeGauze
        application.registerForRemoteNotifications()
        cirriformCymeGauze.makeKeyAndVisible()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        pushRegistrationFailed = false
        (window?.rootViewController as? LunmiFlowController)?.updatePushToken(deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        pushRegistrationFailed = true
        #if DEBUG
        LunmiDebugLog.event("Notifications", "registrationFailed", ["errorCode": (error as NSError).code])
        #endif
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        guard pushRegistrationFailed else { return }
        pushRegistrationFailed = false
        application.registerForRemoteNotifications()
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .badge, .sound]
    }
}
