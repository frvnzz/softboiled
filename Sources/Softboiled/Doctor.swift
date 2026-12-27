import AppKit
import UserNotifications

enum Doctor {
    static func run(_ center: UNUserNotificationCenter, isRetry: Bool = false, then done: @escaping () -> Void) {
        center.getNotificationSettings { settings in
            // Can be wrong for a moment while another session installs an update of the app.
            if settings.authorizationStatus == .notDetermined, !isRetry {
                return DispatchQueue.main.asyncAfter(deadline: .now() + 1) { run(center, isRetry: true, then: done) }
            }
            DispatchQueue.main.async {
                report(settings)
                done()
            }
        }
    }

    private static func report(_ settings: UNNotificationSettings) {
        let environment = ProcessInfo.processInfo.environment
        let session = Session.current(environment: environment)
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
        let system = ProcessInfo.processInfo.operatingSystemVersion

        func line(_ name: String, _ value: String, fix: String? = nil) {
            print("\(fix == nil ? "ok  " : "FIX ") \(name): \(value)" + (fix.map { "\n       \($0)" } ?? ""))
        }

        print("Softboiled \(version), macOS \(system.majorVersion).\(system.minorVersion).\(system.patchVersion)")

        switch settings.authorizationStatus {
        case .authorized, .provisional: line("Notifications", "allowed")
        case .notDetermined: line("Notifications", "not asked yet", fix: "Run the test and click Allow.")
        default: line("Notifications", "off", fix: "System Settings > Notifications > Softboiled > allow.")
        }
        if settings.authorizationStatus == .authorized {
            switch settings.alertStyle {
            case .banner: line("Banner style", "temporary")
            case .alert: line("Banner style", "persistent, banners stay until you close them")
            default:
                line(
                    "Banner style", "none", fix: "System Settings > Notifications > Softboiled > choose a banner style."
                )
            }
        }

        let quarantined = getxattr(Bundle.main.bundlePath, "com.apple.quarantine", nil, 0, 0, 0) >= 0
        line(
            "Quarantine", quarantined ? "set" : "none",
            fix: quarantined ? "macOS may block the app. Reinstall the plugin with claude plugin install." : nil)

        line("App", session.app.isEmpty ? "unknown" : session.app)
        line("Terminal device", session.tty.isEmpty ? "none" : session.tty)
        if session.tmux != nil { line("tmux", "found") }
        let exact = session.tmux != nil || Terminal(rawValue: session.app) != nil
        line(
            "Click",
            exact
                ? "selects the tab, if allowed in Privacy & Security > Automation" : "opens the app, not the exact tab")
        line("Started as", environment["CLAUDE_CODE_ENTRYPOINT"] ?? "outside of Claude Code")

        let twice = ["com.mitchellh.ghostty", "net.kovidgoyal.kitty", Terminal.iTerm.rawValue]
        if twice.contains(session.app) {
            print(
                "note Claude Code sends its own notifications in this terminal. If you see two, run /config and turn off its notifications."
            )
        }

        let problems =
            (try? String(contentsOf: Log.folder.appendingPathComponent("install.log"), encoding: .utf8)) ?? ""
        for problem in problems.split(separator: "\n") {
            line("Installation", String(problem), fix: "Check the paths in /config.")
        }

        print("\nLast events:")
        let events = Log.recent(8)
        print(events.isEmpty ? "  none yet" : events.map { "  \($0)" }.joined(separator: "\n"))
    }
}
