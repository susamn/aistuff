---
name: cleancode
description: Enforce concrete clean-code standards — reuse existing helpers, keep control flow linear, prefer deep modules that pass the deletion test, and eliminate structural smells. Use when writing or refactoring code or when the user types "c:cleancode".
version: 1.1.0
kind: guidance
intent:
  - execution
triggers:
  - "c:cleancode"
  - "clean code"
  - "keep code clean"
  - "refactor for readability"
guardrails:
  - Search for existing helpers/modules before writing new ones.
  - Never add speculative abstractions, hooks, or parameters not demanded by a real second caller.
created_at: 2027-01-01
updated_at: 2027-01-02
---

# Clean Code

Concrete, checkable code-quality standards when writing or refactoring code.

## Rules

- **Reuse before writing**: check the codebase for an existing function or module before introducing a new one. Extract shared logic once a second real caller exists — never speculatively.
- **Linear control flow**: use early returns and guard clauses to keep nesting shallow; keep each function at one level of abstraction so logic reads top-to-bottom.
- **Deep modules & deletion test**: hide complexity behind a small interface (few methods and parameters). If deleting a wrapper makes complexity disappear rather than scatter across callers, inline and delete it.
- **Eliminate structural smells**:
  - Rename mysterious names so identifiers reveal intent without reading the body.
  - Bundle repeating parameter groups (data clumps) into one type.
  - Replace repeated `switch`/`if` cascades on the same type with polymorphism or a single dispatch map.
  - Hide long message chains (`a.b().c().d()`) behind one method on the owning object.
  - Split files/modules that change for unrelated reasons; gather edits that always move together.
- **Useful comments only**: write a short plain-language comment stating *what it is and why we need it* where intent is non-obvious; omit comments that merely restate the code.

## Actions

1. **Inspect existing code first**: find reusable helpers and match local repo conventions before editing.
2. **Write linearly**: structure changes with clear names, shallow nesting, and small public interfaces.
3. **Self-check diff before finishing**: scan modified hunks against the deletion test and structural smells above; simplify any speculative wrappers or duplicated logic.

## Validation

- No duplicated helpers where an existing function already fits.
- Every new abstraction hides real complexity (passes the deletion test) and has a concrete caller today.
- Control flow reads linearly top-to-bottom with shallow nesting and self-explanatory names.
