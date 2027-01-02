#!/usr/bin/env bash
# fetch.sh — Fetch a candidate skill from a git URL, local folder, or remote archive into /tmp staging.
# Needed so skill-importer can inspect external skills cleanly before adapting them into a bucket.
#
# Usage:
#   fetch.sh <source> [subpath]
#   fetch.sh -h | --help
#
# Arguments:
#   <source>   git URL (https://... or git@...), local directory path, archive URL (.tar.gz/.tgz/.zip), or raw URL
#   [subpath]  optional subdirectory inside repository containing the skill
#
# Dependencies:
#   Required: bash, date, mkdir, rm, mv, cp, sed
#   Optional (by source type): git, curl, tar, unzip
#
# Exit codes:
#   0  success (prints staging directory path to stdout)
#   1  invalid source or fetch failure
#   2  missing dependency or bad usage
set -euo pipefail

show_help() {
  # Print the header documentation block at the top of this script.
  sed -n '2,/^set -euo/ { /^set -euo/d; s/^# \{0,1\}//; p; }' "$0"
}

die() {
  echo "error: $1" >&2
  exit "${2:-1}"
}

need() {
  command -v "$1" >/dev/null 2>&1 || die "required binary '$1' is not installed or not in PATH" 2
}

if [[ $# -lt 1 ]]; then
  show_help >&2
  exit 2
fi

case "$1" in
  -h|--help) show_help; exit 0 ;;
esac

SOURCE="$1"
SUBPATH="${2:-}"

STAGING_BASE="/tmp/skill-importer-staging"
STAGING_DIR="${STAGING_BASE}/$(date +%s)_$$"
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"

if [[ -d "$SOURCE" ]]; then
  cp -a "$SOURCE/." "$STAGING_DIR/"
elif [[ "$SOURCE" =~ ^(https://|git@|git://).*\.git$ ]] || [[ "$SOURCE" =~ ^https://github\.com/ ]]; then
  need git
  git clone --depth 1 --quiet "$SOURCE" "$STAGING_DIR/repo" >&2
  if [[ -n "$SUBPATH" ]]; then
    [[ -d "$STAGING_DIR/repo/$SUBPATH" ]] || die "subpath '$SUBPATH' not found in repo" 1
    cp -a "$STAGING_DIR/repo/$SUBPATH/." "$STAGING_DIR/"
  elif [[ ! -f "$STAGING_DIR/repo/SKILL.md" && -d "$STAGING_DIR/repo/skills" ]]; then
    cp -a "$STAGING_DIR/repo/skills/." "$STAGING_DIR/"
  else
    cp -a "$STAGING_DIR/repo/." "$STAGING_DIR/"
    rm -rf "$STAGING_DIR/.git"
  fi
  rm -rf "$STAGING_DIR/repo"
elif [[ "$SOURCE" =~ ^https?://.*\.(tar\.gz|tgz)$ ]]; then
  need curl; need tar
  curl -fsSL "$SOURCE" | tar -xz -C "$STAGING_DIR" >&2
elif [[ "$SOURCE" =~ ^https?://.*\.zip$ ]]; then
  need curl; need unzip
  TMP_ZIP="${STAGING_DIR}/tmp.zip"
  curl -fsSL "$SOURCE" -o "$TMP_ZIP" >&2
  unzip -q "$TMP_ZIP" -d "$STAGING_DIR" >&2
  rm -f "$TMP_ZIP"
elif [[ "$SOURCE" =~ ^https?:// ]]; then
  need curl
  curl -fsSL "$SOURCE" -o "$STAGING_DIR/SKILL.md" >&2
else
  die "unrecognized or non-existent source: $SOURCE" 1
fi

echo "$STAGING_DIR"
