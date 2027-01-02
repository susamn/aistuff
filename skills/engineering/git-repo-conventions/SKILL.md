---
name: git-repo-conventions
description: Set up a git repository with personal git identity, enforce small commits and sensible PRs, and ask about using a worktree. Use when starting work in a repo or initializing git conventions.
version: 1.0.0
kind: guidance
triggers:
  - "git repo conventions"
  - "setup git repo"
  - "use small commits"
  - "c:grpsc"
intent: execution
created_at: 2027-01-01
updated_at: 2027-01-01
---

# Git Repo Conventions

- When creating a git repo, read `~/gituser` for `user.name` and `user.email`.
- Create **smaller** commits and a sensible number of PRs — always follow this whether working on a feature, a branch, or an issue ticket.
- When starting work on a repo, ask whether to use a worktree. If yes, create a `worktrees/` folder inside the repo root and create the worktree there.
