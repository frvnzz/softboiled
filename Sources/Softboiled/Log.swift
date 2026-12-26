import Foundation

/// A short log next to the installed app. It never contains message text or folder names.
enum Log {
    static let folder = Bundle.main.bundleURL.deletingLastPathComponent()
    static let file = folder.appendingPathComponent("softboiled.log")

    static func write(_ message: String) {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        trim()
        // Appending is safe when several sessions finish at the same time.
        let descriptor = open(file.path, O_WRONLY | O_APPEND | O_CREAT, 0o600)
        guard descriptor >= 0 else { return }
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        _ = line.withCString { Darwin.write(descriptor, $0, strlen($0)) }
        close(descriptor)
    }

    private static func trim() {
        let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int) ?? 0
        guard size > 50_000 else { return }
        try? (recent(100).joined(separator: "\n") + "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    static func recent(_ count: Int) -> [String] {
        let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        return Array(text.split(separator: "\n").map(String.init).suffix(count))
    }
}
