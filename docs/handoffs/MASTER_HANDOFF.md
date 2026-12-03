# Optional Multi-Session Handoffs

Handoff records in `docs/handoffs/` are **opt-in** for long-running, multi-session, or decision-heavy branches. Routine work and ephemeral delegated workers use Git commits alone without handoff files.

## When Used

- Active branch handoffs (`docs/handoffs/<branch>.md`) are replacement-style summaries containing only what changes a resuming agent's next action (objective, decisions, blockers, next step).
- Per-branch histories (`docs/handoffs/<branch>.history.md`) and global `HISTORY.md` are append-only milestones; roll over segments before 12,000 characters (`<branch>.history.2.md`, `HISTORY/<year>.md`).
- When closing a documented branch, move its handoff/history to `docs/handoffs/archive/` and remove its active row from `docs/handoffs/README.md`.
- Keep `AGENTS.md` below 5,000 characters, shims below 600, handoffs below 6,000, history segments below 12,000, and policy documents below 20,000.

## Validation

Run `python scripts/validate_handoffs.py --quiet` (add `--installed` in target repos, or `--require-current-handoff` when enforcing durable branch records). Use `python3`/`py` if `python` is missing.
