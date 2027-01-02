#!/usr/bin/env bash
# Single entrypoint for managing susamn/homebrew-tap.
# stdout: data only. stderr: diagnostics. exit 0 ok / 1 violations / 2 cannot run.
set -uo pipefail

SKILL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
TAP_OWNER="susamn"
TAP_REPO="homebrew-tap"
TAP_SLUG="$TAP_OWNER/$TAP_REPO"
SECRET_NAME="HOMEBREW_TAP_TOKEN"
WORKDIR="${TMPDIR:-/tmp}/homebrew-tap-manager.$$"

err()  { printf '%s\n' "$*" >&2; }
die()  { err "$*"; exit 2; }
fail_json() {  # fail_json <id> <reason> [remedy]
  local remedy="${3:-}"
  if [ -n "$remedy" ]; then
    printf '{"status":"error","id":"%s","reason":"%s","remedy":"%s"}\n' "$1" "$2" "$remedy"
  else
    printf '{"status":"error","id":"%s","reason":"%s"}\n' "$1" "$2"
  fi
}
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

need() {
  for b in "$@"; do
    command -v "$b" >/dev/null 2>&1 || die "missing required binary: $b"
  done
}

confirm() {  # confirm <prompt>  — refuses in a non-tty rather than assuming yes
  if [ ! -t 0 ]; then
    err "refusing: '$1' needs an interactive confirmation but stdin is not a tty"
    return 1
  fi
  local reply
  read -r -p "$1 [y/N] " reply
  [ "$reply" = "y" ] || [ "$reply" = "Y" ]
}

# --- tap introspection -------------------------------------------------------

# Echoes: <kind>\t<tool>\t<path>  for every packaged tool in the tap.
tap_entries() {
  gh api "repos/$TAP_SLUG/git/trees/HEAD?recursive=1" \
    --jq '.tree[] | select(.type=="blob") | select(.path|endswith(".rb")) | .path' 2>/dev/null \
  | while read -r p; do
      case "$p" in
        Casks/*)   printf 'cask\t%s\t%s\n'    "$(basename "$p" .rb)" "$p" ;;
        Formula/*) printf 'formula\t%s\t%s\n' "$(basename "$p" .rb)" "$p" ;;
        */*)       : ;;
        *)         printf 'formula\t%s\t%s\n' "$(basename "$p" .rb)" "$p" ;;  # legacy root
      esac
    done
}

tap_file() { gh api "repos/$TAP_SLUG/contents/$1" --jq '.content' 2>/dev/null | base64 -d; }

# Version a tap file currently ships. Casks carry `version "x"`, formulae a
# tagged tarball url; fall back to any vN.N.N in the file.
shipped_version() {
  local body="$1" v
  v=$(printf '%s' "$body" | grep -m1 -oP '^\s*version\s+"\K[^"]+')
  [ -z "$v" ] && v=$(printf '%s' "$body" | grep -m1 -oP 'tags/v?\K[0-9][^./"]*(\.[0-9]+)*')
  [ -z "$v" ] && v=$(printf '%s' "$body" | grep -m1 -oP 'v\K[0-9]+\.[0-9]+\.[0-9]+')
  printf '%s' "${v:-unknown}"
}

# Latest published release, else the newest tag (a repo can be tagged without a
# GitHub release). Empty when neither exists. gh writes its 404 body to stdout,
# so every call must be gated on the exit code, not on the output.
latest_tag() {
  local out
  if out=$(gh api "repos/$TAP_OWNER/$1/releases/latest" --jq '.tag_name' 2>/dev/null); then
    printf '%s' "${out#v}"; return 0
  fi
  if out=$(gh api "repos/$TAP_OWNER/$1/tags?per_page=1" --jq '.[0].name' 2>/dev/null) \
     && [ -n "$out" ] && [ "$out" != "null" ]; then
    printf '%s' "${out#v}"; return 0
  fi
  printf ''
}

has_secret() {
  gh api "repos/$TAP_OWNER/$1/actions/secrets" --jq '.secrets[].name' 2>/dev/null \
    | grep -qx "$SECRET_NAME"
}

# --- modes -------------------------------------------------------------------

mode_status() {
  need gh
  gh auth status >/dev/null 2>&1 || { fail_json status "gh is not authenticated" "run: gh auth login"; return 2; }
  gh api "repos/$TAP_SLUG" >/dev/null 2>&1 || { fail_json status "cannot reach $TAP_SLUG" "check gh auth scopes"; return 2; }

  printf '%-10s %-12s %-10s %-10s %s\n' KIND TOOL SHIPPED LATEST STATE
  local drift=0 kind tool path body ship tag state
  while IFS=$'\t' read -r kind tool path; do
    [ -z "${tool:-}" ] && continue
    body=$(tap_file "$path")
    ship=$(shipped_version "$body")
    tag=$(latest_tag "$tool")
    if [ -z "$tag" ]; then
      state="no-release"
    elif [ "$ship" = "$tag" ]; then
      state="ok"
    else
      state="DRIFT"; drift=1
    fi
    printf '%-10s %-12s %-10s %-10s %s\n' "$kind" "$tool" "$ship" "${tag:--}" "$state"
  done < <(tap_entries)

  printf '\n<tap>: https://github.com/%s\n' "$TAP_SLUG"
  [ "$drift" -eq 1 ] && return 1
  return 0
}

