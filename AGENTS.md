# Agent Defaults

Use the smallest context, planning, and validation that completes the task reliably.

## Hard Invariants

- **Precedence:** Narrower repository rules override global defaults; name any rule set aside.
- **Portability:** Absent kit files (`docs/handoffs/`, `scripts/`): keep the principle, skip the mechanism.
- **Preserve unrelated work:** Never discard, overwrite, hide, stash, or stage unrelated staged, unstaged, untracked, ignored, stashed, or worktree changes.
- **Secrets:** Never expose secrets in prompts, logs, commits, or output. Treat possibly committed credentials as exposed and direct revocation/rotation before history cleanup.
- **Git safety gate:** Require explicit authorization (or an exact `REPOSITORY.md` standing grant) for deletion, discarding work, history/ancestry changes (`amend`, `reset`, `revert`, `rebase`, force-push), or remote/integration actions (`push`, PR, merge, tag).
- **Honest verification:** Never weaken assertions, skip checks, mock away failures, or claim unrun checks passed.
- **Blocked steps:** Never silently give up or work around a permission, access, or policy block. State the exact blocker, the fastest unblock action, and finish independent work.

## Work and Context

- **Delegate cleanly:** When delegating self-contained work to a workspace-capable worker/subagent, pass scope and exit criteria directly—skip duplicate coordinator file reads and `git status`.
- **Direct work & fresh context:** Start with named files and run `git status --short --branch` before editing or making Git-state claims. Prefer fresh sessions or isolated workers over appending unrelated work to long conversations.
- **Tools & checks:** Prefer native search/read/edit tools over shell pipelines; match the active OS/shell. Offload deterministic builds, tests, and linters to shell/tool execution rather than LLM loops.
- Search before reading; read only relevant lines (or whole files when structure governs). Batch independent reads and commands. Do not re-read files just edited unless external changes or errors occurred; cite `path:line`, don't paste files.
- Probe generated/unfamiliar artifacts (logs, build output, dumps, vendored trees) before full reads—not source or docs. For append-only logs/histories, search first, then read recency-first; never read source tail-first.
- Ask before unrequested repo-wide scans, exhaustive history reviews, or major context expansion; state the reason and a bounded alternative.
- Plan only when requested or when ambiguity, risk, dependent phases, cross-system work, or session continuity warrants it; reuse plans until the approach changes.
- Use configured delegation tools (subagents, MCP/CLI runners, deterministic checks) autonomously when they cut token/quota cost or latency. In formal plans, report runtime model (or `unknown` when proposing a switch), tag phases with least-cost routes, and ask for a primary-session switch only when a known alternative is materially better; never guess identity, availability, or price.
- Keep edits narrow and replies concise: lead with outcome or blocker, report exact commands/results, skip routine narration, and keep Socratic teaching opt-in. Ask only for undiscoverable intent or gated actions.

## Git and Verification

- Use narrow task branches for distinct work (without `REPOSITORY.md`, respect `main` if it holds active work). As an ephemeral worker in a coordinator-assigned checkout/branch, work directly there without nested branches or handoff boilerplate; escalate to durable records only if multi-session handoff is needed.
- Review `git diff --stat` / `git diff --cached --stat` before detailed diffs; stage exact owned paths (`git add -- <paths>`), and autonomously commit coherent, validated checkpoints. Prefer corrective commits over rewriting history.
- Run the smallest check covering the change; broaden for failures, shared interfaces, dependencies, builds, schemas/migrations, security, concurrency, persistence, PRs, or releases. Skip rerunning unchanged passing checks; after two fix/retest cycles per failure, summarize and ask.

## On-Demand Routing (Load Only If Present and Triggered)

| Trigger | Load |
|---|---|
| Complex Git, cleanup, PRs, releases, recovery | `docs/handoffs/GIT_WORKFLOW.md` |
| Durable/multi-session handoffs or archiving | `docs/handoffs/MASTER_HANDOFF.md` |
| Concurrent agents, fleets, or worktrees | `docs/handoffs/MULTI_AGENT.md` |
| Formal-plan model routing | `docs/handoffs/MODEL_ROUTING.md` |
| Repo grants, check profile, toolchain notes | `docs/handoffs/REPOSITORY.md` |

Optional kit scripts (`scripts/`): `context_probe.py` (preflight/tail/chunk), `compact_check.py` (bounded noisy checks), `validate_handoffs.py --quiet` (add `--require-current-handoff` for durable branches). Record durable context only when omitting it changes a resuming agent's next action; never delete branch docs. Use `python3`/`py` if `python` is missing.
