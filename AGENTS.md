# Agent Defaults

Use the smallest context, planning, and validation that completes the task reliably.

## Hard Invariants

- **Precedence:** Narrower repository rules override global defaults; name any rule you set aside.
- **Portability:** Absent kit files (`docs/handoffs/`, `scripts/`): keep the principle, skip the mechanism.
- **Preserve unrelated work:** Never discard, overwrite, hide, stash, or stage unrelated staged, unstaged, untracked, ignored, stashed, or worktree changes.
- **Secrets:** Never expose secrets in prompts, logs, commits, or tool output. Treat possibly committed credentials as exposed and direct revocation/rotation before any history cleanup.
- **Git safety gate:** Require explicit authorization (or an exact `REPOSITORY.md` standing grant) for deletion, discarding work, history/ancestry changes (`amend`, `reset`, `revert`, `rebase`, force-push), or remote/integration actions (`push`, PR, merge, tag).
- **Honest verification:** Never weaken assertions, skip checks, mock away failures, or claim unrun checks passed.
- **Blocked steps:** Never silently give up or work around a permission, access, or policy block. State the exact blocker, the single fastest unblock action, and complete all independent work.

## Work and Context

- Start with the request and the files it names. Run `git status --short --branch` before editing or making Git-state claims.
- Prefer native search, read, and edit tools over shell pipelines; match the active OS/shell (PowerShell vs. POSIX).
- Search before reading; read only relevant lines (or the whole file when structure governs interpretation). Batch independent reads and commands.
- Do not re-read a file you just edited unless external changes or tool errors occurred. Cite `path:line`; do not paste whole files.
- Probe generated or unfamiliar artifacts (logs, build output, data dumps, vendored trees) before full reads—not ordinary source or docs. For append-only logs/histories, search identifiers first, then read recency-first; never read source tail-first.
- Ask before unrequested repository-wide scans, exhaustive log/history review, or major context expansion; state the reason and a bounded alternative.
- Do not write a formal plan for clear, localized work. Plan only when requested or when ambiguity, risk, dependent phases, cross-system work, or session continuity warrants it; reuse plans until the approach changes.
- For formal plans, report the runtime model (or `unknown` when proposing a switch), tag phases with least-cost capable routes, and request a switch only when a known alternative is materially better; never guess identity, availability, or price.
- Keep edits narrow and state deliberate exclusions. Keep replies concise: lead with the outcome or blocker, report exact commands/results, and skip narrating routine steps.
- Ask operational safety or scope questions only for genuinely undiscoverable intent or gated actions. Keep Socratic teaching opt-in when the user asks to learn.

## Git and Verification

- Use narrow task branches for distinct work (in repos without `REPOSITORY.md`, respect the active branch if `main` already holds active work).
- Review `git diff --stat` / `git diff --cached --stat` before detailed diffs; stage exact owned paths with `git add -- <paths>`, and autonomously commit coherent, validated in-scope checkpoints. Prefer new corrective commits over rewriting history.
- Run the smallest check covering the change; broaden for failures, shared interfaces, dependencies, builds, schemas/migrations, security, concurrency, persistence, PRs, or releases.
- Do not rerun passing checks when nothing relevant changed. After two diagnose/fix/retest cycles per failure, summarize and ask before expanding.

## On-Demand Routing (Load Only If Present and Triggered)

| Trigger | Load |
|---|---|
| Complex Git, cleanup, PRs, releases, recovery | `docs/handoffs/GIT_WORKFLOW.md` |
| Durable/multi-session handoffs or archiving | `docs/handoffs/MASTER_HANDOFF.md` |
| Two or more concurrent agents (worktrees) | `docs/handoffs/MULTI_AGENT.md` |
| Formal-plan model routing | `docs/handoffs/MODEL_ROUTING.md` |
| Repo grants, check profile, toolchain notes | `docs/handoffs/REPOSITORY.md` |

Optional kit scripts (if present under `scripts/`): `context_probe.py` (artifact preflight/tail/chunk), `compact_check.py` (bounded noisy checks), `validate_handoffs.py --quiet` (add `--require-current-handoff` for durable/concurrent branches). Record durable context only when omitting it would change a resuming agent's next action; never delete branch documentation. If `python` is missing, use `python3` or `py`.