mode_doctor() {
  need gh
  printf '%-14s %-10s %-24s %s\n' REPO SECRET LAST-RELEASE-RUN NOTE
  local kind tool path concl note
  while IFS=$'\t' read -r kind tool path; do
    [ -z "${tool:-}" ] && continue
    if ! gh api "repos/$TAP_OWNER/$tool" >/dev/null 2>&1; then
      printf '%-14s %-10s %-24s %s\n' "$tool" "-" "-" "source repo not found"
      continue
    fi
    # Only a GoReleaser-driven repo needs the tap token. A hand-maintained
    # formula (uff) has no CI and no secret to set — saying MISSING there is
    # noise that trains you to ignore the column.
    if ! gh api "repos/$TAP_OWNER/$tool/contents/.goreleaser.yaml" >/dev/null 2>&1; then
      printf '%-14s %-10s %-24s %s\n' "$tool" "n/a" "-" "hand-maintained formula — bump with: tap.sh bump $tool <version>"
      continue
    fi
    local sec="MISSING"; has_secret "$tool" && sec="present"
    concl=$(gh api "repos/$TAP_OWNER/$tool/actions/runs?per_page=1" \
              --jq '.workflow_runs[0] | "\(.conclusion) \(.created_at[0:10])"' 2>/dev/null)
    { [ -z "$concl" ] || [ "$concl" = "null null" ]; } && concl="none"
    note=""
    [ "$sec" = "MISSING" ] && note="set it: gh secret set $SECRET_NAME --repo $TAP_OWNER/$tool"
    printf '%-14s %-10s %-24s %s\n' "$tool" "$sec" "$concl" "$note"
  done < <(tap_entries)
}

mode_add() {
  need gh git
  local repo="${1:-}"; shift || true
  local path=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --path) path="${2:-}"; shift 2 ;;
      *) die "unknown flag: $1" ;;
    esac
  done
  [ -z "$repo" ] && die "usage: tap.sh add <repo-name> [--path <local-dir>]"
  [ -z "$path" ] && path="$PWD"
  [ -d "$path/.git" ] || die "not a git repo: $path"
  [ -f "$path/go.mod" ] || err "warn: no go.mod in $path — templates assume a Go project; see references/packaging-choice.md"

  local main="."
  [ -d "$path/cmd/$repo" ] && main="./cmd/$repo"

  mkdir -p "$path/.github/workflows"
  for f in "$path/.goreleaser.yaml" "$path/.github/workflows/release.yml"; do
    [ -e "$f" ] && die "refusing to overwrite existing $f"
  done

  sed -e "s|@@NAME@@|$repo|g" -e "s|@@MAIN@@|$main|g" \
      "$SKILL_DIR/templates/goreleaser-go-tui.yaml" > "$path/.goreleaser.yaml"
  cp "$SKILL_DIR/templates/release-workflow.yml" "$path/.github/workflows/release.yml"

  printf '%s\n' "$path/.goreleaser.yaml" "$path/.github/workflows/release.yml"
  err ""
  err "wrote both files (nothing committed, nothing tagged). still to do:"
  err "  1. review .goreleaser.yaml — main is '$main'; fix goos/goarch, description, caveats"
  err "  2. in YOUR OWN terminal: gh secret set $SECRET_NAME --repo $TAP_OWNER/$repo"
  err "  3. commit on a branch, open a PR"
  err "  4. after merge: tap.sh release $repo <version>"
}

mode_release() {
  need gh git
  local repo="${1:-}" ver="${2:-}"
  [ -z "$repo" ] || [ -z "$ver" ] && die "usage: tap.sh release <repo-name> <version>   (version as 1.2.3)"
  case "$ver" in v*) die "pass the version without the leading v (got '$ver')" ;; esac
  local tag="v$ver"

  git rev-parse --git-dir >/dev/null 2>&1 || die "run this from inside the $repo working copy"
  [ -n "$(git status --porcelain)" ] && die "working tree is dirty — commit or stash first"
  local branch; branch=$(git rev-parse --abbrev-ref HEAD)
  [ "$branch" = "main" ] || die "on branch '$branch' — release from main"
  git fetch --quiet origin main || die "cannot fetch origin"
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || die "local main differs from origin/main — pull/push first"
  git rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "tag $tag already exists locally"
  gh api "repos/$TAP_OWNER/$repo/git/ref/tags/$tag" >/dev/null 2>&1 && die "tag $tag already exists on origin"
  [ -f .goreleaser.yaml ] || die "no .goreleaser.yaml — run: tap.sh add $repo"
  has_secret "$repo" || die "$SECRET_NAME is not set on $TAP_OWNER/$repo — the cask push WILL fail 401. Set it first: gh secret set $SECRET_NAME --repo $TAP_OWNER/$repo"

  err "about to tag $tag and push — this publishes a public release and cannot be cleanly undone."
  confirm "push $tag to $TAP_OWNER/$repo?" || { err "aborted"; return 1; }

  git tag -a "$tag" -m "$repo $tag" || die "tag failed"
  git push origin "$tag" || { git tag -d "$tag"; die "push failed; local tag removed"; }

  err "waiting for the release run..."
  sleep 5
  local rid
  rid=$(gh api "repos/$TAP_OWNER/$repo/actions/runs?per_page=1" --jq '.workflow_runs[0].id' 2>/dev/null)
  if [ -n "$rid" ] && [ "$rid" != "null" ]; then
    gh run watch "$rid" --repo "$TAP_OWNER/$repo" --exit-status >&2
    local rc=$?
    if [ $rc -ne 0 ]; then
      err "--- failing step log ---"
      gh run view "$rid" --repo "$TAP_OWNER/$repo" --log-failed 2>&1 | tail -30 >&2
      fail_json release "release run failed for $repo $tag" "read references/troubleshooting.md"
      return 1
    fi
  fi
  printf 'https://github.com/%s/%s/releases/tag/%s\n' "$TAP_OWNER" "$repo" "$tag"
}

