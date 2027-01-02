#!/usr/bin/env bash
# skill-manager.sh — single entrypoint for skill auditing and TIMELINE generation.
# Needed so skill-manager follows the one-entrypoint-with-modes script contract.
#
# Usage:
#   skill-manager.sh audit [skill-name ...]
#   skill-manager.sh timeline [--check] [--skills-dir DIR]
#
# stdout: data only · stderr: diagnostics/counts · exit 0 ok · 1 findings/stale · 2 cannot run
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
command -v python3 >/dev/null 2>&1 || { echo "error: python3 not found" >&2; exit 2; }

usage() {
  echo "usage: skill-manager.sh audit [skill-name ...] | timeline [--check] [--skills-dir DIR]" >&2
  exit 2
}

[[ $# -ge 1 ]] || usage
MODE="$1"; shift

case "$MODE" in
  audit)    exec python3 "$SCRIPT_DIR/audit.py" "$@" ;;
  timeline) exec python3 "$SCRIPT_DIR/generate_timeline.py" "$@" ;;
  *)        usage ;;
esac
