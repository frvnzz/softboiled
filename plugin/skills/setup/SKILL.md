---
name: setup
description: Allow notifications for Softboiled and send a test notification.
disable-model-invocation: true
allowed-tools: Bash("${CLAUDE_PLUGIN_ROOT}/scripts/softboiled.sh" *)
---

Set up Softboiled, the macOS notifier for Claude Code. Keep your messages short.

1. Tell the user that macOS may ask whether Softboiled can send notifications, and that they should click Allow.
2. Run `"${CLAUDE_PLUGIN_ROOT}/scripts/softboiled.sh" --data "${CLAUDE_PLUGIN_DATA}" test`
3. Run `"${CLAUDE_PLUGIN_ROOT}/scripts/softboiled.sh" --data "${CLAUDE_PLUGIN_DATA}" doctor`
4. If a line starts with FIX, explain that fix. If everything is ok, ask whether the test notification appeared. If it didn't, a Focus mode is the usual reason.
5. If the output contains a note about two notifications, ask whether to turn off Claude Code's own ones. Only after a yes, set `"preferredNotifChannel": "notifications_disabled"` in `~/.claude/settings.json` and leave everything else in that file as it is.
6. Mention that the options are in `/config`: sound, message preview, own icon and own sound.
