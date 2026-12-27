import Foundation

/// Raw values are the English texts and the keys in Localizable.strings.
public enum Status: String, CaseIterable {
    case finished = "Finished"
    case backgroundTask = "Finished, background task still running"
    case scheduled = "Finished for now, scheduled to continue"
    case waiting = "Waiting for you"
    case failed = "Stopped by an error"
    case limit = "Limit reached"
}

public struct Banner: Equatable {
    public var title: String
    public var status: Status
    public var body: String
    /// Each session has one notification. A newer one replaces it.
    public var id: String

    public init(title: String, status: Status, body: String, id: String) {
        (self.title, self.status, self.body, self.id) = (title, status, body, id)
    }
}

public enum Decision: Equatable {
    case show(Banner)
    case skip(String)
}

public func decide(_ input: HookInput, options: Options, environment: [String: String]) -> Decision {
    let entrypoint = environment["CLAUDE_CODE_ENTRYPOINT"] ?? ""
    if entrypoint.hasPrefix("claude-desktop") { return .skip("the desktop app sends its own notifications") }
    if entrypoint.hasPrefix("sdk-"), !options.scripted { return .skip("scripted run") }

    let status: Status
    var body = preview(of: input.reply)
    switch input.event {
    case "Notification":
        status = .waiting
        body = input.message
    case "StopFailure":
        status = input.error == "rate_limit" ? .limit : .failed
    default:
        // Claude resumes on its own once these finish, so the task is not done yet.
        if input.backgroundTaskTypes.contains(where: { $0 == "subagent" || $0 == "workflow" }) {
            return .skip("subagents are still running")
        }
        if input.hasScheduledWakeups {
            status = .scheduled
        } else {
            status = input.backgroundTaskTypes.isEmpty ? .finished : .backgroundTask
        }
    }

    // The folder the session started in. The current one changes when Claude uses cd.
    let folder = [environment["CLAUDE_PROJECT_DIR"] ?? "", input.cwd].first { !$0.isEmpty } ?? "Claude"
    return .show(
        Banner(
            title: URL(fileURLWithPath: folder).lastPathComponent,
            status: status,
            body: options.preview ? body : "",
            id: input.sessionID.isEmpty ? UUID().uuidString : input.sessionID))
}

/// The first line with words in it, without Markdown. Code blocks only count if there is nothing else.
public func preview(of markdown: String) -> String {
    func replace(_ text: String, _ pattern: String, _ template: String = "") -> String {
        text.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
    }
    func firstLine(_ text: String) -> String {
        for line in text.components(separatedBy: .newlines) {
            var line = replace(line, #"!?\[([^\]]*)\]\([^)]*\)"#, "$1")
            line = replace(line, #"\*\*|`"#)
            line = replace(line, #"^\s*(#+|[-*>])?\s+|\s+$"#)
            if line.rangeOfCharacter(from: .alphanumerics) != nil { return line }
        }
        return ""
    }
    let prose = firstLine(replace(markdown, #"(?s)```.*?(```|$)"#))
    let line = prose.isEmpty ? firstLine(replace(markdown, #"```\w*"#)) : prose
    return line.count > 180 ? line.prefix(179) + "…" : line
}
