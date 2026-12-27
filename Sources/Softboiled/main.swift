import AppKit

#if canImport(SoftboiledCore)
import SoftboiledCore
#endif

let arguments = Array(CommandLine.arguments.dropFirst())
let delegate: AppDelegate

// Never stay around, for example when nobody answers a permission prompt.
DispatchQueue.global().asyncAfter(deadline: .now() + 60) {
    if arguments.first == "test" {
        print(
            "macOS is still waiting for an answer. Allow Softboiled in System Settings > Notifications and try again.")
    }
    exit(1)
}

switch arguments.first {
case "hook":
    let json = FileHandle.standardInput.readDataToEndOfFile()
    let input = HookInput(json: json)
    let environment = ProcessInfo.processInfo.environment
    let options = Options(environment: environment)
    switch decide(input, options: options, environment: environment) {
    case .skip(let reason):
        Log.write("\(input.event): no banner, \(reason)")
        exit(0)
    case .show(let banner):
        if !Detached.isDetached(environment), Detached.start(input: json) { exit(0) }
        let session = Session.current(environment: environment)
        if !options.alwaysShow, session.isInView {
            Log.write("\(input.event): no banner, the session is in view")
            exit(0)
        }
        delegate = AppDelegate(.post(banner, session, sound: options.sound))
    }
case "test":
    let text = NSLocalizedString("This is what a notification looks like.", comment: "")
    let banner = Banner(title: "Softboiled", status: .finished, body: text, id: "test")
    let session = Session.current(environment: ProcessInfo.processInfo.environment)
    delegate = AppDelegate(.post(banner, session, sound: false))
case "doctor":
    delegate = AppDelegate(.doctor)
case "icon" where arguments.count == 3:
    exit(makeIcon(from: arguments[1], to: arguments[2]) ? 0 : 1)
case "focus" where arguments.count == 3:
    // Same as a click, for testing: softboiled focus com.apple.Terminal ttys004
    delegate = AppDelegate(.focus(Session(userInfo: ["app": arguments[1], "tty": arguments[2]])))
default:
    // macOS starts the app without arguments when someone clicks a notification.
    delegate = AppDelegate(.waitForClick)
}

let app = NSApplication.shared
app.delegate = delegate
app.run()