mode_bump() {
  need gh jq
  local tool="${1:-}" ver="${2:-}"
  [ -z "$tool" ] || [ -z "$ver" ] && die "usage: tap.sh bump <tool> <version>"
  ver="${ver#v}"
  mkdir -p "$WORKDIR"

  local path="Formula/$tool.rb"
  gh api "repos/$TAP_SLUG/contents/$path" >/dev/null 2>&1 || path="$tool.rb"
  local meta; meta=$(gh api "repos/$TAP_SLUG/contents/$path" 2>/dev/null) \
    || { fail_json bump "no Formula/$tool.rb in the tap" "casks are generated — use: tap.sh release $tool $ver"; return 1; }
  local sha; sha=$(printf '%s' "$meta" | jq -r '.sha')
  printf '%s' "$meta" | jq -r '.content' | base64 -d > "$WORKDIR/old.rb"

  local url="https://github.com/$TAP_OWNER/$tool/archive/refs/tags/v$ver.tar.gz"
  err "fetching $url"
  curl -fsSL "$url" -o "$WORKDIR/src.tar.gz" || { fail_json bump "tarball not found for v$ver" "tag the release first"; return 1; }
  local digest; digest=$(sha256sum "$WORKDIR/src.tar.gz" | cut -d' ' -f1)

  sed -e "s|^\(\s*url\s*\).*|\1\"$url\"|" \
      -e "s|^\(\s*sha256\s*\)\".*\"|\1\"$digest\"|" "$WORKDIR/old.rb" > "$WORKDIR/new.rb"
  if diff -q "$WORKDIR/old.rb" "$WORKDIR/new.rb" >/dev/null; then
    err "no change — already at v$ver"; return 0
  fi
  diff -u "$WORKDIR/old.rb" "$WORKDIR/new.rb" >&2

  confirm "commit this to $TAP_SLUG?" || { err "aborted"; return 1; }
  gh api -X PUT "repos/$TAP_SLUG/contents/$path" \
    -f message="$tool $ver" -f sha="$sha" \
    -f content="$(base64 -w0 "$WORKDIR/new.rb")" --jq '.commit.html_url'
}

mode_verify() {
  need brew
  local tool="${1:-}"
  brew tap | grep -qx "$TAP_OWNER/tap" || brew tap "$TAP_SLUG" >&2 || die "cannot tap $TAP_SLUG"
  local rc=0
  if [ -n "$tool" ]; then
    brew audit --strict --online "$TAP_OWNER/tap/$tool" >&2 || rc=1
    if brew list "$tool" >/dev/null 2>&1; then
      brew reinstall "$TAP_OWNER/tap/$tool" >&2 || rc=1
    fi
  else
    brew audit --strict --online --tap "$TAP_OWNER/tap" >&2 || rc=1
  fi
  [ $rc -eq 0 ] && printf 'audit: clean\n' || printf 'audit: violations (see stderr)\n'
  return $rc
}

usage() {
  cat <<EOF
tap.sh — manage $TAP_SLUG (the only tap)

  status                         every tool: shipped vs latest tag, flags DRIFT
  doctor                         per source repo: $SECRET_NAME present? last run ok?
  add <repo> [--path <dir>]      scaffold .goreleaser.yaml + release workflow
  release <repo> <version>       preflight, confirm, tag, push, follow the run
  bump <tool> <version>          rewrite url+sha256 in a hand-maintained Formula
  verify [tool]                  brew audit --strict --online (+ reinstall round-trip)

exit: 0 ok · 1 violations/drift/declined · 2 cannot run
EOF
}

case "${1:-}" in
  status)  shift; mode_status  "$@" ;;
  doctor)  shift; mode_doctor  "$@" ;;
  add)     shift; mode_add     "$@" ;;
  release) shift; mode_release "$@" ;;
  bump)    shift; mode_bump    "$@" ;;
  verify)  shift; mode_verify  "$@" ;;
  -h|--help|help|"") usage ;;
  *) err "unknown mode: $1"; usage >&2; exit 2 ;;
esac
