#!/usr/bin/env bash
set -euo pipefail

# obi-wm CLI (yabai-style -m commands). Hammerspoon passes OBI_BIN.
OBI_BIN="${OBI_BIN:-/opt/homebrew/opt/obi/obi.app/Contents/MacOS/obi}"
obi() { "$OBI_BIN" "$@"; }

# зависимости
[ -x "$OBI_BIN" ] || { echo "obi not found at $OBI_BIN" >&2; exit 1; }
command -v jq    >/dev/null 2>&1 || { echo "jq not found in PATH" >&2; exit 1; }
command -v osascript >/dev/null 2>&1 || { echo "osascript not found" >&2; exit 1; }

# helper: получить список id окон Ghostty
get_ids() {
  obi -m query --windows \
    | jq -c 'map(select(.subrole=="AXStandardWindow" and .app=="Ghostty")) | map(.id)'
}

before_ids="$(get_ids)"

if [ "$(/usr/bin/osascript -e 'application "Ghostty" is running')" = "false" ]; then
    open -a /Applications/Ghostty.app
    sleep 0.5
else # otherwise open a new window
    /usr/bin/osascript <<'APPLESCRIPT'
    tell application "Ghostty"
      new window
      delay 0.1
    end tell
APPLESCRIPT
fi

# 2) найти id нового окна (diff по спискам; fallback — фокусное/макс id)
new_win_id=""
for _ in {1..15}; do
  after_ids="$(get_ids)"
  # diff: элементы из after, которых не было в before
  new_win_id="$(jq -r --argjson a "$before_ids" --argjson b "$after_ids" -n '$b - $a | last?')"
  [[ -n "${new_win_id:-}" && "$new_win_id" != "null" ]] && break
  sleep 0.07
done

if [[ -z "${new_win_id:-}" || "$new_win_id" == "null" ]]; then
  echo "could not determine new Ghostty window id" >&2
  exit 1
fi

obi -m window "$new_win_id" --space mouse --focus "$new_win_id"
