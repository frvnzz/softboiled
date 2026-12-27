import AppKit
import UserNotifications

#if canImport(SoftboiledCore)
import SoftboiledCore
#endif

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    enum Task {
        case post(Banner, Session, sound: Bool)
        case focus(Session)
        case doctor
        case waitForClick
    }

    private let task: Task
    private let center = UNUserNotificationCenter.current()

    init(_ task: Task) { self.task = task }

    func applicationDidFinishLaunching(_ notification: Notification) {
        center.delegate = self
        switch task {
        case .post(let banner, let session, let sound): post(banner, session, sound: sound)
        case .focus(let session): session.focus { self.quit() }
        case .doctor: Doctor.run(center) { self.quit() }
        case .waitForClick: quit(after: 5)
        }
    }

    private func post(_ banner: Banner, _ session: Session, sound: Bool, isRetry: Bool = false) {
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            guard granted else {
                // macOS refuses for a moment while another session installs an update of the app.
                if !isRetry {
                    return DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        self.post(banner, session, sound: sound, isRetry: true)
                    }
                }
                Log.write(
                    "not allowed to send notifications: \(error?.localizedDescription ?? "off in System Settings")")
                self.finish("Notifications are off. Allow them in System Settings > Notifications > Softboiled.", 1)
                return
            }
            let content = UNMutableNotificationContent()
            content.title = banner.title
            content.subtitle = NSLocalizedString(banner.status.rawValue, comment: "")
            content.body = banner.body
            content.userInfo = session.userInfo
            if sound {
                let custom = Bundle.main.url(forResource: "custom", withExtension: "caf")
                content.sound = custom.map { UNNotificationSound(named: .init($0.lastPathComponent)) } ?? .default
            }
            self.center.add(UNNotificationRequest(identifier: banner.id, content: content, trigger: nil)) { error in
                Log.write("\(banner.status): " + (error?.localizedDescription ?? "sent"))
                self.finish(error?.localizedDescription ?? "Sent.", error == nil ? 0 : 1, after: 1)
            }
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        done([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler done: @escaping () -> Void
    ) {
        let session = Session(userInfo: response.notification.request.content.userInfo)
        done()
        DispatchQueue.main.async { session.focus { self.quit() } }
    }

    /// Messages are for `test`. Hooks have to stay silent.
    private func finish(_ message: String, _ code: Int32, after seconds: Double = 0) {
        if arguments.first == "test" { print(message) }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exit(arguments.first == "test" ? code : 0) }
    }

    private func quit(after seconds: Double = 0) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { NSApp.terminate(nil) }
    }
}
