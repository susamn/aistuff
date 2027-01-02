# Script contract

Rules for any skill that includes `scripts/`. Keep determinable work in code and raw data out of agent context.

## Documentation & dependencies

- **Top header doc**: every script starts with a comment block stating what it does, usage/modes, exit codes, and **required binaries**.
- **`-h` / `--help`**: always prints the full header documentation and exits `0`.
- **Upfront binary checks**: declare binaries in frontmatter `tools:` and verify each with `command -v` before doing work. Never fail mid-run with raw `command not found` — print a clear message naming the missing binary (and structured JSON on `stdout` for agent scripts) and exit `2`.

## Streams & exit codes

| channel | rule |
|---|---|
| `stdout` | **Data only** (summary projection or artifact path). Machine-parseable, no prose. |
| `stderr` | Diagnostics, progress (`pv`), warnings. Never parsed. |
| exit code | `0` ok · `1` findings/violations · `2` could not run |

## Entrypoint & TTY-aware mode

- One entrypoint with subcommands (`run.sh analyze | summary | verbose`), not many single-purpose scripts.
- Resolve skill path from the script's real location (skills are symlinked):
  ```bash
  SKILL_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
  ```
- **Dual mode (agent-safe + human-friendly)**:
  - Flag/arg passed → run non-interactively, `stdout` = data only.
  - Missing arg + TTY (`[[ -t 0 ]]`) → prompt via `fzf` if installed.
  - Missing arg + no TTY (agent) → exit `2` with usage; never hang on prompts.

## Preferred CLI tools

Ask/use these when they fit; guard with `command -v` and TTY checks so scripts degrade cleanly:

| tool | use for | fallback / rule |
|---|---|---|
| `fzf` | interactive picking when no arg passed | TTY only (`[[ -t 0 ]]`); skip when flags are passed |
| `pv` | progress bar for long streams/copies | write progress to `stderr`; fall back to `cat` if missing or non-TTY |
| `jq` | all JSON parsing and formatting | never parse JSON with `sed`/`awk` |
| `rg` | recursive text search | faster than `grep -r` |
| `fd` | fast file discovery | cleaner than `find` |
| `bat` | syntax-highlighted human preview | TTY only; fall back to `cat` when piped |

## Summary projection + handle

Never dump raw artifacts into context. Ship a `summary` mode that prints:
1. One compact line per finding with evidence (commit, PR, file path, or row ID). Truncate if >30 lines and state how many were omitted.
2. The full artifact path on the last line so the agent can drill down if needed.

```
<id>   <band>   <value> <unit>   <evidence>
<artifact>: /abs/path/to/artifact.json
```

## Chaining & tunables

- Pass intermediate data between scripts via versioned files on disk (`"schema": 1`), not through the agent.
- Store thresholds/weights/limits in a data file beside the script (e.g. `thresholds.json`), never hardcoded in logic.
- Skip artifact/threshold scaffolding for simple one-off scripts.

## Structured failures

Never print raw stack traces to `stdout`. Write details to a log file and emit one JSON line:

```json
{"status":"error","id":"<step>","reason":"one line","log":"/path/to.log","remedy":"optional"}
```

- Add `remedy` only for known failures (missing binary, unauthenticated CLI, missing config). Never guess on unexpected errors.
- Partial failure ≠ abort: return succeeded items plus one error entry per failure.
- Scripts report failures; the **agent** decides whether to retry, skip, fall back, or ask.
