import Foundation

/// Claude Code waits for hooks, and `claude -p` ends right after them. So the hook starts the app again
/// in a session of its own and returns immediately.
enum Detached {
    private static let ttyKey = "SOFTBOILED_TTY"

    static func isDetached(_ environment: [String: String]) -> Bool { environment[ttyKey] != nil }

    /// The new process is no longer below Claude, so it can't find the terminal device itself.
    static func tty(_ environment: [String: String]) -> String? { environment[ttyKey] }

    static func start(input: Data) -> Bool {
        guard let path = Bundle.main.executablePath else { return false }
        let pipe = Pipe()
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        posix_spawn_file_actions_adddup2(&actions, pipe.fileHandleForReading.fileDescriptor, STDIN_FILENO)
        posix_spawn_file_actions_addinherit_np(&actions, STDOUT_FILENO)
        posix_spawn_file_actions_addinherit_np(&actions, STDERR_FILENO)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETSID | POSIX_SPAWN_CLOEXEC_DEFAULT))
        defer {
            posix_spawn_file_actions_destroy(&actions)
            posix_spawnattr_destroy(&attributes)
        }

        setenv(ttyKey, parentTTY() ?? "", 1)
        var arguments = [strdup(path), strdup("hook"), nil]
        defer { for argument in arguments { free(argument) } }
        var pid: pid_t = 0
        guard posix_spawn(&pid, path, &actions, &attributes, &arguments, environ) == 0 else { return false }

        // Without this, writing would block forever if the new process ends early.
        try? pipe.fileHandleForReading.close()
        signal(SIGPIPE, SIG_IGN)
        try? pipe.fileHandleForWriting.write(contentsOf: input)
        try? pipe.fileHandleForWriting.close()
        return true
    }
}
