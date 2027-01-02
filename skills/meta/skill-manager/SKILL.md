---
name: skill-manager
description: Audit active skills against the skill-anatomy-and-lifecycle contract and regenerate TIMELINE.yaml. Use when auditing skills, checking skill compliance, or updating the skill index.
version: 3.0.0
kind: meta
intent:
  - lifecycle
  - analysis
triggers:
  - "audit my skills"
  - "check skill compliance"
  - "manage skills"
  - "regenerate timeline"
guardrails:
  - Never modify a skill without showing the finding and getting user approval first.
  - Report findings from script output directly — do not re-derive checks by reading every SKILL.md.
resources:
  - <SKILL_PATH>/scripts/skill-manager.sh
  - <SKILL_PATH>/scripts/audit.py
  - <SKILL_PATH>/scripts/generate_timeline.py
tools:
  - bash
  - python3
depends_on:
  - skill-anatomy-and-lifecycle
created_at: 2026-05-30
updated_at: 2027-01-01
---

# Skill Manager

Mechanical auditing and `TIMELINE.yaml` generation live in one script so rules never drift from disk. The canonical contract is defined in `skill-anatomy-and-lifecycle`.

## Workflow

1. **Audit** all active skills, or named ones:

   ```bash
   <SKILL_PATH>/scripts/skill-manager.sh audit
   <SKILL_PATH>/scripts/skill-manager.sh audit java-generic obsidian
   ```

   Output is one line per finding: `SEV  skill  check  message`. Counts go to stderr.
   Exit codes: `0` clean · `1` errors found · `2` could not run.

2. **Regenerate or check `TIMELINE.yaml`**:

   ```bash
   <SKILL_PATH>/scripts/skill-manager.sh timeline
   <SKILL_PATH>/scripts/skill-manager.sh timeline --check
   ```

3. **Propose fixes**: Group findings by root cause, show exact edits, and get confirmation before modifying skills.

## What `audit` checks

| check | rule |
|---|---|
| `layout` | no unbucketed dirs at `skills/` root, no duplicate skill names across active buckets, no `.disabled` suffix inside `deprecated/` |
| `frontmatter` | valid YAML block, required fields present, `name == dir`, SemVer, ISO dates, `kind` in `data\|guidance\|system\|media\|meta\|debug` |
| `resources` | declared paths exist on disk; warns on legacy `./` paths |
| `scripts` | `guidance` skills have zero scripts; `.sh` scripts are executable |
| `isolation` | no hardcoded home paths or dotfiles repo paths in prose (except `dotfiles-management`), no agent primitives in `tools:` |
| `timeline` | `TIMELINE.yaml` matches `skill-manager.sh timeline --check` |
| `budget` | warns (non-blocking) if `SKILL.md` exceeds 200 lines |

Retired skills in `deprecated/` are skipped by `audit` (only checked for redundant `.disabled` suffixes).
