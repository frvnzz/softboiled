import XCTest

@testable import SoftboiledCore

final class BannerTests: XCTestCase {
    private func run(_ json: String, _ environment: [String: String] = [:]) -> Decision {
        var full = ["CLAUDE_CODE_ENTRYPOINT": "cli", "CLAUDE_PROJECT_DIR": "/work/big-repo"]
        full.merge(environment) { $1 }
        return decide(HookInput(json: Data(json.utf8)), options: Options(environment: full), environment: full)
    }

    private func banner(_ json: String, _ environment: [String: String] = [:]) throws -> Banner {
        struct NoBanner: Error {}
        guard case .show(let banner) = run(json, environment) else { throw NoBanner() }
        return banner
    }

    private func assertSkipped(_ json: String, _ environment: [String: String] = [:], line: UInt = #line) {
        guard case .skip = run(json, environment) else { return XCTFail("expected no banner", line: line) }
    }

    func testStatuses() throws {
        let cases: [(String, Status)] = [
            (#"{"hook_event_name":"Stop"}"#, .finished),
            (#"{"hook_event_name":"Stop","background_tasks":[],"session_crons":[]}"#, .finished),
            (#"{"hook_event_name":"Stop","background_tasks":[{"type":"shell"}]}"#, .backgroundTask),
            (#"{"hook_event_name":"Stop","session_crons":[{"id":"c"}]}"#, .scheduled),
            (#"{"hook_event_name":"Notification","notification_type":"permission_prompt"}"#, .waiting),
            (#"{"hook_event_name":"StopFailure","error":"server_error"}"#, .failed),
            (#"{"hook_event_name":"StopFailure","error":"rate_limit"}"#, .limit),
        ]
        for (json, status) in cases {
            guard case .show(let banner) = run(json) else {
                XCTFail("no banner for \(json)")
                continue
            }
            XCTAssertEqual(banner.status, status, json)
        }
    }

    func testStaysQuietWhileClaudeContinuesByItself() {
        assertSkipped(#"{"hook_event_name":"Stop","background_tasks":[{"type":"subagent"}]}"#)
        assertSkipped(#"{"hook_event_name":"Stop","background_tasks":[{"type":"shell"},{"type":"workflow"}]}"#)
    }

    func testEntrypoints() throws {
        let stop = #"{"hook_event_name":"Stop"}"#
        assertSkipped(stop, ["CLAUDE_CODE_ENTRYPOINT": "claude-desktop"])
        assertSkipped(stop, ["CLAUDE_CODE_ENTRYPOINT": "claude-desktop-3p"])
        assertSkipped(stop, ["CLAUDE_CODE_ENTRYPOINT": "sdk-cli"])
        for allowed in ["cli", "claude-vscode", "", "something-new"] {
            guard case .show = run(stop, ["CLAUDE_CODE_ENTRYPOINT": allowed]) else {
                XCTFail(allowed)
                continue
            }
        }
        guard case .show = run(stop, ["CLAUDE_CODE_ENTRYPOINT": "sdk-cli", "CLAUDE_PLUGIN_OPTION_SCRIPTED": "true"])
        else { return XCTFail("scripted runs should show when enabled") }
    }

    func testTitleIsTheProjectAndNotTheCurrentFolder() throws {
        let json = #"{"cwd":"/work/big-repo/packages/api/src"}"#
        XCTAssertEqual(try banner(json).title, "big-repo")
        XCTAssertEqual(try banner(json, ["CLAUDE_PROJECT_DIR": ""]).title, "src")
        XCTAssertEqual(try banner("{}", ["CLAUDE_PROJECT_DIR": ""]).title, "Claude")
    }

    func testPreviewCanBeTurnedOff() throws {
        let json = #"{"last_assistant_message":"secret"}"#
        XCTAssertEqual(try banner(json).body, "secret")
        XCTAssertEqual(try banner(json, ["CLAUDE_PLUGIN_OPTION_PREVIEW": "false"]).body, "")
    }

    func testMalformedInputStillGivesABanner() throws {
        for json in [
            "", "not json", "[]", "null", #"{"background_tasks":"x","session_crons":5,"last_assistant_message":null}"#,
        ] {
            guard case .show(let banner) = run(json) else {
                XCTFail(json)
                continue
            }
            XCTAssertEqual(banner.status, .finished)
            XCTAssertFalse(banner.id.isEmpty)
        }
    }

    func testPreview() {
        let cases = [
            "## **Done:** see [the docs](https://x.y/z), fixes #12 in C# and a*b\nmore":
                "Done: see the docs, fixes #12 in C# and a*b",
            "```bash\nnpm test\n```\n---\nAll tests pass.": "All tests pass.",
            "```bash\nnpm test\n```": "npm test",
            "```\nnever closed": "never closed",
            "---\n- first `item` $(whoami) \"Größe\" 🎉": "first item $(whoami) \"Größe\" 🎉",
            "\n\n  \n1. One": "1. One",
            "完了しました。": "完了しました。",
            "": "",
            "---": "",
        ]
        for (markdown, expected) in cases { XCTAssertEqual(preview(of: markdown), expected) }
        XCTAssertEqual(preview(of: String(repeating: "a", count: 500)).count, 180)
    }
}
