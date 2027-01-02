#!/usr/bin/env bash
# scaffold.sh — Create a new skill directory inside a bucket using the canonical contract.
# Needed so every new skill starts compliant, atomic (no half-created dirs), and agent-safe.
#
# Usage:
#   scaffold.sh <name> --category <bucket> --kind <kind> [options]
#   scaffold.sh -h | --help
#
# Arguments:
#   <name>              kebab-case skill name (matches directory and frontmatter `name`)
#   --category <bucket> engineering | productivity | meta | misc | personal | in-progress
#   --kind <kind>       data | guidance | system | media | meta | debug
#
# Options:
#   --no-scripts        omit scripts/ boilerplate (e.g. doc-only meta skill)
#   --webapp            add mosaic webapp/ skeleton (not valid with --kind guidance)
#   --skills-dir <dir>  override skills root directory (default: resolved from script path)
#   --dry-run           print destination and planned files without writing anything
#   -h, --help          show this documentation and exit 0
#
# Dependencies:
#   Required: bash (4+), date, mktemp, mkdir, mv, rm, chmod, find, sed
#   Optional: fzf (interactive picker when --category/--kind omitted on a TTY)
#
# Exit codes:
#   0  success (created or dry-run printed)
#   1  refused (invalid name, duplicate skill, invalid option combination)
#   2  could not run (missing dependency, unwritable dir, missing required args on non-TTY)
set -euo pipefail

# Resolve skills root from this script's real path (skills/meta/skill-creator/scripts/scaffold.sh).
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
SKILLS_DIR="${SKILLS_DIR:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

ACTIVE_BUCKETS=(engineering productivity meta misc personal in-progress)
ALL_BUCKETS=("${ACTIVE_BUCKETS[@]}" deprecated)
VALID_KINDS=(data guidance system media meta debug)

NAME=""
CATEGORY=""
KIND=""
WEBAPP=0
NO_SCRIPTS=0
DRY_RUN=0
TMP_DIR=""

show_help() {
  # Print the header documentation block at the top of this script.
  sed -n '2,/^set -euo/ { /^set -euo/d; s/^# \{0,1\}//; p; }' "$0"
}

die() {
  local code="${2:-1}"
  echo "error: $1" >&2
  exit "$code"
}

# Remove the staging temp directory on any error or interrupt so failed runs leave no partial dirs.
cleanup() {
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT INT TERM

# Check all required binaries upfront so the script never fails mid-run with raw shell errors.
check_deps() {
  local missing=()
  for bin in date mktemp mkdir mv rm chmod find sed; do
    command -v "$bin" >/dev/null 2>&1 || missing+=("$bin")
  done
  if [[ ${#missing[@]} -gt 0 ]]; then
    die "missing required binary(s): ${missing[*]}" 2
  fi
}

in_list() {
  local needle="$1"; shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

# Require a non-empty option value before shifting, preventing cryptic `shift` crashes.
require_opt_val() {
  local opt="$1" argc="$2" val="${3:-}"
  if [[ "$argc" -lt 2 || -z "$val" || "$val" == -* ]]; then
    die "option '$opt' requires a value" 2
  fi
}

# Offer interactive fzf picking only when stdin is a real terminal; never hang when run by an agent.
pick_interactive() {
  local label="$1"; shift
  if [[ ! -t 0 ]]; then
    die "--$label is required in non-interactive mode (valid: $*)" 2
  fi
  if ! command -v fzf >/dev/null 2>&1; then
    die "--$label is required (install fzf for interactive selection; valid: $*)" 2
  fi
  local picked
  picked="$(printf '%s\n' "$@" | fzf --prompt="$label> " --height=~40% --border --header="Select $label")" || true
  [[ -n "$picked" ]] || die "no $label selected, aborting" 1
  printf '%s' "$picked"
}

# ── parse arguments ───────────────────────────────────────────────────────────
check_deps

if [[ $# -eq 0 ]]; then
  show_help >&2
  exit 2
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      show_help
      exit 0
      ;;
    --category)
      require_opt_val "$1" "$#" "${2:-}"
      CATEGORY="$2"; shift 2
      ;;
    --kind)
      require_opt_val "$1" "$#" "${2:-}"
      KIND="$2"; shift 2
      ;;
    --skills-dir)
      require_opt_val "$1" "$#" "${2:-}"
      SKILLS_DIR="$2"; shift 2
      ;;
    --no-scripts)
      NO_SCRIPTS=1; shift
      ;;
    --webapp)
      WEBAPP=1; shift
      ;;
    --dry-run)
      DRY_RUN=1; shift
      ;;
    --)
      shift
      while [[ $# -gt 0 ]]; do
        [[ -z "$NAME" ]] || die "unexpected extra argument: $1" 2
        NAME="$1"; shift
      done
      ;;
    -*)
      die "unknown option: $1 (use --help for usage)" 2
      ;;
    *)
      [[ -z "$NAME" ]] || die "unexpected extra argument: $1 (use --help for usage)" 2
      NAME="$1"; shift
      ;;
  esac
