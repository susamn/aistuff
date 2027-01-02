---
name: skill-anatomy-and-lifecycle
description: Reference template for the shape of a skill — directory layout, full frontmatter schema, required fields, and what changes per kind. Use when scaffolding a skill by hand, checking whether one is shaped correctly, or asking "what does a skill look like."
version: 1.1.0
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
updated_at: 2027-01-01
---

# Skill anatomy

The canonical reference for every skill. Read it to know what a correct skill looks like. All meta-skills (`skill-creator`, `skill-importer`, `skill-manager`) defer to this contract.

## Skill template

```yaml
---
name: skill-name                                # REQUIRED — must equal the directory name
description: What it does. Use when [trigger].  # REQUIRED — primary trigger
version: 1.0.0                                  # REQUIRED — SemVer
kind: data | guidance | system | media | meta | debug  # REQUIRED
intent: execution                               # REQUIRED — scalar or list of verbs (e.g. code-review, planning, analysis, lifecycle, generation)
triggers:                                       # REQUIRED — natural-language activations
  - "phrase a user would actually say"
created_at: YYYY-MM-DD                          # REQUIRED — ISO 8601
updated_at: YYYY-MM-DD                          # REQUIRED — bump on every substantive edit

# ---- optional below this line ----
config_dir: ~/.config/skill-config/skill-name   # ONLY if real persistent state
guardrails:
  - Do not X
resources:
  - <SKILL_PATH>/scripts/run.sh                 # skill-local scripts
  - <SKILL_PATH>/references/                    # skill-local references folder (or specific files)
  - $TOOLS_PATH/tool-name                       # global workspace utility if needed
tools:
  - bash
  - git
  - python3
depends_on:
  - other-skill-name
onchange:
  - "Bump version and updated_at in SKILL.md"
  - "Regenerate TIMELINE.yaml via generate_timeline.py (or do-stow.sh) — never edit TIMELINE.yaml by hand"
markforreview:
  - "Optional note flagging an unresolved issue for review"
---

Then the rest of SKILL.md is structured markdown.
```

## Directory layout

```
skills/<category>/<skill-name>/
├── SKILL.md            # required — router: what to do, when, what to read next
├── scripts/            # non-guidance skills only — executable, one entrypoint w/ modes
├── references/         # detail moved out of SKILL.md, loaded on demand
├── prompts/            # optional — example prompts, one per usage scenario
├── fixtures/           # optional — sample data for testing the skill itself
├── webapp/             # optional — only if mosaic data-app
└── evals/              # optional — skill-specific evaluation scripts
```

`<category>` is one of:
- `engineering/` — daily code work
- `productivity/` — daily non-code workflow tools
- `meta/` — creating, importing, auditing, and managing skills
- `misc/` — kept around, rarely used, not promoted
- `personal/` — tied to personal setup, not promoted
- `in-progress/` — drafts (deployed so they can be tested)
- `deprecated/` — retired (never deployed; no `.disabled` suffix needed)

To temporarily pause a skill in an active category without retiring it, suffix its folder with `.disabled`.

## Runtime isolation rule

Once deployed, agents read skills from `{{AGENT_SKILLS_PATH}}/<skill-name>/` and the index from `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml`. Skills must never rely on dotfiles repo paths at runtime — use `<SKILL_PATH>` for skill-local files and env vars (`$TOOLS_PATH`, `$SCRIPTS_PATH`, etc.) for global utilities.

## Budget

SKILL.md itself: ~100–150 lines typical, **200 is the hard ceiling**. Past that,
move a whole topic to `references/<topic>.md` rather than trimming sentences to
win lines.

## Shape by kind

See table to determine the skill kind when authoring a new skill or auditing an existing one. The `test` column describes how to verify that a skill is shaped correctly for its kind.

| kind | test |
|---|---|
| `guidance` | Judgment only, nothing to compute. SKILL.md + `references/`. **Zero scripts.** |
| `system` | Deals with system-level operations (Linux, Windows, macOS). May execute scripts. |
| `debug` | Used to debug a system or codebase. Executes scripts or interacts with external tools via terminal/IDE. |
| `media` | Handles media tasks (photos, music, videos). Programmatic execution may require tools like `ffmpeg`. |
| `meta` | Works on skills themselves (create, import, modify, audit, document, evaluate). Scripts optional. |
| `data` | Analyzes or transforms data/information. Executes scripts and keeps raw data out of context via summary projections. |

# Skill lifecycle

## Versioning

- Patch — wording, typos, clarifications
- Minor — new capability, new reference, new script
- Major — contract change: renamed script, changed output shape

## Lifecycle management

Here are the rules a skill must follow to be considered well-formed and maintainable:

- `kind` is the domain/shape of the skill; `intent` is the verb.
- `TIMELINE.yaml` is auto-generated from `SKILL.md` frontmatter + bucket folder. Never edit it by hand.
- Determinable work out of inference, raw data out of context.
- If a skill processes data with scripts, write intermediate data to disk and expose only a compact summary projection + artifact path to the agent.
- `config_dir` is optional. Declare it only when a skill genuinely needs persistent state (data outliving a run, user-tuned behavior, avoiding repeat work). When declared, follow this config protocol:
  - **Location** — `~/.config/skill-config/<skill-name>/skill.properties`
  - **Format** — `key=value`, one per line, each with a comment explaining its use
  - **Initialization** — Create directory and file on first run if absent, telling the user what is created and why
  - **Loading** — Read on activation and report which properties were loaded
  - **Writing** — Request **explicit user approval first**, with the reason and consuming script, before adding or changing a property.
- Script contract (when a skill has `scripts/`):
  - Resolves own location, doesn't assume `cwd` (skills are symlinked):
    `SKILL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"`
  - Declares external binaries in frontmatter `tools:`; checks + exits `2` if missing.
  - Prefer one entrypoint with modes over multiple single-purpose scripts.
  - Streams protocol:
    - **stdout**: Data only (projection or artifact path), machine-parseable
    - **stderr**: Diagnostics/progress, never parsed
    - **exit code**: `0` success · `1` violations/findings · `2` could not run
  - Failure notification protocol:
    - Never crash with a raw stack trace on stdout — emit structured JSON:
      `{"status":"error","id":"...","reason":"one line","log":"/path/to.log","remedy":"optional"}`
    - `remedy` only for recognized failures (missing binary, no auth, etc.); never guess on unexpected errors.
    - Partial failure ≠ abort: return what succeeded + error entry for what didn't.
    - The script reports failure; the **agent** decides what to do (retry/skip/fallback/ask).




