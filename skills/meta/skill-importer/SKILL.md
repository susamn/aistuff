---
name: skill-importer
description: Import external skills from Git repositories, local directories, or web URLs into the local skills library, adapting them to the canonical contract and auditing them. Use when importing a skill, bringing in an external skill, or adding a skill from GitHub.
version: 2.0.0
kind: meta
intent:
  - lifecycle
  - generation
triggers:
  - "import a skill"
  - "import skill from"
  - "bring in skill"
  - "add skill from github"
guardrails:
  - Always read skill-anatomy-and-lifecycle and skill-creator/references/house-conventions.md before inspecting the candidate skill.
  - Present overlap, bucket/kind classification, and conflicts to the user before writing any skill files.
  - Require user confirmation before saving the adapted skill into a bucket.
  - Always regenerate TIMELINE.yaml and pass skill-manager audit before finishing.
resources:
  - <SKILL_PATH>/scripts/fetch.sh
  - <SKILL_PATH>/references/adaptation-rules.md
  - <SKILL_PATH>/references/cross-skill-matrix.md
  - <SKILL_PATH>/prompts/import-skill.md
tools:
  - bash
  - git
  - curl
depends_on:
  - skill-anatomy-and-lifecycle
  - skill-creator
  - skill-manager
created_at: 2026-07-31
updated_at: 2027-01-02
---

# Skill Importer

Import external skills from Git repos, local folders, or URLs into the local bucketed skill library with full contract compliance.

## Rules

- Defer all frontmatter, body section, and lifecycle rules to `skill-anatomy-and-lifecycle`.
- Keep `SKILL.md` <=200 lines by moving whole sections into `references/<topic>.md` **without dropping any original logic**.
- Never copy hardcoded home or dotfiles paths into an imported skill.

## Actions

1. **Load house baseline**
   - Read `skill-anatomy-and-lifecycle`, `skill-creator/references/house-conventions.md`, and `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml`.
2. **Fetch & inspect candidate**
   - Run `<SKILL_PATH>/scripts/fetch.sh <source> [subpath]` to stage the candidate in `/tmp`.
   - Read the staged `SKILL.md`, scripts, references, and any `webapp/app.json`.
3. **Evaluate against local ecosystem**
   - **Overlap**: check `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml` for duplicate or overlapping skills.
   - **Bucket & kind**: pick target bucket (`engineering`, `productivity`, `meta`, `misc`, `personal`, or `in-progress`) and `kind` (`data`, `guidance`, `system`, `media`, `meta`, or `debug`).
   - **Data-app check**: decide whether a Mosaic `webapp/` tile fits (`skill-creator/references/data-app-skills.md`).
   - **Adaptations needed**: list frontmatter gaps, >200-line splits, path/env replacements, binary checks, and script-contract fixes (`references/adaptation-rules.md`).
4. **Confirm with user**
   - Present overlap, proposed bucket + `kind`, required adaptations, and uniqueness summary.
   - Ask clarifying questions and wait for approval before saving.
5. **Adapt, index, and audit**
   - Save the adapted skill into `<category>/<skill-name>/` following `references/adaptation-rules.md`.
   - Run `skill-manager.sh timeline` and `skill-manager.sh audit <skill-name>`; fix all reported errors.
   - Hand off deployment/commit steps to `dotfiles-management`.
6. **Suggest cross-skill links**
   - Scan `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml` using `references/cross-skill-matrix.md` and propose optional integrations.

## Validation

- `skill-manager.sh audit <skill-name>` exits `0` (0 errors).
- `skill-manager.sh timeline --check` exits `0`.

## Read next

| file | when |
|---|---|
| `references/adaptation-rules.md` | converting frontmatter, paths, budgets, scripts, or mosaic tiles |
| `references/cross-skill-matrix.md` | proposing integrations with existing skills |
| `prompts/import-skill.md` | example prompts for importing from git/local/URL |
