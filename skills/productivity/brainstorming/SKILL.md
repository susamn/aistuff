---
name: brainstorming
description: Explore a rough idea or open problem step by step — clarify the goal, compare 2–3 distinct options with tradeoffs, pick one direction, and check key risks. Use when starting from a rough spark, exploring options, or brainstorming an idea.
version: 1.0.0
kind: guidance
intent:
  - planning
triggers:
  - "lets brainstorm"
  - "lets brainstorm on an idea"
  - "brainstorm an idea"
  - "I have an idea"
  - "explore options for"
  - "help me think through"
guardrails:
  - Never start implementing or writing code during a brainstorm session.
  - Look up codebase or environment facts yourself before asking the user.
  - Always include the simplest workable option alongside more ambitious ones.
  - Do not praise weak ideas — name real flaws and tradeoffs plainly.
depends_on:
  - grilling
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Brainstorming

Turn a rough idea or open problem into one clear direction through a simple, step-by-step flow. Keep prose short and plain.

## Rules

- **Stay in exploration mode**: do not jump to code or file edits until a direction is chosen and confirmed.
- **One step at a time**: finish and confirm the current step before moving to the next if anything is unclear.
- **Facts first**: inspect relevant files or tools yourself so you do not ask the user questions you can verify directly.
- **Real options only**: options must differ in structure or tradeoff — never pad with filler choices. Always include the simplest option that could work.
- **Small diagrams**: use a minimal ASCII block diagram when showing how parts connect or when confirming your understanding of the user's idea.
- **Interactive picks**: when the user needs to pick between options, use the native interactive question tool (recommended option first).

## Actions

1. **Clarify the goal**
   - Restate in 1–2 plain sentences what the user wants to achieve and why.
   - Show a small ASCII diagram of the idea if interactions are involved.
   - Ask to confirm or correct before moving on.
2. **List constraints and non-goals**
   - Check the repo/environment for existing facts (tools, layout, limits).
   - List 3–5 concrete constraints (what must be true) and non-goals (what is out of scope).
   - Ask the user if anything is missing or wrong.
3. **Propose 2–3 distinct options**
   - Give each option a short name and 2–3 bullets: how it works and what it changes.
   - Put the simplest workable approach first.
4. **Compare tradeoffs**
   - Show a short table comparing the options:

     | option | upside | downside | biggest risk |
     |---|---|---|---|
     | Option A | ... | ... | ... |

   - State which option you recommend and why in one sentence.
5. **Pick one direction & check failure modes**
   - Ask the user to pick an option (or blend parts of them).
   - For the chosen direction, name the top 1–2 ways it could fail or surprise you later, and how to guard against them.
6. **Wrap up with next step**
   - Write a short summary of the chosen direction, constraints, and agreed first step.
   - If the chosen direction still has many open design decisions, suggest handing off to `grilling` to lock down every branch before building.

## Validation

- Goal, constraints, and non-goals are agreed on with no hidden assumptions.
- At least 2 genuinely different options were compared honestly with tradeoffs.
- One clear direction is chosen, top risks are named, and the next step is confirmed by the user.
