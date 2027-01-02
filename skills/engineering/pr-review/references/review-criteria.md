# Review criteria

What to look for in each chunk. Act as a senior engineer; be precise and concise, no filler. Every finding anchors to one physical line (`side: "RIGHT"` + new-file line for added/context lines; `side: "LEFT"` + old-file line for removed lines — see `references/schema.md`). Read `@@ -a,b +c,d @@` headers to count lines accurately. Skip anything linters/formatters already enforce, and never manufacture filler findings.

## Two-axis pass (keep Spec and Standards separate)

Review every chunk along two distinct axes so style polish never masks missing requirements (and vice versa):

- **Spec axis** (when `-s <story_file>` or PR description/issue is present): report (a) missing or partial requirements, (b) unasked-for behavior (scope creep), and (c) implementations that look wrong against the spec. Quote the spec line in the comment (file under `correctness`).
- **Standards axis**: check the repo's documented standards first (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, etc. — documented repo rules always override baseline heuristics), then check the 9 categories and Fowler smell baseline below.

## The 9 categories

### correctness
Does the change match the story/ticket intent? Edge cases, off-by-one
errors, missing null/empty checks, unhandled error/exception paths.

### code-quality
Naming clarity, single-responsibility and DRY violations, unnecessary
complexity, dead or commented-out code, magic numbers/strings that should be
constants.

### security
Injection risks (SQL, command, path traversal), hardcoded secrets/tokens/
credentials, unsafe deserialization, insecure defaults, missing auth/authz
checks, unsanitized external input.

### performance
N+1 queries, missing indexes, unnecessary full-table scans, inefficient
loops or repeated expensive operations, blocking I/O on non-async paths,
unnecessary object creation.

### resource-leak
Unclosed streams/connections/file handles/locks, missing
try-with-resources/defer/finally, goroutine or thread leaks, uncancelled
contexts.

### concurrency
Shared mutable state without synchronization, race conditions, incorrect
lock scope, deadlock potential from lock ordering or nested locks.

### test-coverage
Missing unit/integration tests for new or changed logic, tests that only
cover the happy path, assertions that don't actually assert anything
meaningful, hardcoded environment assumptions in test data.

### maintainability
Non-obvious code without comment, log statements at the wrong level,
missing metrics/traces/events for observability, whether a future reader
would understand the *why*.

### dependency
New dependencies: maintenance status, license compatibility, bloat.
Breaking changes to public APIs/contracts. Migration or
backward-compatibility concerns (DB schema, config keys, serialized
formats).

## Fowler smell baseline (Standards axis — judgment calls only)

Applies even when a repo documents no coding standards. **Repo standards always override smells**; label smells as judgment calls (`suggestion` or `should-fix`, map to `code-quality` or `maintainability`):

| smell | what to spot → direction |
|---|---|
| **Mysterious Name** | name hides what it does/holds → rename honestly |
| **Duplicated Code** | same logic shape across hunks/files → extract shared helper |
| **Feature Envy** | method reaches into another object's data more than its own → move onto that data |
| **Data Clumps** | same fields/params always travel together → bundle into one type |
| **Primitive Obsession** | raw primitive/string standing in for a domain concept → wrap in a small type |
| **Repeated Switches** | same switch/`if`-cascade repeated on one type → polymorphism or shared map |
| **Shotgun Surgery** | one logical change forces scattered edits across many files → gather into one module |
| **Divergent Change** | one file/module changes for unrelated reasons → split by reason to change |
| **Speculative Generality** | unused abstractions/hooks/params not needed by the spec → delete and inline |
| **Message Chains** | long `a.b().c().d()` caller walks → hide behind one method on `a` |
| **Middle Man** | class/function that mostly delegates onward → call target directly |
| **Refused Bequest** | subclass ignores/overrides most of parent → drop inheritance, use composition |

## Findings file the agent writes

One JSON file per chunk, per `references/schema.md`'s "Agent-authored
findings file" shape — just `findings`
(category/severity/file/side/line/comment) per finding. Severity: `must-fix`
blocks merge, `should-fix` is significant but non-blocking, `suggestion` is
optional polish. An empty `findings` array is a valid, complete result.

## Overall verdict

Once every chunk in a review has been persisted, set one verdict for the
whole PR: `APPROVE`, `REQUEST_CHANGES` if any `must-fix` finding exists (or
judgment calls for it independent of severity tally), or `NEEDS_DISCUSSION`
when a finding needs the author's input rather than a clear fix.