done

# ── validate inputs ───────────────────────────────────────────────────────────
[[ -n "$NAME" ]] || die "skill <name> is required (use --help for usage)" 2
[[ "$NAME" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || die "name must be kebab-case (a-z, 0-9, hyphens): '$NAME'" 1
if in_list "$NAME" "${ALL_BUCKETS[@]}" commands; then
  die "'$NAME' is a reserved directory name" 1
fi

[[ -n "$CATEGORY" ]] || CATEGORY="$(pick_interactive category "${ACTIVE_BUCKETS[@]}")"
in_list "$CATEGORY" "${ACTIVE_BUCKETS[@]}" || die "invalid --category '$CATEGORY' (valid: ${ACTIVE_BUCKETS[*]})" 1

[[ -n "$KIND" ]] || KIND="$(pick_interactive kind "${VALID_KINDS[@]}")"
in_list "$KIND" "${VALID_KINDS[@]}" || die "invalid --kind '$KIND' (valid: ${VALID_KINDS[*]})" 1

if [[ "$WEBAPP" -eq 1 && "$KIND" == "guidance" ]]; then
  die "--webapp is not valid with --kind guidance" 1
fi
[[ "$KIND" == "guidance" ]] && NO_SCRIPTS=1

[[ -d "$SKILLS_DIR" ]] || die "skills dir not found: $SKILLS_DIR" 2
if [[ "$DRY_RUN" -eq 0 && ! -w "$SKILLS_DIR" ]]; then
  die "skills dir is not writable: $SKILLS_DIR" 2
fi

# Reject duplicates across active buckets because deployment flattens all active buckets into one dir.
for b in "${ACTIVE_BUCKETS[@]}"; do
  if [[ -e "$SKILLS_DIR/$b/$NAME" || -e "$SKILLS_DIR/$b/$NAME.disabled" ]]; then
    die "skill '$NAME' already exists in active bucket '$b'" 1
  fi
done
if [[ -e "$SKILLS_DIR/deprecated/$NAME" ]]; then
  echo "warning: retired skill '$NAME' exists in deprecated/ — continuing" >&2
fi

BUCKET_DIR="$SKILLS_DIR/$CATEGORY"
DEST="$BUCKET_DIR/$NAME"

# ── dry-run mode ──────────────────────────────────────────────────────────────
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "$DEST"
  {
    echo "  SKILL.md"
    if [[ "$NO_SCRIPTS" -eq 1 ]]; then
      echo "  references/topic.md"
    else
      echo "  references/output.md"
      echo "  scripts/run.sh"
      echo "  scripts/thresholds.json"
    fi
    if [[ "$WEBAPP" -eq 1 ]]; then
      echo "  references/schema.md"
      echo "  webapp/app.json"
      echo "  webapp/static/index.html"
      echo "  webapp/static/js/app.js"
      echo "  webapp/static/css/style.css"
    fi
  } | LC_ALL=C sort
  echo "— dry-run only; nothing written" >&2
  exit 0
fi

# ── build atomically in temp dir on same filesystem ───────────────────────────
mkdir -p "$BUCKET_DIR"
[[ -w "$BUCKET_DIR" ]] || die "bucket dir is not writable: $BUCKET_DIR" 2

# Placing temp dir inside BUCKET_DIR guarantees same-filesystem atomic mv.
TMP_DIR="$(mktemp -d "$BUCKET_DIR/.scaffold-${NAME}.XXXXXX")"
DATE="$(date +%F)"

mkdir -p "$TMP_DIR/references"

emit_frontmatter() {
  local extra_resources="$1" extra_tools="$2"
  cat <<EOF
---
name: $NAME
description: TODO one line — what it does, and "Use when <trigger>."
version: 0.1.0
kind: $KIND
intent: TODO
triggers:
  - "TODO phrase a user would actually say"
created_at: $DATE
updated_at: $DATE
guardrails:
  - TODO or delete this block
resources:
  - <SKILL_PATH>/references/
${extra_resources}${extra_tools}---
EOF
}

if [[ "$NO_SCRIPTS" -eq 1 ]]; then
  {
    emit_frontmatter "" ""
    cat <<EOF

# ${NAME//-/ }

TODO: one or two lines — what this skill achieves and when it applies.

## Rules

- TODO: non-negotiable rules applied on every run.

## Actions

1. TODO: ordered, imperative steps.

## Validation

- TODO: how to verify the result succeeded.

## Read next

| file | when |
|---|---|
| \`references/topic.md\` | TODO name the situation, not the contents |
EOF
  } > "$TMP_DIR/SKILL.md"

  cat > "$TMP_DIR/references/topic.md" <<'EOF'
# TODO topic

Loaded only when the task touches this topic. Rename this file.
EOF
else
  mkdir -p "$TMP_DIR/scripts"
  WEBAPP_RES=""
  if [[ "$WEBAPP" -eq 1 ]]; then
    WEBAPP_RES="  - <SKILL_PATH>/webapp/app.json
  - <SKILL_PATH>/references/schema.md
"
  fi
  {
    emit_frontmatter "  - <SKILL_PATH>/scripts/run.sh
  - <SKILL_PATH>/references/output.md
${WEBAPP_RES}" "tools:
  - bash
"
    cat <<EOF

# ${NAME//-/ }

TODO: one or two lines — what this skill achieves and what decision its output supports.

## Inputs / Prerequisites

- TODO: required inputs, binaries, or config.

## Rules

- Never dump raw script output into context; read \`summary\` first.
- On script failure, decide recovery (retry, skip, fallback, or ask).

## Actions

1. Run: \`<SKILL_PATH>/scripts/run.sh analyze <target>\` — prints the artifact path.
2. Read the digest: \`<SKILL_PATH>/scripts/run.sh summary <artifact>\`.
3. Drill in only if a finding looks wrong: \`<SKILL_PATH>/scripts/run.sh verbose <artifact>\`.
4. Report findings with their evidence.

## Validation

- Script exited \`0\` (or \`1\` with findings backed by evidence) and printed the artifact handle.

## Read next

| file | when |
|---|---|
| \`references/output.md\` | interpreting or extending the output schema |
EOF
  } > "$TMP_DIR/SKILL.md"

  cat > "$TMP_DIR/references/output.md" <<'EOF'
# Output contract (schema 1)

Artifact written to disk; the agent normally sees only the summary projection.

```json
{ "schema": 1, "id": "kebab-id", "status": "ok | error",
  "value": 0, "unit": "TODO", "band": "ok | warning | critical | unknown",
  "evidence": "commit hash / PR # / file path backing the value" }
```

Summary projection — one line per finding, last line is the artifact handle:

```
<id>   <band>   <value> <unit>   <evidence>
<artifact>: /abs/path/to/artifact.json
```

Failure shape (`remedy` only for recognized failures):

```json
{ "status": "error", "id": "kebab-id", "reason": "one line, no stack",
  "log": "/abs/path/to/error.log", "remedy": "optional" }
```

Thresholds live in `scripts/thresholds.json`, never inline in code.
EOF

  cat > "$TMP_DIR/scripts/thresholds.json" <<'EOF'
{
  "example_metric": {
    "direction": "higher_is_worse",
    "warning": 5,
    "critical": 15
  }
}
EOF

  if [[ "$WEBAPP" -eq 1 ]]; then
    cat > "$TMP_DIR/scripts/run.sh" <<EOF
#!/usr/bin/env bash
# run.sh — Create/validate mosaic data artifacts, rebuild manifest.json, and print summary.
# Needed so artifacts always land atomically under mosaic's centralized data home.
#
# Usage:
#   run.sh analyze <item-id> <input>   validate & write item JSON + rebuild manifest.json
#   run.sh rebuild-manifest            rebuild manifest.json from items currently on disk
#   run.sh summary                     print one-line-per-item digest + manifest path
#   run.sh verbose <item-id>           print full JSON for one item
#   run.sh -h | --help
#
# Dependencies:
#   jq (required for JSON validation, manifest building, and summary)
#
# Exit codes:
#   0  success
#   1  validation / findings
#   2  could not run (bad args or missing dependency)
set -euo pipefail
SKILL_DIR="\$(cd "\$(dirname "\$(readlink -f "\${BASH_SOURCE[0]}")")/.." && pwd)"
APP_ID="$NAME"
DATA_DIR="\${MOSAIC_DATA_HOME:-\$HOME/.local/share/mosaic/data}/\$APP_ID"
ITEMS_DIR="\$DATA_DIR/items"
MANIFEST="\$DATA_DIR/manifest.json"

show_help() {
  # Print the header documentation block at the top of this script.
  sed -n '2,/^set -euo/ { /^set -euo/d; s/^# \\{0,1\\}//; p; }' "\$0"
}

need() {
  command -v "\$1" >/dev/null 2>&1 && return 0
  echo "error: required binary '\$1' is not installed or not in PATH." >&2
  printf '{"status":"error","reason":"missing required binary: %s","remedy":"install %s"}\n' "\$1" "\$1"
  exit 2
}

# Write stdin atomically to target path (temp file on same filesystem + mv).
atomic_write() {
  local dest="\$1" tmp
  mkdir -p "\$(dirname "\$dest")"
  tmp="\$(mktemp "\$(dirname "\$dest")/.tmp.XXXXXX")"
  cat > "\$tmp"
  mv "\$tmp" "\$dest"
}

# Validate slug so item filenames and mosaic URLs never break or trigger path-traversal 404s.
validate_item_id() {
  [[ "\$1" =~ ^[a-z0-9][a-z0-9_-]*\$ ]] && return 0
  echo "error: item-id must match ^[a-z0-9][a-z0-9_-]*\$: '\$1'" >&2
  exit 1
}

rebuild_manifest() {
  need jq
  mkdir -p "\$ITEMS_DIR"
  shopt -s nullglob
  local files=("\$ITEMS_DIR"/*.json)
  if [[ \${#files[@]} -eq 0 ]]; then
    jq -n '{schema: 1, datasets: []}' | atomic_write "\$MANIFEST"
  else
    jq -s '{
      schema: 1,
      datasets: map({
        id: .id,
        generated_at: (.generated_at // ""),
        schema_version: (.schema // 1),
        tier: (.tier // "hot")
      }) | sort_by(.generated_at) | reverse
    }' "\${files[@]}" | atomic_write "\$MANIFEST"
  fi
}

if [[ \$# -lt 1 ]]; then
  show_help >&2
  exit 2
fi

case "\$1" in
  -h|--help) show_help; exit 0 ;;
esac

MODE="\$1"; shift

case "\$MODE" in
  analyze)
    need jq
    ITEM_ID="\${1:-}"; [[ -n "\$ITEM_ID" ]] || { show_help >&2; exit 2; }
    validate_item_id "\$ITEM_ID"
    # TODO: compute/validate item JSON against references/schema.md ("schema": 1),
    # then pipe through: atomic_write "\$ITEMS_DIR/\${ITEM_ID}.json" && rebuild_manifest
    echo "error: analyze mode not implemented yet" >&2
    exit 2 ;;
  rebuild-manifest)
    rebuild_manifest
    echo "\$MANIFEST" ;;
  summary)
    need jq
    [[ -f "\$MANIFEST" ]] || { echo "No artifacts yet." >&2; echo "<artifact>: \$MANIFEST"; exit 0; }
    jq -r '.datasets[] | "\(.id)\t\(.tier)\t\(.generated_at)"' "\$MANIFEST"
    echo "<artifact>: \$MANIFEST" ;;
  verbose)
    need jq
    ITEM_ID="\${1:-}"; [[ -n "\$ITEM_ID" ]] || { show_help >&2; exit 2; }
    validate_item_id "\$ITEM_ID"
    ITEM_FILE="\$ITEMS_DIR/\${ITEM_ID}.json"
    [[ -f "\$ITEM_FILE" ]] || { echo "error: item not found: \$ITEM_FILE" >&2; exit 2; }
    jq . "\$ITEM_FILE" ;;
  *)
    show_help >&2
    exit 2 ;;
esac
EOF
  else
    cat > "$TMP_DIR/scripts/run.sh" <<'EOF'
#!/usr/bin/env bash
# run.sh — TODO one-line description of what this script does.
#
# Usage:
#   run.sh analyze <target>
#   run.sh summary <artifact>
#   run.sh verbose <artifact>
#   run.sh -h | --help
#
# Dependencies:
#   jq (required for summary/verbose modes)
#
# Exit codes:
#   0  success
#   1  findings / violations
#   2  could not run (bad args or missing dependency)
set -euo pipefail
SKILL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

show_help() {
  # Print the header documentation block at the top of this script.
  sed -n '2,/^set -euo/ { /^set -euo/d; s/^# \{0,1\}//; p; }' "$0"
}

need() {
  command -v "$1" >/dev/null 2>&1 && return 0
  echo "error: required binary '$1' is not installed or not in PATH." >&2
  printf '{"status":"error","reason":"missing required binary: %s","remedy":"install %s"}\n' "$1" "$1"
  exit 2
}

if [[ $# -lt 1 ]]; then
  show_help >&2
  exit 2
fi

case "$1" in
  -h|--help) show_help; exit 0 ;;
esac

MODE="$1"; shift

case "$MODE" in
  analyze)
    echo "error: not implemented" >&2; exit 2 ;;
  summary)
    need jq
    ART="${1:-}"; [[ -f "$ART" ]] || { echo "error: artifact not found: $ART" >&2; exit 2; }
    jq -r '"\(.id)\t\(.band)\t\(.value) \(.unit)\t\(.evidence)"' "$ART"
    echo "<artifact>: $ART" ;;
  verbose)
    need jq
    ART="${1:-}"; [[ -f "$ART" ]] || { echo "error: artifact not found: $ART" >&2; exit 2; }
    jq . "$ART" ;;
  *)
    show_help >&2
    exit 2 ;;
esac
EOF
  fi
  chmod +x "$TMP_DIR/scripts/run.sh"
  bash -n "$TMP_DIR/scripts/run.sh" || die "generated run.sh failed syntax check" 2
fi

if [[ "$WEBAPP" -eq 1 ]]; then
  cat >> "$TMP_DIR/SKILL.md" <<EOF

## Artifact creation (mosaic)

Artifacts are written to \`\${MOSAIC_DATA_HOME:-\$HOME/.local/share/mosaic/data}/$NAME/\` in 4 steps:

1. Produce data (deterministic via script, or agent judgment written to staging JSON).
2. Validate item ID (\`^[a-z0-9][a-z0-9_-]*\$\`) and JSON against \`references/schema.md\` (\`"schema": 1\`); write atomically to \`items/<item-id>.json\`.
3. Rebuild \`manifest.json\` **last** from files on disk in \`items/\` (drops any items deleted via browser \`DELETE\`).
4. Run \`<SKILL_PATH>/scripts/run.sh summary\` — never open raw JSON artifacts just to summarize.

Read-only modes (\`summary\`, \`verbose\`) must never write to or touch files in the data directory (preserves mosaic's freshness LED).

## Deliver

Open \`http://localhost:47500/mosaic/apps/$NAME/\` (use the \`mosaic\` skill to start the host if not running).

## Steady state (mosaic)

Once \`webapp/\` is deployed via \`do-stow.sh\`, routine invocations write data directly to
\`~/.local/share/mosaic/data/$NAME/\`; mosaic serves it immediately with no publish step.
Do not modify \`webapp/\` or script logic during routine runs unless explicitly asked.
EOF

  cat > "$TMP_DIR/references/schema.md" <<'EOF'
# Data schema

All persisted JSON under `~/.local/share/mosaic/data/<id>/` carries `"schema": 1`.

## `manifest.json`

Lightweight index loaded by the list view (never load full items upfront):

```json
{
  "schema": 1,
  "datasets": [
    {
      "id": "item-id",
      "generated_at": "YYYY-MM-DDTHH:MM:SSZ",
      "schema_version": 1,
      "tier": "hot"
    }
  ]
}
```

## Per-item file (`items/<item-id>.json`)

TODO: define fields lazily fetched by the detail view (and deletable via mosaic `DELETE`).
EOF

  mkdir -p "$TMP_DIR/webapp/static/js" "$TMP_DIR/webapp/static/css"
  cat > "$TMP_DIR/webapp/app.json" <<EOF
{
  "id": "$NAME",
  "name": "TODO Human name",
  "description": "TODO one line, shown on the mosaic dashboard tile",
  "version": "0.1.0",
  "entry": "index.html"
}
EOF
  cat > "$TMP_DIR/webapp/static/index.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>TODO</title>
<link rel="stylesheet" href="css/style.css">
</head>
<body>
<div class="wrap">
  <header>
    <a href="/mosaic/" class="home-link">← mosaic</a>
    <h1>TODO</h1>
  </header>
  <main id="app"></main>
</div>
<script src="js/app.js"></script>
</body>
</html>
EOF
  cat > "$TMP_DIR/webapp/static/js/app.js" <<'EOF'
// Always use relative data paths (no leading slash) + cache: "no-store" so mosaic
// routing works under /mosaic/apps/<id>/ and reloads never show stale/deleted data.
fetch("data/manifest.json", { cache: "no-store" })
  .then((r) => (r.ok ? r.json() : { datasets: [] }))
  .then((d) => {
    console.log(d);
  });
EOF
  cat > "$TMP_DIR/webapp/static/css/style.css" <<'EOF'
:root {
  /* Set by app intent (asked during skill creation): 100% (full-width) | 1100px (focused) */
  --page-max: 100%;
}
* { box-sizing: border-box; margin: 0; }
body { padding: 24px; font: 15px/1.55 system-ui, sans-serif; }
.wrap { width: 100%; max-width: var(--page-max); margin: 0 auto; }
header { display: flex; align-items: baseline; gap: 14px; margin-bottom: 20px; }
.home-link { font-size: 13px; text-decoration: none; }
EOF
fi

# Commit the completed skill atomically into place and clear TMP_DIR so trap cleanup skips it.
mv "$TMP_DIR" "$DEST"
TMP_DIR=""

echo "$DEST"
find "$DEST" -type f | sed "s|^$DEST/|  |" | LC_ALL=C sort

cat >&2 <<EOF

next:
  1. fill TODOs in $DEST/SKILL.md (budget: 200 lines)
  2. $SKILLS_DIR/meta/skill-manager/scripts/skill-manager.sh timeline
  3. $SKILLS_DIR/meta/skill-manager/scripts/skill-manager.sh audit $NAME
EOF
if [[ "$WEBAPP" -eq 1 ]]; then
  cat >&2 <<EOF
  4. set --page-max in webapp/static/css/style.css per app intent (100% | 1100px)
  5. write generation output directly to ~/.local/share/mosaic/data/$NAME/
  6. run do-stow.sh (auto-onboards webapp/ into ~/.local/share/mosaic/apps/$NAME)
EOF
fi
