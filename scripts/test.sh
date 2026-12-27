#!/bin/bash
# Checks the built plugin: installer, custom icon and sound, signature and texts. Shows no notifications.
# check() evaluates its second argument, which shellcheck can't follow.
# shellcheck disable=SC2016,SC2034,SC2329
set -uo pipefail
cd "$(dirname "$0")/.." || exit
tmp=$(mktemp -d)
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
trap 'find "$tmp" -name "*.app" -maxdepth 3 -exec $lsregister -u {} \; 2>/dev/null; chmod -R u+w "$tmp"; rm -rf "$tmp"' EXIT
failed=0

check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; failed=1; fi; }
# Subagents are still running, so this event never shows a notification.
hook() {
  local data=$1; shift
  echo '{"hook_event_name":"Stop","background_tasks":[{"type":"subagent"}]}' |
    env CLAUDE_CODE_ENTRYPOINT=cli CLAUDE_PLUGIN_DATA="$data" "$@" plugin/scripts/softboiled.sh hook
}
bundle_id() { plutil -extract CFBundleIdentifier raw "$1/Softboiled.app/Contents/Info.plist"; }
valid() { codesign --verify --strict "$1/Softboiled.app" 2>/dev/null; }

built=plugin/app/Softboiled/Contents
version=$(plutil -extract version raw plugin/.claude-plugin/plugin.json)
check "app is universal" '[ "$(lipo -archs $built/MacOS/softboiled | xargs -n1 | sort | xargs)" = "arm64 x86_64" ]'
check "app runs on macOS 13" '[ "$(vtool -show-build $built/MacOS/softboiled | grep -c "minos 13.0")" = 2 ]'
check "app has the version of the plugin" '[ "$(plutil -extract CFBundleShortVersionString raw $built/Info.plist)" = "$version" ]'
check "signature of the built app is valid" 'codesign --verify --strict plugin/app/Softboiled'

keys() { plutil -convert json -o - "$1" | python3 -c 'import json,sys; print(sorted(json.load(sys.stdin)))'; }
for file in Localizable InfoPlist; do
  check "$file.strings has the same keys in all languages" '[ "$(for f in Resources/*.lproj/$file.strings; do keys "$f"; done | sort -u | wc -l)" -eq 1 ]'
done

a="$tmp/with space"
output=$(hook "$a" 2>&1)
check "first hook installs the app" 'valid "$a"'
check "hook prints nothing" '[ -z "$output" ]'
before=$(stat -f %i "$a/Softboiled.app"); hook "$a"
check "second hook doesn't install again" '[ "$before" = "$(stat -f %i "$a/Softboiled.app")" ]'
check "log explains the decision" 'grep -q "subagents are still running" "$a/softboiled.log"'

b="$tmp/parallel"
for _ in $(seq 12); do hook "$b" & done; wait
check "12 sessions at once give 12 log lines" '[ "$(wc -l < "$b/softboiled.log")" -eq 12 ] && valid "$b"'

c="$tmp/custom"
hook "$c" CLAUDE_PLUGIN_OPTION_ICON="$PWD/assets/icon.svg" CLAUDE_PLUGIN_OPTION_SOUND_FILE=/System/Library/Sounds/Glass.aiff
check "custom icon and sound are signed" 'valid "$c" && [ -s "$c/Softboiled.app/Contents/Resources/custom.caf" ]'
check "custom icon gets its own bundle ID" '[[ "$(bundle_id "$c")" == io.github.frvnzz.softboiled.icon-* ]]'
echo broken > "$tmp/broken.png"; hook "$c" CLAUDE_PLUGIN_OPTION_ICON="$tmp/broken.png"
check "broken icon falls back to the default" 'valid "$c" && [ "$(bundle_id "$c")" = io.github.frvnzz.softboiled ]'

hook "$c" CLAUDE_PLUGIN_OPTION_ICON=/missing.png
check "missing icon is reported" 'grep -q "not found: icon" "$c/install.log"'

e="$tmp/readonly"; mkdir "$e"; chmod 500 "$e"; hook "$e"; status=$?
check "read-only data folder neither hangs nor fails" '[ $status -eq 0 ] && [ ! -e "$e/Softboiled.app" ]'

d="$tmp/lock"; mkdir -p "$d/lock"; touch -t 202001010000 "$d/lock"
for _ in $(seq 12); do hook "$d" & done; wait
check "old lock and 12 sessions at once still install one valid app" '[ "$(wc -l < "$d/softboiled.log")" -eq 12 ] && valid "$d"'

exit $failed
