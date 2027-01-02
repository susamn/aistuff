#!/usr/bin/env bash
# hitl-loop.template.sh — Human-in-the-loop bug reproduction template.
# Needed as a last resort when only a human can trigger a bug in a browser/UI,
# while still giving the agent structured KEY=VALUE observations to parse.
#
# Usage:
#   cp <SKILL_PATH>/scripts/hitl-loop.template.sh /tmp/repro-loop.sh
#   # edit the step/capture calls below, then run in an interactive terminal:
#   bash /tmp/repro-loop.sh
#   bash hitl-loop.template.sh -h | --help
#
# Helpers:
#   step "<instruction>"      show instruction, wait for Enter (use for logins)
#   capture VAR "<question>"  prompt user and record answer in VAR (never capture secrets)
#
# Dependencies:
#   Required: bash, sed
#
# Exit codes:
#   0  success (KEY=VALUE summary printed to stdout)
#   2  not running in an interactive terminal (TTY required)
set -euo pipefail

show_help() {
  # Print the header documentation block at the top of this script.
  sed -n '2,/^set -euo/ { /^set -euo/d; s/^# \{0,1\}//; p; }' "$0"
}

case "${1:-}" in
  -h|--help) show_help; exit 0 ;;
esac

if [[ ! -t 0 ]]; then
  echo "error: hitl-loop requires an interactive terminal (TTY); run directly in your shell." >&2
  exit 2
fi

step() {
  printf '\n>>> %s\n' "$1" >&2
  read -r -p "    [Enter when done] " _
}

capture() {
  local var="$1" question="$2" answer
  printf '\n>>> %s\n' "$question" >&2
  read -r -p "    > " answer
  printf -v "$var" '%s' "$answer"
}

# --- edit below ---------------------------------------------------------

step "Open the app at http://localhost:3000 and sign in."

capture ERRORED "Click the 'Export' button. Did it throw an error? (y/n)"

capture ERROR_MSG "Paste the error message (or 'none'):"

# --- edit above ---------------------------------------------------------

printf 'ERRORED=%s\n' "$ERRORED"
printf 'ERROR_MSG=%s\n' "$ERROR_MSG"
