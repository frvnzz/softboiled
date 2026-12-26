import AppKit

/// Where a Claude session runs: the app, its terminal device and, inside tmux, the pane.
struct Session {
    var app = ""
    var tty = ""
    var tmux: Tmux?

    static func current(environment: [String: String]) -> Session {
        var session = Session()
        session.app = environment["__CFBundleIdentifier"] ?? knownApps[environment["TERM_PROGRAM"] ?? ""] ?? ""
        session.tty = Detached.tty(environment) ?? parentTTY() ?? ""
        session.tmux = Tmux(environment: environment)
        return session
    }

    private static let knownApps = [
        "Apple_Terminal": Terminal.appleTerminal.rawValue,
        "iTerm.app": Terminal.iTerm.rawValue,
        "ghostty": "com.mitchellh.ghostty",
        "WezTerm": "com.github.wez.wezterm",
        "WarpTerminal": "dev.warp.Warp-Stable",
        "vscode": "com.microsoft.VSCode",
    ]

    // MARK: Notification payload

    init() {}

    init(userInfo: [AnyHashable: Any]) {
        app = userInfo["app"] as? String ?? ""
        tty = userInfo["tty"] as? String ?? ""
        tmux = Tmux(userInfo: userInfo)
    }

    var userInfo: [String: String] {
        ["app": app, "tty": tty].merging(tmux?.userInfo ?? [:]) { $1 }
    }

    // MARK: Looking and focusing

    /// The terminal device the user sees. Inside tmux that is the one tmux is attached to.
    private var visibleTTY: String { tmux.map { $0.clientTTY ?? "" } ?? tty }

    /// Terminals that can select a tab, the likely one first. tmux may have been started from another app.
    private var terminals: [Terminal] {
        let likely = Terminal(rawValue: app)
        if tmux == nil { return likely.map { [$0] } ?? [] }
        return ([likely] + Terminal.allCases.filter { $0 != likely }).compactMap { $0 }
    }

    /// True only if the tab is certainly in front and the user is at the Mac. If unsure, a banner is better.
    var isInView: Bool {
        guard let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
              let terminal = terminals.first(where: { $0.rawValue == front }),
              secondsSinceLastInput < 30, tmux?.isPaneVisible ?? true
        else { return false }
        let tty = visibleTTY
        return isDevice(tty) && terminal.selectedTTY == tty
    }

    private var secondsSinceLastInput: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }

    func focus(then done: @escaping () -> Void) {
        tmux?.selectPane()
        let tty = visibleTTY
        if isDevice(tty), terminals.contains(where: { $0.isRunning && $0.select(tty) }) {
            Log.write("click: selected the tab")
            return done()
        }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app) else { return done() }
        Log.write("click: opened \(app)")
        NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, _ in done() }
    }
}

/// Also keeps anything else out of the AppleScript source.
func isDevice(_ tty: String) -> Bool {
    tty.range(of: "^ttys[0-9]+$", options: .regularExpression) != nil
}

/// Hooks have no terminal of their own, so take it from the Claude process above.
func parentTTY() -> String? {
    var pid = getppid()
    while pid > 1 {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var query = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&query, 4, &info, &size, nil, 0) == 0, size > 0 else { return nil }
        if info.kp_eproc.e_tdev != -1, let name = devname(info.kp_eproc.e_tdev, S_IFCHR) {
            let tty = String(cString: name)
            if isDevice(tty) { return tty }
        }
        pid = info.kp_eproc.e_ppid
    }
    return nil
}
