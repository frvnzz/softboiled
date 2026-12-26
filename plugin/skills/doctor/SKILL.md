---
name: doctor
description: Find out why Softboiled shows no notifications or opens the wrong tab.
disable-model-invocation: true
allowed-tools: Bash("${CLAUDE_PLUGIN_ROOT}/scripts/softboiled.sh" *)
---

Run `"${CLAUDE_PLUGIN_ROOT}/scripts/softboiled.sh" --data "${CLAUDE_PLUGIN_DATA}" doctor` and explain the result in a few sentences.

- Lines that start with FIX are problems. Explain the fix next to them.
- "Last events" shows what happened to recent notifications. "sent" means macOS accepted it. If the user still saw nothing, a Focus mode or the notification settings for Softboiled hid it.
- Don't change any settings without asking.
