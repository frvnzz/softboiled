#!/bin/bash
# Checks formatting and shell scripts. With --fix it also corrects the formatting.
# Usage: scripts/lint.sh [--fix] [swift] [shell] [text]
set -uo pipefail
cd "$(dirname "$0")/.." || exit

fix=
if [ "${1:-}" = --fix ]; then fix=1; shift; fi
[ $# -gt 0 ] || set -- swift shell text
failed=0

for part in "$@"; do
  case $part in
    swift)
      [ -z "$fix" ] || swift format --in-place --recursive Package.swift Sources Tests || failed=1
      swift format lint --strict --recursive Package.swift Sources Tests || failed=1
      ;;
    shell) shellcheck scripts/*.sh plugin/scripts/*.sh || failed=1 ;;
    text) npx --yes prettier@3.10.3 "$([ -n "$fix" ] && echo --write || echo --check)" . || failed=1 ;;
    *) echo "Unknown part: $part" >&2; exit 2 ;;
  esac
done

exit $failed
