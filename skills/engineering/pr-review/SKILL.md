---
name: pr-review
description: Review a GitHub pull request chunk-by-chunk with inference-driven findings (security, correctness, performance, etc.), persisted per review and browsable as a full-width two-pane diff viewer on mosaic. Use when asked to review a PR, generate a PR review, or check past PR review findings.
version: 3.2.0
kind: data
intent: code-review
triggers:
  - "review this PR"
  - "review pull request"
  - "review <github-url>"
  - "pr review for <url>"
  - "next chunk"
  - "set verdict for <review>"
guardrails:
  - Do not post, comment, or push the review anywhere — findings are persisted locally only on mosaic.
  - Do not reproduce secrets, tokens, or credentials found in a diff inside a finding comment — note presence only.
  - Anchor every finding to an exact side (LEFT|RIGHT) and line number — never a loose range or description.
  - Read-only against the reviewed repo/PR — never push, comment, or merge on GitHub.
resources:
  - <SKILL_PATH>/scripts/run.sh
  - <SKILL_PATH>/webapp/app.json
  - <SKILL_PATH>/references/schema.md
  - <SKILL_PATH>/references/review-criteria.md
tools:
  - bash
  - jq
  - gh
  - awk
created_at: 2026-05-30
updated_at: 2027-01-02
---

# PR Review

Review a GitHub PR chunk-by-chunk and browse findings on a full-width two-pane diff viewer on mosaic. `scripts/run.sh` owns deterministic fetching, chunking, validation, and persistence; the agent owns diff judgment and findings.

## Inputs / Prerequisites

- A GitHub PR URL (`https://github.com/<owner>/<repo>/pull/<number>`) and optional story/ticket file (`-s <story_file>`).
- Offline/fixture testing (when `gh` is unavailable or unauthenticated): pass `--pr-json <SKILL_PATH>/fixtures/sample-pr.json --diff <SKILL_PATH>/fixtures/sample.diff`.

## Rules

- Read `references/review-criteria.md` (two-axis Spec vs Standards pass, 9 categories, 12 Fowler smells baseline, `must-fix` / `should-fix` / `suggestion`) and `references/schema.md` (`"schema": 1`, line anchoring) before authoring findings.
- Anchor findings accurately by reading `@@ -a,b +c,d @@` hunk headers (`side: RIGHT` for added/context lines; `side: LEFT` for removed lines).
- Never read raw persisted JSON just to summarize reviews — always run `<SKILL_PATH>/scripts/run.sh summary [review_id]`.
- Chunking is file-atomic (`MAX_CHUNK_SIZE`, default 100KB checked between files) so diff rendering never splits a file across pages.
- Re-fetching the same PR replaces prior chunks for that PR.

## Actions

1. **Fetch & chunk**
   ```bash
   <SKILL_PATH>/scripts/run.sh fetch <PR_URL> [-s <story_file>]
   ```
   Prints `review_id`, `scratch_dir` (`chunk_N.diff`), `chunks`, and `meta` path. Writes diff-only chunk stubs immediately so pages are browsable while review is in progress.
2. **Review each chunk `N`**
   - Read `<scratch_dir>/chunk_N.diff`.
   - Write findings JSON per `references/schema.md` (§ Agent-authored findings file) to a temp file.
   - Validate & persist:
     ```bash
     <SKILL_PATH>/scripts/run.sh persist-chunk <review_id> <N> <findings_file>
     ```
3. **Set verdict** (once every chunk is reviewed)
   ```bash
   <SKILL_PATH>/scripts/run.sh set-verdict <review_id> <APPROVE|REQUEST_CHANGES|NEEDS_DISCUSSION>
   ```
4. **Summarize**
   ```bash
   <SKILL_PATH>/scripts/run.sh summary [review_id]
   ```

## Artifact creation (mosaic)

- Writes atomically under `${MOSAIC_DATA_HOME:-$HOME/.local/share/mosaic/data}/pr-review/`:
  - `<review_id>/meta.json` + `<review_id>/chunk_<n>.json` (lazily fetched one chunk per page).
  - `manifest.json` rebuilt **last** from surviving `<review_id>/meta.json` dirs (automatically prunes reviews deleted via browser `DELETE`).
- Read-only `summary` never writes to or touches files in the data directory.

## Deliver

Open `http://localhost:47500/mosaic/apps/pr-review/` (use the `mosaic` skill to start the host if not running).

## Validation

- Every chunk persisted (`chunks_reviewed == chunk_count`) and `set-verdict` exited `0`.
- `<SKILL_PATH>/scripts/run.sh summary <review_id>` prints findings with exact `file:line (side)` evidence + `<artifact>:` handle.

## Steady state (mosaic)

Once `webapp/` is deployed via `do-stow.sh`, routine invocations (`fetch`, `persist-chunk`, `set-verdict`, `summary`) write data only to `~/.local/share/mosaic/data/pr-review/`; mosaic serves it immediately with no publish step. Do not modify `webapp/` or `scripts/run.sh` logic during routine reviews unless explicitly asked.

## Read next

| file | when |
|---|---|
| `references/review-criteria.md` | applying the 9 review categories and severity levels |
| `references/schema.md` | line anchoring and JSON schemas (`manifest.json`, `meta.json`, `chunk_N.json`, findings input) |
