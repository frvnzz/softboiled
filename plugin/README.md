# Softboiled

Native macOS notifications for Claude Code. You get one when a session is done, needs your input or stops with an error. A click opens the right tab in Terminal and iTerm2, and the app everywhere else.

- `/softboiled:setup` asks for permission and sends a test notification.
- `/softboiled:doctor` finds out why notifications are missing.
- The settings are in `/config`: sound, message preview, your own icon and your own sound.

You need macOS 13 or later. The plugin makes no network requests. The app in `app/` is built from the source at https://github.com/frvnzz/softboiled, where you also find the full documentation.
