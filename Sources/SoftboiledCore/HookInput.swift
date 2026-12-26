import Foundation

/// The JSON that Claude Code passes to a hook. Unknown or malformed fields are ignored, so a change
/// in Claude Code costs a detail in the banner and not the whole banner.
public struct HookInput {
    public var event = "Stop"
    public var sessionID = ""
    public var cwd = ""
    public var message = ""
    public var reply = ""
    public var error = ""
    public var backgroundTaskTypes: [String] = []
    public var hasScheduledWakeups = false

    public init() {}

    public init(json data: Data) {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return }
        func text(_ key: String) -> String { root[key] as? String ?? "" }
        if !text("hook_event_name").isEmpty { event = text("hook_event_name") }
        sessionID = text("session_id")
        cwd = text("cwd")
        message = text("message")
        reply = text("last_assistant_message")
        error = text("error")
        backgroundTaskTypes = (root["background_tasks"] as? [[String: Any]] ?? []).map { $0["type"] as? String ?? "" }
        hasScheduledWakeups = !(root["session_crons"] as? [Any] ?? []).isEmpty
    }
}
