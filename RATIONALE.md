# Rationale

Why each rule in `AGENTS.md` exists and what enforces it. Agents do not load this file; it is for whoever edits the rules. Keep a row for every rule so pruning is based on evidence, not memory.

## Where a lesson goes

`AGENTS.md` is loaded into every session on every machine, and its budget (4,000 characters) is nearly spent. When a wrap-up thorn repeats (3+ times in a week in `scripts/thorn_report.py`), fix it at the first level that works:

1. **Environment or tool fix** (install the tool, fix `PATH`, make the script accept the alias). Costs nothing per session.
2. **Hook or CI check** (for example `scripts/Test-ShellSyntax.ps1`). Enforced, so the prose can stay short.
3. **Repo rule** in that repo's `AGENTS.md` (Gradle, ADB, device locks).
4. **Workspace rule** in the machine's workspace file (tool locations, sync topology, worktree location).
5. **Global rule** here, only if it is true across machines and repos. One rule in, one rule out.

## Rules

| Rule | Evidence | Enforcement |
|---|---|---|
| Preamble: narrower rules override, except Guardrails; read the repo's root `AGENTS.md` if not loaded | 2026-12-16 audit: Claude Code loaded no repo `AGENTS.md` (no `CLAUDE.md` shim) and skipped the workspace import; a stale v2 repo copy contradicted v3 | Prose; `install.ps1` imports the workspace file; repo `CLAUDE.md` shims; `Test-RuleLoading.ps1` |
| Secrets | Standing hygiene | Prose; harness secret handling |
| Honest verification | Standing; reinforced 3.0.0 | Prose |
| Done means checked | 2026-12-13: an agent handed off with ~560 lines of uncommitted code running in production, a "running" claim for a server that was down, and its test server still up (PR #2) | Prose; repo "Before you say done" lists (`neon-relay`, `lark_bridge`) |
| Others' work | Shared working trees and parallel agents | Prose |
| Scope | 2.3 streamlining over-relaxed it; restored 3.0.0 | Prose |
| Blocked steps | Standing; the workspace file adds the alert script and approval folder | Prose |
| Act | High-autonomy design (3.0.0) | Prose |
| Debug loops | Repeated identical retries (3.0.0) | Prose |
| Slow checks | Wrap-ups 2026-12-04..16: Gradle and rebuild loops were the most common "slowest step" (50-85 s per UI tweak, ~2 min when test and release builds ran separately) | Prose; Gradle specifics in `24-hr_clock_widget/AGENTS.md` |
| Context | Wrap-ups: whole-tree listings of `Projects` and data folders (20 s timeouts, truncated output); reading lines 1-60 missed the array at line 72; full rewrites of 991- and 2,462-line files | Prose |
| Delegation | Parallel writers colliding (2.x) | Prose; worktree location in the workspace file |
| Handoffs | Multi-session work (for example `neon-relay/HANDOFF.md`) | Prose |
| Replies | Concise reporting | Prose |
| Git: autonomous, stage exact paths, conflicts, ask first | 3.0.0 recalibration; merges to `main` made autonomous 2026-12-03 | Prose |
| Shell: PowerShell 5.1 default, no bash-isms | 3.1.0 analysis of parse errors across Codex, Claude Code, and Antigravity transcripts | `Test-ShellSyntax.ps1` hook (Claude Code, Cursor); prose for tools without hooks |
| Shell: one shell per command, 5.1 nested quotes, Git Bash heredocs, `MSYS_NO_PATHCONV`, LF scripts | 3.2.0: 14 quoting thorns in 11 chats (failed commits and `gh` bodies, a hung `grep`, a BOM that broke `javac`, extra SSH passes) | Same hook; fixtures in CI |
| Wrap-up | Added 2026-12-03 (`05f49f0`). 3.3.0 narrowed it after the audit: 82 wrap-ups in 21 Claude sessions, median 688 characters (26% of each reply); about 70 of 123 thorns were product notes or "none". The user reads the 2 Questions, so they stay required | Prose; measured weekly by `thorn_report.py` |
