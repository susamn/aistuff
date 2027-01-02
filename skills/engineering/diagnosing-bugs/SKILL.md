---
name: diagnosing-bugs
description: Structured 6-phase diagnosis loop for hard bugs and performance regressions — build a tight red feedback loop, reproduce and minimize, rank falsifiable hypotheses, instrument one variable at a time, fix with regression test, and clean up. Use when asked to diagnose or debug a bug, crash, failing behavior, or slowdown.
version: 1.0.0
kind: debug
intent:
  - analysis
  - execution
triggers:
  - "diagnose this bug"
  - "debug this"
  - "why is this failing"
  - "performance regression"
  - "find the root cause"
guardrails:
  - Never hypothesize or edit production code before building a tight, red-capable feedback loop (Phase 1).
  - Redact all secrets, tokens, and auth headers as <REDACTED> in every command, log, or artifact shown; follow credential-realizer.
  - Tag all temporary debug logs with a unique prefix ([DEBUG-<id>]) and remove every one before finishing.
resources:
  - <SKILL_PATH>/scripts/hitl-loop.template.sh
tools:
  - bash
  - git
  - rg
depends_on:
  - credential-realizer
  - ai-lsp-query
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Diagnosing Bugs

Structured 6-phase loop for hard bugs and performance regressions. Skip a phase only when explicitly justified.

*(Adapted from `mattpocock/skills` — `engineering/diagnosing-bugs`.)*

## Rules

- **Redact secrets**: replace secrets/auth headers with `<REDACTED>`; pass credentials via env vars only. Quote only signal lines from captured artifacts.
- **No loop, no Phase 2**: if you catch yourself reading code to theorize before a red-capable command exists, stop.
- **One variable at a time**: every probe must test a specific falsifiable prediction.

## Actions

### Phase 1 — Build a tight feedback loop (most important)

Construct a pass/fail command that goes **red on this exact bug**, trying in order:
1. Failing test at the seam that reaches the bug (unit, integration, e2e).
2. `curl`/HTTP script against a dev server.
3. CLI invocation with fixture input diffed against expected output.
4. Headless browser script asserting DOM/console/network.
5. Replay a captured trace/payload/event log in isolation.
6. Throwaway minimal harness exercising the bug path directly.
7. Property/fuzz loop (1000+ inputs) for intermittent wrong output.
8. Bisection harness (`git bisect run`) for regressions between known states.
9. Differential loop (old vs new version or two configs).
10. Human-in-the-loop script (last resort): copy `<SKILL_PATH>/scripts/hitl-loop.template.sh`.

- **Tighten**: make it fast (seconds, not minutes), sharp (assert exact symptom), and deterministic (pin time/RNG/filesystem/network).
- **Flaky bugs**: boost repro rate (100× loop, parallel stress, tighter timing) until debuggable.
- **Blocked**: if you genuinely cannot build a loop, stop, list what you tried, and ask the user for environment access, a redacted artifact (HAR/log/core dump), or temporary instrumentation permission.
- **Done when** one command has run at least once (redacted output shown) and is: red-capable, deterministic, fast, and agent-runnable.

### Phase 2 — Reproduce & minimize

- Run the loop and confirm it reproduces the **user's exact symptom** (not a nearby error) reliably.
- **Minimize**: cut inputs, callers, config, and steps one at a time, re-running after each cut, until removing any remaining piece makes the loop go green.

### Phase 3 — Hypothesize

- List **3–5 ranked, falsifiable hypotheses** before testing any (avoids anchoring on the first idea).
- Format: *"If `<X>` is the cause, then `<changing Y>` makes the bug disappear / `<changing Z>` makes it worse."*
- Show the ranked list to the user (domain knowledge often re-ranks instantly); do not block if user is AFK.

### Phase 4 — Instrument

- Map each probe to a Phase 3 prediction; change one variable at a time.
- Prefer: (1) debugger/REPL breakpoint, (2) targeted boundary logs tagged `[DEBUG-<id>]` (never log-everything-and-grep). Use `ai-lsp-query` when tracing callers/references across a codebase.
- **Performance regressions**: measure first (timing harness, profiler, query plan), then bisect — don't guess with logs.

### Phase 5 — Fix & regression test

- Write the regression test **before** the fix at a **real seam** (exercises the real call-site bug pattern — not a shallow mock). If no clean seam exists, flag that architectural gap explicitly.
- Flow: turn minimized repro into failing test → watch it fail → apply fix → watch it pass → re-run the original (un-minimized) Phase 1 loop.

### Phase 6 — Cleanup

- Remove all `[DEBUG-<id>]` logs (`rg '\[DEBUG-'`) and delete throwaway prototypes.
- State the confirmed root-cause hypothesis in the commit/PR message.

## Validation

- [ ] Original Phase 1 feedback loop is green.
- [ ] Regression test passes at a real seam (or missing seam is explicitly noted).
- [ ] Zero `[DEBUG-...]` logs or throwaway files remain in the workspace.
- [ ] No secrets leaked in commands, outputs, or logs.
