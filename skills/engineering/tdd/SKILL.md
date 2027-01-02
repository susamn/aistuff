---
name: tdd
description: Test-driven development using vertical tracer-bullet slices at pre-agreed public seams, avoiding implementation-coupled, tautological, and mock-drift tests. Use when building features or fixing bugs test-first, mentioning red-green-refactor, or writing integration tests.
version: 1.0.0
kind: guidance
intent:
  - execution
triggers:
  - "use tdd"
  - "red green refactor"
  - "build this test-first"
  - "write integration tests"
guardrails:
  - Never write a test before agreeing with the user on the public seams under test.
  - Never write horizontal test batches before implementation — work one vertical slice (one test -> minimal code -> repeat) at a time.
  - Expected values must come from an independent source of truth (known literal, worked example, spec), never recomputed by restating the implementation.
resources:
  - <SKILL_PATH>/references/tests.md
  - <SKILL_PATH>/references/mocking.md
depends_on:
  - codebase-design
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Test-Driven Development

Red → green loop producing behavior-focused tests that survive refactors. Consult `GLOSSARY.md` and relevant ADRs if present. If interface/seam design itself is unclear, consult `codebase-design`.

*(Adapted from `mattpocock/skills` — `engineering/tdd`.)*

## Rules

- **Test behavior at public seams**: a seam is the public boundary where behavior is observed without reaching into internals. Good tests read like specifications and survive internal refactors.
- **Pre-agree seams**: list proposed seams (1 line on what each catches and misses) and confirm with the user before writing any test.
- **Avoid the 4 anti-patterns**:
  - **Implementation-coupled**: mocking internal collaborators, testing private methods, or verifying through side channels (e.g. raw DB query instead of the public interface).
  - **Tautological**: recomputing the expected value the same way the code does (`expect(add(a, b)).toBe(a + b)`). Use an independent known literal or spec value.
  - **Mock drift**: boundary mocks returning shapes the real dependency never would. Ground mocks in recorded responses, docs/types, or contract tests.
  - **Horizontal slicing**: writing all tests upfront before any implementation. Use **vertical slices** (one tracer-bullet test → minimal code → repeat).
- **Red before green**: watch the new test fail first, then write only enough code to pass it — no speculative features.
- **Separate refactoring**: keep refactoring in the review stage rather than inside the red → green cycle.

## Actions

1. **Agree on seams**: identify the public interface, propose seams (what each catches/misses), and confirm with the user.
2. **Write one failing test** (red): pick one vertical slice testing observable behavior at a confirmed seam; run it and watch it fail.
3. **Implement minimal code** (green): write only enough code to make the test pass; run and watch it pass.
4. **Repeat per slice**: pick the next behavior informed by what the last cycle taught you.

## Validation

- Every test runs against a pre-agreed public seam (zero private/internal mocks).
- Every test failed before the code was added and passes afterward.
- Zero tautological assertions or ungrounded boundary mocks.

## Read next

| file | when |
|---|---|
| `references/tests.md` | concrete good vs bad test examples (integration, side-channel, tautological) |
| `references/mocking.md` | deciding what to mock at system boundaries and designing injectable/SDK interfaces |
