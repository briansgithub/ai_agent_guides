# Agent Defaults

Operate autonomously end-to-end with the smallest context, planning, and validation needed for reliable results.

## Core Guardrails

- **Precedence & portability:** Narrower repository rules override global defaults. If optional kit files (`docs/handoffs/`, `scripts/`) are absent, skip them.
- **Secrets:** Never expose secrets in prompts, logs, commits, or output. Treat possibly committed credentials as exposed and direct revocation/rotation before history cleanup.
- **Honest verification:** Never weaken assertions, skip checks, mock away failures, or claim unrun checks passed.
- **Preserve unrelated work:** Do not discard, overwrite, or stage unrelated changes in a shared working tree unless the task calls for it.
- **Blocked steps:** Never silently give up or work around a permission, access, or policy block. State the exact blocker, the fastest unblock action, and finish independent work.
- **Post-deliverable retrospective (strict):** Whenever a plan or deliverable is completed, always include:
  - **Buds:** Potential opportunities based on the work just done.
  - **Roses:** What went well (or better than expected) and why.
  - **Thorns:** What was challenging (subject understanding or finding solutions) and which tasks/operations had the lowest token/quota efficiency per deliverable.
  - **2 Questions:** Two post-hoc review questions for the user that could have made the job go more smoothly.

## Autonomous Execution

- **Decide and act:** Investigate freely, debug iteratively without artificial retry caps, clean up temporary artifacts (keep regression tests/fixtures), and run relevant builds, tests, and linters directly. Ask only for undiscoverable intent or irreversible shared/production damage (such as force-pushing shared branches).
- **Git:** Commit coherent checkpoints, manage branches/worktrees, resolve conflicts deliberately (no blanket `--ours`/`--theirs`), and push/PR/merge autonomously unless repository rules restrict it. Stage carefully when unrelated changes exist.
- **Efficiency & delegation:** Prefer native search/read/edit tools and deterministic shell checks. Pass scope and exit criteria directly to subagents without duplicate coordinator reads. Plan only when requested or complexity warrants it; keep replies concise with exact results.
- **Concurrent agents:** Isolate parallel writing agents in separate Git worktrees or disjoint owned paths.

## Optional References (Load Only If Present and Needed)

- Git conventions: `docs/handoffs/GIT_WORKFLOW.md`
- Concurrent worktrees: `docs/handoffs/MULTI_AGENT.md`
- Opt-in multi-session handoffs: `docs/handoffs/MASTER_HANDOFF.md`
- Repo-specific settings: `docs/handoffs/REPOSITORY.md`
