# Rationale

Why each rule in `AGENTS.md` and `rules/*.md` exists and what enforces it. Agents do not load this file; it is for whoever edits the rules. Keep a row for every rule so pruning is based on evidence, not memory.

## Where a lesson goes

`AGENTS.md` is loaded into every session on every OS (including cloud/Linux agents), so its budget is 1,600 characters. When a thorn repeats (3+ times in a week in `scripts/thorn_report.py`), fix it at the first level that works:

1. **Environment or tool fix** (install the tool, fix `PATH`, make the script accept the alias). Costs nothing per session.
2. **Hook or CI check** (for example `scripts/Test-ShellSyntax.ps1`). Enforced, so the prose can stay short.
3. **Repo rule** in that repo's `AGENTS.md` (Gradle, ADB, device locks).
4. **Workspace rule** in the machine's workspace file (tool locations, sync topology, worktree location).
5. **On-demand module** in `rules/*.md` (≤ 1,200 chars each, loaded only when its one-line description matches, or manually via `@`-mention).
6. **Global core rule** in `AGENTS.md`, only if it is a universal OS-agnostic invariant. One rule in, one rule out.

## Core rules (`AGENTS.md`)

| Rule | Evidence | Enforcement |
|---|---|---|
| Preamble: act autonomously, plan only when needed, concise exact replies; narrower rules override except Guardrails | Merged opening, Act, and Replies in 4.0.0. Dropped "read repo `AGENTS.md` if skipped" because native clients (Antigravity, Cursor, Grok, Android Studio) wasted a Turn-1 read duplicating it into chat history | Prose; `install.ps1` imports workspace file for Claude and bundles for Codex; repo 1-line `CLAUDE.md` shim; `Test-RuleLoading.ps1` |
| Secrets | Standing hygiene | Prose; harness secret handling |
| Honest checks | Standing; reinforced 3.0.0 | Prose |
| Done | 2026-12-13: an agent handed off with ~560 lines of uncommitted code running in production, a "running" claim for a server that was down, and its test server still up (PR #2) | Prose; repo "Before you say done" lists (`neon-relay`, `lark_bridge`) |
| Scope (includes others' work & exact-path staging) | 2.3 streamlining over-relaxed scope; restored 3.0.0; merged overlapping scope, others' work, and `git add -- <paths>` boundaries in 4.0.0 | Prose |
| Blockers | Standing; the workspace file adds the alert script and approval folder | Prose |
| Ask first | 3.0.0 recalibration; merges to `main` made autonomous 2026-12-03; destructive Git gates kept in core while routine Git details moved to `rules/git-workflow.md` in 4.0.0 | Prose |
| Cleanup | Temp artifacts and regression/compat tests (extracted from Act in 4.0.0) | Prose |
| Debug loops | Repeated identical retries (3.0.0) | Prose |
| Slow checks (>30 s) | Wrap-ups 2026-12-04..16: Gradle and rebuild loops were the most common "slowest step" (50-85 s per UI tweak, ~2 min when test and release builds ran separately) | Prose; Gradle specifics in repo `AGENTS.md` |
| Context | Wrap-ups: whole-tree listings of `Projects` and data folders (20 s timeouts, truncated output); reading lines 1-60 missed the array at line 72; full rewrites of 991- and 2,462-line files | Prose |
| Thorn (conditional wrap-up) | 3.3.0 audit: 82 wrap-ups in 21 Claude sessions, median 688 chars (26% of each reply); ~70 of 123 thorns were product notes or "none". 4.0.0 replaced the mandatory 4-bullet block with a conditional single-line `Thorn:` (omitted on clean tasks) to eliminate per-reply output-token waste | Prose; measured weekly by `thorn_report.py` |

## On-demand modules (`rules/*.md`)

| Module | Trigger | Evidence | Enforcement |
|---|---|---|---|
| `rules/windows-shell.md` | `model_decision` | 3.1.0 parse-error audit and 3.2.0 quoting audit (14 quoting thorns in 11 chats). Extracted in 4.0.0 so cloud/Linux agents (e.g. Grok Bot) never pay for Windows PowerShell 5.1 prose | `Test-ShellSyntax.ps1` hook (Claude Code, Cursor); prose for tools without hooks |
| `rules/git-workflow.md` | `model_decision` | Branching, `WIP:` checkpoints, and conflict resolution (3.0.0). Extracted in 4.0.0; exact-path staging and ask-first gates remain in core | Prose |
| `rules/multi-session.md` | `model_decision` | Parallel writers colliding (2.x) and multi-session handoffs (`HANDOFF.md`) | Prose; worktree location in workspace file |
| `rules/wrap-up-full.md` | `manual` | Preserves the 4-bullet `Buds`/`Roses`/`Thorns`/`2 Questions` format for explicit opt-in without taxing every reply | Prose (manual `@`-mention) |

## Delivery decisions (4.0.0)

- **No workspace rules in `~/.gemini/GEMINI.md`:** Antigravity's cumulative loader reads ancestor `AGENTS.md` natively; appending workspace rules into `GEMINI.md` injected them twice on every turn.
- **No repo `GEMINI.md` shim:** Antigravity and Android Studio both read `AGENTS.md` natively, and in Android Studio `GEMINI.md` shadows `AGENTS.md`.
- **1-line `CLAUDE.md` (`@AGENTS.md`):** Grok Build also reads `CLAUDE.md`, so extra prose adds context overhead.
- **No `rules/*.md` dump into `~/.grok/`:** Grok Terminal UI strips frontmatter and loads every `.md` file in full on every session.
