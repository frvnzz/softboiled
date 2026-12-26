import Foundation

/// Plugin options, which Claude Code passes to hooks as CLAUDE_PLUGIN_OPTION_<KEY>.
public struct Options: Equatable {
    public var sound = false
    public var preview = true
    public var scripted = false
    public var alwaysShow = false

    public init() {}

    public init(environment: [String: String]) {
        func flag(_ key: String, _ fallback: Bool) -> Bool {
            switch environment["CLAUDE_PLUGIN_OPTION_\(key)"]?.lowercased() {
            case "true", "1", "on", "yes": return true
            case "false", "0", "off", "no": return false
            default: return fallback
            }
        }
        sound = flag("SOUND", sound)
        preview = flag("PREVIEW", preview)
        scripted = flag("SCRIPTED", scripted)
        alwaysShow = flag("ALWAYS_SHOW", alwaysShow)
    }
}
