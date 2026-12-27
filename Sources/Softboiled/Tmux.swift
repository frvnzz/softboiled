import Foundation

struct Tmux {
    private let executable: String
    private let socket: String
    private let pane: String

    init?(environment: [String: String]) {
        guard let socket = environment["TMUX"]?.split(separator: ",").first, let pane = environment["TMUX_PANE"] else {
            return nil
        }
        // After a click the app runs without the user's PATH, so remember the full path.
        let folders = (environment["PATH"] ?? "").split(separator: ":") + ["/opt/homebrew/bin", "/usr/local/bin"]
        guard let executable = folders.map({ "\($0)/tmux" }).first(where: FileManager.default.isExecutableFile) else {
            return nil
        }
        (self.executable, self.socket, self.pane) = (executable, String(socket), pane)
    }

    init?(userInfo: [AnyHashable: Any]) {
        guard let executable = userInfo["tmux"] as? String, let socket = userInfo["tmuxSocket"] as? String,
            let pane = userInfo["tmuxPane"] as? String
        else { return nil }
        (self.executable, self.socket, self.pane) = (executable, socket, pane)
    }

    var userInfo: [String: String] { ["tmux": executable, "tmuxSocket": socket, "tmuxPane": pane] }

    /// The most recently used client that shows the session of this pane.
    var clientTTY: String? {
        guard let session = run("display-message", "-p", "-t", pane, "#{session_id}") else { return nil }
        return run("list-clients", "-t", session, "-F", "#{client_activity} #{client_tty}")?
            .split(separator: "\n").max()?
            .split(separator: " ").last?
            .replacingOccurrences(of: "/dev/", with: "")
    }

    var isPaneVisible: Bool {
        run("display-message", "-p", "-t", pane, "#{&&:#{window_active},#{pane_active}}") == "1"
    }

    func selectPane() {
        _ = run("select-window", "-t", pane)
        _ = run("select-pane", "-t", pane)
    }

    private func run(_ arguments: String...) -> String? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = ["-S", socket] + arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
