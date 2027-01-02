---
name: handoff
description: Compact the current conversation into a dated handoff document in /tmp so a fresh agent session can resume cleanly without duplicating existing artifacts. Use when handing off work to a new session or compacting long context.
version: 1.0.0
kind: guidance
intent:
  - preparation
triggers:
  - "write a handoff"
  - "create handoff doc"
  - "hand this off to a new session"
  - "prepare session handoff"
guardrails:
  - Always save the handoff file under $TMPDIR (or /tmp) — never pollute the user's workspace or git repo.
  - Redact all secrets, API keys, tokens, passwords, and PII; follow credential-realizer.
  - Reference existing artifacts (commits, diffs, PRs, specs, plans, file paths) by path or URL instead of duplicating their contents.
depends_on:
  - credential-realizer
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Handoff

Summarize the current conversation into a self-contained handoff document so a fresh agent can pick up immediately with zero stale assumptions.

*(Adapted from `mattpocock/skills` — `productivity/handoff`.)*

## Rules

- **Write outside the repo**: save to `${TMPDIR:-/tmp}/handoff-<topic>-<YYYYMMDD-HHMM>.md`.
- **Timestamp & verify warning**: open with the exact date/time written and instruct the next agent that every claim was true at that time and may have moved on — verify branches, PRs, files, and git status before acting.
- **No duplication**: point to commits, branches, file paths, PRs, and specs instead of copying them inline.
- **Redact secrets**: strip API keys, tokens, passwords, and PII (`<REDACTED>`).

## Actions

1. **Focus scope**: if the user specifies what the next session is for, tailor the handoff to that focus; otherwise cover current state, completed work, open decisions, and next steps.
2. **Draft the handoff** with these sections:
   - Timestamp + staleness verification note
   - Goal & current state (paths, branch, latest commits, uncommitted files)
   - Key decisions already settled (so the next agent doesn't re-ask)
   - Open items & exact next step
   - **Suggested skills**: name the skills the next agent should load (check `{{AGENT_SKILLS_PATH}}/TIMELINE.yaml`)
3. **Save & print path**: write the file under `${TMPDIR:-/tmp}/` and return its clickable path to the user.

## Validation

- File lives under `${TMPDIR:-/tmp}/` (not inside the repo).
- Starts with date/time + verification warning, lists suggested skills, contains zero secrets, and references artifacts by path/URL instead of duplicating them.
