# Repository Handoff Configuration

Customize this file during installation. It defines standing repository choices so agents do not repeatedly ask for the same planning or validation decisions.

## Git workflow

- Default branch: `main` (change if different; also rename `docs/handoffs/main.md` and `main.history.md` to match, and update the index row)
- Shared remote: `origin` (change if different)
- Branch names: `feature/<purpose>`, `fix/<purpose>`, `chore/<purpose>`
- Worktree layout: outside the primary checkout—either sibling `../<repo>-wt-<slug>` or a dedicated external worktree root; never nested in the repository or another worktree
- Worktree commits are ordinary branch history. `push` publishes the feature branch; an authorized merge/PR from the primary checkout is required to land it on the default branch.
- Merge strategy: merge commit (`--no-ff`) by default; change deliberately if needed
- Close sequence: verify reachability and archive/commit handoff history; obtain explicit authorization before removing a worktree or deleting any local/remote branch
- Direct feature commits to default branch: prohibited
- Agent permissions: normal task-branch commits and branch creation are autonomous; every other mutation requires current owner authorization or an exact standing grant below
- Git best practices: always follow [GIT_WORKFLOW.md](GIT_WORKFLOW.md) unless the user or a narrower repository rule says otherwise

### Standing permission profile

Standing grants prevent repeated approval prompts for well-bounded actions. They are authorization, not suggestions: add one only with owner approval. An agent may use a grant only when its action, resolved targets, branch/remote, conditions, and validation all match exactly. Missing, example, expired, or ambiguous entries mean **ask**. A current owner instruction can narrow or revoke any grant.

Defaults already granted by this kit: create a narrow task branch; make coherent in-scope commits on it. No additional repository grants are configured.

| Action | Exact scope | Conditions and required validation | Owner/date |
|---|---|---|---|

<!-- Examples only; copying an example does not grant permission.
| `push-task-branch` | `origin`, `feature/*` and `fix/*` only | no force; relevant checks pass; report remote ref | Owner, YYYY-MM-DD |
| `create-pr` | current task branch -> `main` | ready summary and configured PR checks | Owner, YYYY-MM-DD |
| `cleanup-untracked` | `.tmp/**`, `build/diagnostics/**` | inventory; generated-only; no references; durable deletion note | Owner, YYYY-MM-DD |
| `cleanup-tracked` | `debug-artifacts/**` | exact inventory; regression assets excluded; focused test | Owner, YYYY-MM-DD |
| `run-expensive-check` | `<exact command/profile>` | `<cost/time/trigger limits>` | Owner, YYYY-MM-DD |
-->

Do not use standing grants for force pushes, history rewriting, discarding unknown work, deleting unique/unmerged work, secrets, production data, or unbounded path patterns. Those always require fresh authorization. Record grant changes as durable owner decisions.

## Execution defaults

- Formal implementation plan: not required for routine, localized, or clearly specified work, including ordinary IDE prompts
- Use a plan when requested or when work is ambiguous, high-risk, multi-phase, dependency-ordered, cross-system, or likely to span sessions
- Reuse an existing plan; update it only when the approach materially changes
- Coordination tier: **routine** localized/single-session work uses Git only; **durable** material, risky, decision-heavy, or multi-session work uses a branch handoff/history; **concurrent** work isolates each parallel writer in an external worktree (or disjoint paths)—durable concurrent branches add mirrored handoffs, while ephemeral orchestrator-managed workers skip handoff boilerplate unless escalated
- Routine branches and ephemeral worker checkouts are intentionally absent from the handoff index. Durable and durable-concurrent branches must be indexed and validated with `--require-current-handoff`
- Context strategy: inspect relevant files first and expand only when evidence or risk requires it
- Context preflight: batch-scan generated or unfamiliar artifacts (logs, build output, data dumps, vendored trees) with `python scripts/context_probe.py scan <paths>` before emitting contents; ordinary source and documentation do not need a preflight
- Append-only records: search first when possible; otherwise retrieve recent log/history chunks and page backward only as needed
- Token-heavy expansion: ask the owner before optional extreme-risk full reads, repository-wide analysis, exhaustive log/history review, broad research, or full validation that materially expands cost and was not explicitly requested
- Closed-loop limit: at most two automatic diagnose/fix/retest cycles for the same failure before asking to expand

## Standing validation profile

Agents may run the configured baseline without asking for approval before every PR. Customize commands during installation:

- Handoff structure: `python scripts/validate_handoffs.py --installed`
- Current durable/concurrent branch: add `--require-current-handoff`
- Handoff tool tests: `python -m unittest discover -s scripts -p "test_*.py"` (only when `scripts/` changes)
- Build: `<command or not configured>`
- Unit tests: `<command or not configured>`
- Lint/type checks: `<command or not configured>`
- Manual checks: `<platform/behavior or not configured>`

If `python` is not on PATH, use `python3` (most Linux/macOS) or `py` (Windows).

For ordinary changes, run only the checks relevant to the affected behavior. Use the full PR baseline for PR/release readiness or when risk triggers justify it. Ask the owner when checks are unusually expensive, require owner participation, are unavailable, or may be deferred. Record meaningful results and deferrals in the active handoff only when they matter to continuation or release readiness.

Wrap noisy commands with `python scripts/compact_check.py --name <label> -- <command>` so full failure logs remain local and successful output can be suppressed with `--quiet`.

## Model routing

- Runtime identity source: host/system metadata; never infer missing fields
- Named routes available to this repository: not configured by the portable kit
- Default: use the capability classes and switch gate in [MODEL_ROUTING.md](MODEL_ROUTING.md)
- Switch authority: developer/owner

Installers may replace “not configured” with stable mappings for fast/light, balanced coding, frontier/high-risk, and specialist work. A standing map prevents repeated model research; keep time-sensitive pricing and availability out unless someone maintains it.

## Multi-agent isolation

When agents are actually working concurrently:

1. Create a worktree and branch for each agent (`git worktree add -b <branch> <path> <default-branch>`).
2. Open that path as the agent workspace; never share one working directory across concurrent agents.
3. Keep durable handoff context on the branch that owns the work.
4. Prefer a new worktree over stashing to free another checkout.
5. See [MULTI_AGENT.md](MULTI_AGENT.md) for the full procedure.

### Toolchain notes for this repository

Customize during installation; omit from a new install if not applicable.

- IDE/project model: `<one project per worktree, or not applicable>`
- Gitignored files to copy into each new worktree: `<e.g. local.properties, .env.local, or none>`
- First-sync cost: `<e.g. Gradle sync and indexing are slow on a fresh worktree, or none>`
- Other per-tool steps: `<none>`

Example — an Android app would record: open each worktree as its own Android Studio project rather than switching branches; copy `local.properties` (SDK path) from the primary clone; expect a slow first Gradle sync, with `~/.gradle` shared across projects.

If a stash is unavoidable, use `wip <exact-branch-name>: <reason>`, note it in the owning handoff when recovery depends on it, and apply it only on the named branch after verifying disposition. Dropping or popping requires explicit deletion authorization.

## Handoff locations

- Active index: `docs/handoffs/README.md`
- Active handoff/history: mirrored branch path under `docs/handoffs/`
- Archive: `docs/handoffs/archive/`
- Global close ledger: `docs/handoffs/HISTORY.md`
- Templates: `docs/handoffs/templates/`
- Parallel-agent procedure: `docs/handoffs/MULTI_AGENT.md`
- Formal-plan model routing: `docs/handoffs/MODEL_ROUTING.md`
- Git workflow and commit policy: `docs/handoffs/GIT_WORKFLOW.md`
