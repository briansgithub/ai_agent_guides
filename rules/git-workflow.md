---
trigger: model_decision
description: Apply when branching, staging, committing, resolving merge conflicts, pushing, or opening PRs.
---

# Git workflow

- **Autonomous:** commits, branches, worktrees, pushes, PRs, and merges (including to `main`).
- **Branching:** Branch for non-trivial or multi-file work; small isolated fixes may commit on `main` unless protected.
- **Staging & commits:** Stage exact paths (`git add -- <paths>`), never `git add .`/`-A`. Prefix incomplete checkpoints with `WIP:`.
- **Conflicts:** Resolve conflicts deliberately; no blanket `--ours`/`--theirs`.
- **Ask first:** Destructive actions (`reset --hard`, `clean -f`, discarding uncommitted work, force-pushing shared branches, release tags) remain gated by core Guardrails.
