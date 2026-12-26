#!/bin/sh
# Installs the app into the plugin's data folder if needed, then runs it.
# Usage: softboiled.sh [--data FOLDER] hook|test|doctor
#
# The data folder stays the same when the plugin is updated, so macOS keeps the permissions of the app.

[ "$(uname)" = Darwin ] || exit 0
root=$(cd "$(dirname "$0")/.." && pwd)
data=${CLAUDE_PLUGIN_DATA:-}
if [ "$1" = --data ]; then data=$2; shift 2; fi

# Hooks stay silent and never fail, also when macOS itself prints a warning.
[ "$1" != hook ] || exec >/dev/null 2>&1
command=$1
fail() {
  echo "$1" >&2
  [ "$command" = hook ] && exit 0
  exit 1
}
[ -n "$data" ] || fail "No data folder. Run this through the plugin."

source_app=$root/app/Softboiled
app=$data/Softboiled.app
icon=${CLAUDE_PLUGIN_OPTION_ICON:-}
sound=${CLAUDE_PLUGIN_OPTION_SOUND_FILE:-}
case $icon in "~/"*) icon=$HOME/${icon#"~/"} ;; esac
case $sound in "~/"*) sound=$HOME/${sound#"~/"} ;; esac
missing=
[ -z "$icon" ] || [ -f "$icon" ] || { icon=; missing="icon"; }
[ -z "$sound" ] || [ -f "$sound" ] || { sound=; missing="$missing sound"; }

sum() { cksum < "$1" | tr ' ' -; }

wanted() {
  sum "$source_app/Contents/MacOS/softboiled"
  sum "$source_app/Contents/Info.plist"
  [ -z "$icon" ] || echo "icon $(sum "$icon")"
  [ -z "$sound" ] || echo "sound $(sum "$sound")"
  [ -z "$missing" ] || echo "missing $missing"
}

# A changed app needs a new signature. An own icon also gets its own bundle ID, because macOS
# caches icons by ID and would keep showing the old one.
customise() {
  if [ -n "$icon" ]; then
    "$source_app/Contents/MacOS/softboiled" icon "$icon" "$1/Contents/Resources/AppIcon.icns" || return 1
    plutil -replace CFBundleIdentifier -string "io.github.frvnzz.softboiled.icon-$(sum "$icon")" "$1/Contents/Info.plist" || return 1
  fi
  if [ -n "$sound" ]; then
    afconvert -f caff -d LEI16 "$sound" "$1/Contents/Resources/custom.caf" || return 1
  fi
  codesign --force --sign - "$1" 2>/dev/null
}

install_app() {
  new=$data/new.$$
  rm -rf "$data"/new.*
  [ -z "$missing" ] || echo "Own file not found: $missing" >&2
  mkdir -p "$new" && cp -R "$source_app" "$new/Softboiled.app" || return 1
  if [ -n "$icon$sound" ] && ! customise "$new/Softboiled.app"; then
    echo "Could not use your own icon or sound, using the default." >&2
    rm -rf "$new/Softboiled.app" && cp -R "$source_app" "$new/Softboiled.app" || return 1
  fi
  rm -f "$data/installed"
  rm -rf "$app" && mv "$new/Softboiled.app" "$app" && rm -rf "$new" || return 1
  # Two installations at once would put one app into the other. The next event installs it again.
  [ ! -e "$app/Softboiled.app" ] || { rm -rf "$app"; return 1; }
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app" 2>/dev/null
  echo "$1" > "$data/installed"
}

# Commands don't get the plugin options, so they leave an installed app as it is.
if [ "$1" = hook ] || [ ! -x "$app/Contents/MacOS/softboiled" ]; then
  stamp=$(wanted)
  if [ "$stamp" != "$(cat "$data/installed" 2>/dev/null)" ]; then
    mkdir -p "$data" && [ -w "$data" ] || fail "Can't write to $data"
    # Several sessions can finish at once. Only one of them installs, the others wait for it.
    tries=0
    until mkdir "$data/lock" 2>/dev/null; do
      tries=$((tries + 1))
      # An old lock was left behind by a killed session. A fresh one belongs to a running installation.
      find "$data/lock" -maxdepth 0 -mmin +1 -delete 2>/dev/null
      [ "$tries" -lt 50 ] || break
      sleep 0.1
    done
    if [ "$tries" -lt 50 ]; then
      if [ "$stamp" != "$(cat "$data/installed" 2>/dev/null)" ]; then
        install_app "$stamp" 2>"$data/install.log"
      fi
      rmdir "$data/lock" 2>/dev/null
    fi
  fi
fi

[ -x "$app/Contents/MacOS/softboiled" ] || fail "The app is not installed. Try again in a minute."
exec "$app/Contents/MacOS/softboiled" "$@"
