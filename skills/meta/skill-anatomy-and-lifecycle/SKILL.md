---
name: skill-anatomy-and-lifecycle
description: Canonical template for every skill — frontmatter schema, required body sections, directory layout, kind rules, and lifecycle standards. Use when creating, scaffolding, or checking a skill's shape.
version: 1.2.0
kind: meta
intent:
  - lifecycle
triggers:
  - "skill template"
  - "skill anatomy"
  - "skill lifecycle"
  - "what does a skill look like"
  - "SKILL.md schema"
created_at: 2026-08-01
updated_at: 2027-01-02
---

# Skill Anatomy & Lifecycle

Canonical contract for every skill. All meta-skills (`skill-creator`, `skill-importer`, `skill-manager`) defer here.

## Canonical `SKILL.md` template

Write **clear, imperative instructions with minimal narrative** (bullets and tables over paragraphs). Follow these sections in order:

```markdown
---
name: skill-name                                # REQUIRED — must equal directory name
description: What it does. Use when [trigger].  # REQUIRED — primary trigger
version: 1.0.0                                  # REQUIRED — SemVer
kind: data | guidance | system | media | meta | debug  # REQUIRED
intent: execution                               # REQUIRED — scalar or list of verbs
triggers:                                       # REQUIRED — natural phrases a user says
  - "phrase a user would actually say"
created_at: YYYY-MM-DD                          # REQUIRED — ISO 8601
updated_at: YYYY-MM-DD                          # REQUIRED — bump on every substantive edit

# ---- optional ----
config_dir: ~/.config/skill-config/skill-name   # ONLY if real persistent state
guardrails:
  - Do not X
resources:
  - <SKILL_PATH>/scripts/run.sh                 # skill-local scripts
  - <SKILL_PATH>/references/                    # skill-local references (folder or files)
  - $TOOLS_PATH/tool-name                       # global workspace utility if needed
tools:
  - bash
depends_on:
  - other-skill-name
onchange:
  - "Bump version and updated_at in SKILL.md"
  - "Regenerate TIMELINE.yaml via skill-manager.sh timeline (never edit by hand)"
markforreview:
  - "Optional note flagging an unresolved issue"
---

# <Skill Name>

One or two lines: what this skill achieves and when it applies.

## Inputs / Prerequisites        <!-- optional: omit if none -->
- Required inputs, tools, or config loaded on activation.

## Rules
- Non-negotiable rules applied on every run (keep few and absolute).

## Actions
1. Ordered, imperative steps to achieve the goal.
2. Reference scripts as `<SKILL_PATH>/scripts/<script>`.

## Validation
- How to verify the result succeeded (exit codes, checks, required evidence).

## Read next                     <!-- optional: include whenever references/ or prompts/ exist -->
| file | when |
|---|---|
| `references/<topic>.md` | situation when the agent should load this file |
```

## Directory layout

```
skills/<category>/<skill-name>/
├── SKILL.md            # required — lean router (100–150 lines typical, 200 hard ceiling)
├── scripts/            # non-guidance skills only — one entrypoint with modes
├── references/         # detail extracted from SKILL.md, loaded on demand
├── prompts/            # optional — example prompts per distinct usage shape
├── fixtures/           # optional — sample test data
├── webapp/             # optional — mosaic data-app tile
└── evals/              # optional — skill evaluation scripts
```

`<category>` buckets:
- `engineering/` — daily code work
- `productivity/` — daily non-code workflow tools
- `meta/` — creating, importing, auditing, and managing skills
- `misc/` — kept around, rarely used, not promoted
- `personal/` — personal setup, not promoted
- `in-progress/` — drafts (deployed so they can be tested)
- `deprecated/` — retired (never deployed; no `.disabled` suffix)

Pause an active skill temporarily by suffixing `<name>.disabled` inside its active bucket.

## Shape by `kind`

| kind | rule |
|---|---|
| `guidance` | Judgment only; no concrete runtime input to compute. **Zero scripts.** `SKILL.md` + `references/`. |
| `system` | OS/tooling/system operations. Scripts allowed. |
| `debug` | Debugging a system or codebase via scripts/terminal/IDE. |
| `media` | Audio/video/image tasks (may require tools like `ffmpeg`). |
| `meta` | Operates on skills (create, import, audit, document). Scripts optional. |
| `data` | Analyzes/transforms data via scripts; exposes summary projection + artifact handle. |

## Lifecycle rules

- **Runtime isolation**: deployed skills live at `{{AGENT_SKILLS_PATH}}/<skill-name>/` and index at `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml`. Never rely on dotfiles repo paths at runtime — use `<SKILL_PATH>` or env vars (`$TOOLS_PATH`, `$SCRIPTS_PATH`).
- **Index**: `TIMELINE.yaml` is auto-generated from `SKILL.md` frontmatter + bucket folder. Never edit it by hand.
- **Versioning**: Patch (wording/typos) · Minor (new capability/reference/script) · Major (contract/output break). Always bump `updated_at`.
- **Budget**: keep `SKILL.md` <=200 lines; extract whole topics to `references/<topic>.md` rather than squeezing prose.
- **Config protocol** (only when `config_dir` is declared):
  - File: `~/.config/skill-config/<skill-name>/skill.properties` (`key=value` with comments).
  - First run: create if absent and tell the user what was created and why.
  - Activation: read and report loaded properties.
  - Writes: require **explicit user approval first** (state reason + consuming script).
- **Script rules** (when `scripts/` exists):
  - Resolve own path via `SKILL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"`.
  - Declare external binaries in `tools:`; check upfront and exit `2` if missing.
  - One entrypoint with modes; `stdout` = data only, `stderr` = diagnostics, exit `0` ok / `1` findings / `2` cannot run.
  - Emit structured JSON on error (`{"status":"error","id":"...","reason":"...","log":"...","remedy":"optional"}`); partial failure returns partial results; agent decides recovery.
