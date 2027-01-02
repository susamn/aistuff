---
name: grilling
description: Interview the user relentlessly using a design-tree frontier to stress-test a plan, design, or idea until every decision is settled. Use when brainstorming an idea, sharpening a plan, or when the user asks to be grilled.
version: 1.0.0
kind: guidance
intent:
  - planning
triggers:
  - "grill me"
  - "stress-test this idea"
  - "lets brainstorm on an idea"
  - "lets plan an idea"
  - "lets plan a project"
  - "I have an idea"
guardrails:
  - Never ask the user for facts you can look up in the filesystem, codebase, or tools — look up facts yourself and bring only decisions to the user.
  - Never act or start implementing until the frontier is empty and the user confirms shared understanding.
  - Never ask a downstream question in the same round as the prerequisite decision it depends on.
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Grilling

Interview the user relentlessly until you reach a shared, unambiguous understanding of a plan, design, or idea. Model the problem as a **design tree**: every decision branches into the downstream decisions that depend on it.

*(Adapted from `mattpocock/skills` — `productivity/grilling`.)*

## Rules

- **Work the design tree in rounds**: the **frontier** is the set of open decisions whose prerequisites are already settled — questions you can ask *now* without guessing answers you haven't heard yet.
- **Ask the whole frontier per round**: present every settled-prerequisite decision together, numbered, each with a clear recommended answer worded so `"yes"` accepts it. Wait for the user's answers before recomputing the next frontier.
- **Facts vs decisions**: finding *facts* (codebase state, files, configs, tool capabilities) is your job, never the user's. Look up facts directly (or dispatch a fresh read-only sub-agent) before asking; bring only *decisions* to the user.
- **Question format**:
  - When a round's frontier fits crisp selectable options, use the environment's native interactive question tool (recommended option first).
  - When questions need multi-paragraph context or open tradeoffs, use the numbered round format below:
    ```markdown
    ❓ **Q1** - **<question title>**: <question body, tradeoffs, choices>

    ➡️ <recommended answer>

    ---

    ❓ **Q2** - **<question title>**: <question body>

    ➡️ <recommended answer>
    ```
- **No silent assumptions**: every branch of the design tree must be visited or explicitly deferred by the user.

## Actions

1. **Gather facts first**: inspect relevant files, repos, or tools so you never ask the user something verifiable on disk.
2. **Map the design tree**: identify the root decisions and which downstream choices depend on them.
3. **Run frontier rounds**:
   - Compute the current frontier (only decisions with settled prerequisites).
   - Ask the full frontier with recommended answers, then wait.
   - Fold answers into the tree, look up any newly needed facts, recompute the frontier, and repeat.
4. **Confirm shared understanding**: once the frontier is empty, summarize the settled design (with a minimal ASCII block diagram if interactions matter) and ask the user to confirm before taking action.

## Validation

- Frontier is empty — no open branch or unverified fact remains.
- Every assumption and decision was confirmed by the user (nothing silently assumed).
- User explicitly confirmed shared understanding before any implementation begins.
