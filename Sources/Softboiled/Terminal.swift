import AppKit

/// Terminals whose tabs can be found by terminal device.
enum Terminal: String, CaseIterable {
    case appleTerminal = "com.apple.Terminal"
    case iTerm = "com.googlecode.iterm2"

    var isRunning: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).isEmpty }

    var selectedTTY: String? {
        let source: String
        switch self {
        case .appleTerminal:
            // Some windows, such as Settings, have no tabs and raise an error.
            source = """
                repeat with i from 1 to count of windows
                    try
                        if frontmost of window i then return tty of selected tab of window i
                    end try
                end repeat
                """
        case .iTerm:
            source = "return tty of current session of current window"
        }
        return run(source, timeout: 3)?.stringValue?.replacingOccurrences(of: "/dev/", with: "")
    }

    func select(_ tty: String) -> Bool {
        let source: String
        switch self {
        case .appleTerminal:
            source = """
                repeat with i from 1 to count of windows
                    try
                        set w to window i
                        repeat with t in tabs of w
                            if tty of t is "/dev/\(tty)" then
                                set selected of t to true
                                set miniaturized of w to false
                                set frontmost of w to true
                                activate
                                return true
                            end if
                        end repeat
                    end try
                end repeat
                return false
                """
        case .iTerm:
            // The window comes last. Selecting it changes the order of the windows, and w is only a position.
            source = """
                repeat with w in windows
                    repeat with t in tabs of w
                        repeat with s in sessions of t
                            if tty of s is "/dev/\(tty)" then
                                select s
                                select t
                                select w
                                activate
                                return true
                            end if
                        end repeat
                    end repeat
                end repeat
                return false
                """
        }
        return run(source, timeout: 30)?.booleanValue ?? false
    }

    private func run(_ source: String, timeout: Int) -> NSAppleEventDescriptor? {
        guard isRunning else { return nil }
        var error: NSDictionary?
        let script = NSAppleScript(
            source: """
                with timeout of \(timeout) seconds
                tell application id "\(rawValue)"
                \(source)
                end tell
                end timeout
                """)
        let result = script?.executeAndReturnError(&error)
        if let error { Log.write("\(self): \(error[NSAppleScript.errorMessage] ?? error)") }
        return error == nil ? result : nil
    }
}
