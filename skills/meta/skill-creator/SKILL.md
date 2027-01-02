---
name: skill-creator
description: Create and scaffold agent skills following the canonical template and house conventions. Use when creating a new skill or restructuring an existing skill.
version: 3.1.0
kind: meta
intent:
  - generation
  - lifecycle
triggers:
  - "create a new skill"
  - "add a skill"
  - "scaffold a skill"
config_dir: ~/.config/skill-config/skill-creator
guardrails:
  - Follow skill-anatomy-and-lifecycle as the single template for frontmatter and body sections.
  - Pick category and kind before writing. Guidance skills get zero scripts.
  - Write clean, imperative instructions with minimal narrative.
  - Keep determinable work in scripts and judgment in the agent. Never dump raw data into context.
  - Update prompts/ whenever a skill's behavior changes.
resources:
  - <SKILL_PATH>/scripts/scaffold.sh
  - <SKILL_PATH>/references/house-conventions.md
  - <SKILL_PATH>/references/script-contract.md
  - <SKILL_PATH>/references/guidance-skills.md
  - <SKILL_PATH>/references/data-app-skills.md
  - <SKILL_PATH>/references/webapp-list-view.md
  - <SKILL_PATH>/references/webapp-card-board.md
  - <SKILL_PATH>/prompts/create-data-app-skill.md
  - <SKILL_PATH>/prompts/migrate-to-data-app-skill.md
tools:
  - bash
depends_on:
  - skill-anatomy-and-lifecycle
  - skill-manager
created_at: 2026-05-30
updated_at: 2027-01-02
---

# Skill Creator

Create skills that are concise, structured, and auditable. Read `skill-anatomy-and-lifecycle` and `references/house-conventions.md` before writing.
Optional config: `~/.config/skill-config/skill-creator/skill.properties` (`default_author`, `auto_stow_after_creation`).

## Rules

- **Guidance vs scripted**:
  - If you cannot name the concrete runtime input a script would read, it is `guidance`.
  - Adding scripts to a `guidance` skill produces rigid output that fails in situations the author did not foresee.
  - Put total/deterministic work (parsing, counting, diffing, schema checks) in scripts; keep judgment (relevance, ranking, failure recovery) in the agent.
- **Writing style**:
  - Write short, imperative instructions — minimal narrative, bullets over paragraphs.
  - Every skill must follow the canonical sections from `skill-anatomy-and-lifecycle`:
    - Goal (what it achieves + when it applies)
    - `## Inputs / Prerequisites` (if any)
    - `## Rules` (non-negotiable rules)
    - `## Actions` (ordered steps)
    - `## Validation` (how to confirm success)
    - `## Read next` (routing table when `references/` or `prompts/` exist)
- **Script granularity**:
  - Prefer one entrypoint with modes (`run.sh analyze | summary | verbose`) over many single-purpose scripts — fewer contracts to drift.
  - Don't build infrastructure for a one-off task; a simple script needs no threshold file or artifact schema.
  - Don't overengineer — add structure only when a second caller or repeat run demands it.
- **Budgets**:
  - Target 100–150 lines for `SKILL.md`; **200 lines is the hard ceiling**.
  - Do not contort or compress prose just to save a few lines.
  - Past 200 lines, extract whole topics verbatim into `references/<topic>.md` and link them in `## Read next`.
- **Pause vs retire**:
  - Pause temporarily: suffix `<name>.disabled` inside its active bucket.
  - Retire permanently: move to `deprecated/` (no `.disabled` suffix).

## Actions

1. **Classify**
   - Pick bucket: `engineering`, `productivity`, `meta`, `misc`, `personal`, or `in-progress`.
   - Pick `kind`: `data`, `guidance`, `system`, `media`, `meta`, or `debug`.
   - State both choices and reasoning to the user before scaffolding.
2. **Scope**
   - Gather concrete usage examples and trigger phrases.
   - For scripted skills, name the exact runtime input and the decision its output supports.
   - Ask whether a live mosaic dashboard is needed (`references/data-app-skills.md`).
3. **Scaffold**
   - Run:
     ```bash
     <SKILL_PATH>/scripts/scaffold.sh <name> --category <bucket> --kind <kind> [--no-scripts] [--webapp]
     ```
4. **Write**
   - Fill `SKILL.md` using the canonical sections from `skill-anatomy-and-lifecycle`.
   - Reference local files with `<SKILL_PATH>/...`; never hardcode home or dotfiles paths.
   - List `scripts/` and `references/` entries under frontmatter `resources:`.
5. **Prompts**
   - Add `<SKILL_PATH>/prompts/<topic>.md` when usage has multiple shapes or a reusable template; skip if `triggers:` already covers everything.
6. **Index & audit**
   - Regenerate `TIMELINE.yaml` and audit via `skill-manager`:
     ```bash
     <SKILL_MANAGER_PATH>/scripts/skill-manager.sh timeline
     <SKILL_MANAGER_PATH>/scripts/skill-manager.sh audit <name>
     ```
   - Fix all audit errors before deploying or committing (see `dotfiles-management` for stow and git steps).

## Validation

- `skill-manager.sh audit <name>` exits `0` (0 errors).
- `skill-manager.sh timeline --check` exits `0`.
- `SKILL.md` is <=200 lines and includes Goal, `## Rules`, `## Actions`, and `## Validation`.

## What NOT to include

- `README.md`, `CHANGELOG.md`, or human-facing installation guides.
- Narrative essays or explanations a competent agent already knows.
- `config_dir` or config boilerplate when a skill has no persistent state.
- Hardcoded `/home/<user>/` or dotfiles repo paths.
- Agent-specific tool names (`write_to_file`, `read_file`) in `tools:` — list binaries only.

## Read next

| file | when |
|---|---|
| `skill-anatomy-and-lifecycle` | **always** — canonical frontmatter, body sections, buckets, config protocol |
| `references/house-conventions.md` | **always** — env vars, tools, working style |
| `references/script-contract.md` | any skill with `scripts/` |
| `references/guidance-skills.md` | `guidance` skills or splitting >200-line skills |
| `references/data-app-skills.md` | live mosaic dashboard tile |
| `references/webapp-list-view.md` | manifest-driven list webapp |
| `references/webapp-card-board.md` | single-page card-board webapp |
| `prompts/create-data-app-skill.md` | starting a new data-app skill |
| `prompts/migrate-to-data-app-skill.md` | porting an existing skill to mosaic |
