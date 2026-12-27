# Contributing

## Build and try it

You need the Xcode Command Line Tools (`xcode-select --install`). `swift test` needs the full Xcode.

```
swift test
scripts/test.sh
scripts/lint.sh
scripts/build.sh
claude --plugin-dir ./plugin
```

`scripts/lint.sh --fix` corrects the formatting. It uses the formatter that comes with Swift 6, [ShellCheck](https://www.shellcheck.net) (`brew install shellcheck`) and Prettier, which needs Node.js. You can check one part at a time, for example `scripts/lint.sh swift`.

`scripts/build.sh` puts the universal app into `plugin/app/Softboiled` and signs it ad hoc. To imitate a click on a notification, run the installed app with `focus`, the bundle ID and the terminal device:

```
open -n ~/.claude/plugins/data/softboiled-inline/Softboiled.app --args focus com.apple.Terminal ttys004
```

macOS never asks for permission for an app in a temporary folder, so allow notifications from the plugin's data folder first.

## How it fits together

| Path | Purpose |
| --- | --- |
| `Sources/SoftboiledCore` | Decides whether to notify and with which text. No macOS UI, covered by unit tests. |
| `Sources/Softboiled` | The app: notifications, focusing the session, icons, log and `doctor`. |
| `plugin/` | What people install: manifest, hooks, commands, installer script and the built app. |
| `plugin/scripts/softboiled.sh` | Copies the app into the plugin's data folder, applies a custom icon or sound and runs it. |

Claude Code runs `softboiled.sh hook` and passes the event as JSON. The app decides, starts itself again as an independent process and returns, so Claude Code doesn't wait for the notification. The second process shows the notification and quits. After a click, macOS starts it again.

## Rules for changes

- Hooks must never print, fail visibly or slow Claude Code down.
- If something is unclear, notify. A notification too many is better than a missed one.
- The log must not contain message texts, project names or paths.
- No dependencies, no network requests, no changes to other apps or system processes.
- New texts need an entry in every `Localizable.strings`.
- Keep the bundle ID and the default icon. macOS ties permissions and its icon cache to them.
- Don't commit `plugin/app` in pull requests. Releases rebuild and sign it.
- Update the README and the changelog in the same pull request.

Commits follow [Conventional Commits](https://www.conventionalcommits.org/).

## Release

1. Set `version` in `plugin/.claude-plugin/plugin.json` and move the changelog entries to that version.
2. Run `scripts/build.sh` with `SIGN_IDENTITY` and `SIGN_KEYCHAIN` set, so the app keeps its signature. With another signature, macOS asks everyone for permission again.
3. Run `scripts/test.sh`, commit, tag `vX.Y.Z` and publish a GitHub release with the changelog entry.
