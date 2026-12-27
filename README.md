<img src="assets/logo.svg" width="112" alt="Softboiled logo: a pink face with big eyes and a yolk-yellow crack as a grin">

# Softboiled: macOS notifications for Claude Code

Softboiled is an egg timer for Claude Code. It shows a native macOS notification when a session is done, needs your input or stops with an error, so you can work on something else in the meantime. Click the notification to go back to the app Claude runs in. In Terminal, it opens the right tab.

It stays quiet while subagents are still running, and you can use your own image as the icon.

<img src="assets/notification.png" width="420" alt="A macOS notification from Softboiled: project webshop, finished, all 214 tests pass">

## Install

In Claude Code:

```
/plugin install softboiled --marketplace frvnzz/softboiled
```

If Claude Code opens the details of the plugin, choose Install there. Then restart Claude Code or run `/reload-plugins`, and run:

```
/softboiled:setup
```

This sends a test notification. macOS asks once whether Softboiled may send notifications. Click Allow.

You need macOS 13 or later, on Apple silicon or Intel, and Claude Code 2.1.275 or later. There is nothing else to install.

## When do you get a notification?

| Notification                            | When                                                                       |
| --------------------------------------- | -------------------------------------------------------------------------- |
| Finished                                | Claude is done.                                                            |
| Finished, background task still running | Claude is done, but a command it started still runs, such as a dev server. |
| Finished for now, scheduled to continue | Claude continues later by itself, for example with `/loop`.                |
| Waiting for you                         | Claude needs a permission or an answer.                                    |
| Stopped by an error                     | The API returned an error.                                                 |
| Limit reached                           | You hit the usage limit of your plan or a rate limit of the API.           |

You get none while subagents or workflows are still running, because Claude continues by itself after them. You also get none if you are already looking at the session, for scripted runs (`claude -p`) and for the Claude desktop app, which has its own notifications.

If you use `/goal` or your own Stop hooks to make Claude continue, "Finished" can come too early.

Each session has one notification, and a newer one replaces it. The texts are in English or German, depending on your system language.

## Which terminals and editors work?

Notifications work everywhere Claude Code runs on your Mac. What a click does depends on the app:

| App | Click | Quiet while you look at the session |
| --- | --- | --- |
| Terminal | Opens the right tab | Yes |
| iTerm2 | Opens the right tab | Yes |
| tmux in Terminal or iTerm2 | Opens the right tab, window and pane | Yes |
| VS Code, Cursor, Ghostty, WezTerm, Warp, kitty and others | Opens the app | No |

The first click on a notification from Terminal or iTerm2 makes macOS ask whether Softboiled may control that app. It needs this to select the tab. If you decline, a click only opens the app. iTerm2's own tmux mode (`tmux -CC`) is not tested.

Over SSH, Claude Code runs on the other machine, so Softboiled can't notify you.

## Settings

Open `/config` in Claude Code and look for Softboiled, or run `/plugin configure softboiled`.

| Setting         | Default | What it does                                                                       |
| --------------- | ------- | ---------------------------------------------------------------------------------- |
| Sound           | off     | Plays a sound with each notification.                                              |
| Message preview | on      | Shows the first line of Claude's reply. Turn it off if others can see your screen. |
| Always notify   | off     | Also notifies when you are already looking at the session.                         |
| Scripted runs   | off     | Also notifies for `claude -p` and the Agent SDK.                                   |
| Your own icon   | none    | Path to an image.                                                                  |
| Your own sound  | none    | Path to a sound file. Sound has to be on.                                          |

How long a notification stays on screen is a macOS setting: System Settings > Notifications > Softboiled.

### Use your own image or notification sound

- **Icon:** any image macOS can open, such as PNG, JPEG, HEIC or SVG. The centre square is used, so a square image of 512 px or more works best.
- **Sound:** AIFF, WAV, MP3 or M4A, up to 30 seconds.

If a change has no effect, restart Claude Code. macOS sees the app with your icon as a new app and asks for permission again. With your own icon or sound, it may also ask again after an update.

## Claude Code notifications not working?

Run `/softboiled:doctor`. It checks the permissions, shows how your session was detected and lists the last events. The usual reasons:

- **A Focus mode is on.** Allow Softboiled in System Settings > Focus.
- **Notifications are off.** Allow them in System Settings > Notifications > Softboiled.
- **You see every notification twice.** iTerm2, Ghostty and kitty also show Claude Code's own notifications. Turn those off with `"preferredNotifChannel": "notifications_disabled"` in `~/.claude/settings.json`. Softboiled keeps working.
- **A click opens the app but not the tab.** Allow Softboiled to control your terminal in System Settings > Privacy & Security > Automation.
- **You are looking at the session.** That is intended. Turn on "Always notify" to change it.

## Doesn't Claude Code have notifications already?

In iTerm2, Ghostty and kitty, yes. In Terminal it sends a bell at most, and in most other apps nothing. Softboiled works the same everywhere, tells you which project it is and what happened, and takes you back to the session.

## Permissions and privacy

- Softboiled makes no network requests and collects nothing.
- It keeps a log of the last events in `~/.claude/plugins/data/`, without message texts or project names.
- Notifications show the start of Claude's reply. macOS keeps them in Notification Center until you clear them.
- The app in [`plugin/app`](plugin/app) is built from the source in this repository with [`scripts/build.sh`](scripts/build.sh). It is signed with a self-made certificate and not notarized. Notarization needs a paid Apple Developer account, which this project doesn't have. To use your own build, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Update and uninstall

Run this in your terminal, then restart Claude Code:

```
claude plugin update softboiled@softboiled
claude plugin uninstall softboiled@softboiled
```

To get updates automatically, turn on auto-update for the softboiled marketplace in `/plugin`. Uninstalling removes the app, its log and the settings. macOS may keep an entry in System Settings > Notifications for a while.

## Contributing and licence

Bug reports and pull requests are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

[MIT](LICENSE). Unofficial project, not affiliated with or endorsed by Anthropic.
