# Changelog

## 4.0.0

Cut always-on context and per-reply wrap-up overhead by splitting `AGENTS.md` into a lean, OS-agnostic core (1,553 chars) plus on-demand `rules/*.md` modules, dropping duplicate workspace-rule injection in Antigravity, replacing the monolithic Cursor rule with split `.mdc` files, and switching the mandatory 4-bullet wrap-up to a conditional single-line `Thorn:`.

### Breaking changes

- `AGENTS.md` shrunk from 3,935 chars to 1,553 chars (budget lowered from 4,000 to 1,600 chars) and is now OS-agnostic; Windows shell rules, detailed Git workflow, and delegation/handoff rules moved into `rules/*.md`.
- Removed the mandatory 4-bullet wrap-up (`Buds`, `Roses`, `Thorns`, `2 Questions`). Clean tasks emit nothing; friction appends `Thorn: <step>, <cost>, <tool|env|rule|ask>`. The legacy 4-bullet format remains as a manual opt-in in `rules/wrap-up-full.md`.
- Removed the repo-level `GEMINI.md` shim (Antigravity and Android Studio read `AGENTS.md` natively, and `GEMINI.md` shadows `AGENTS.md` in Android Studio).
- `~/.gemini/GEMINI.md` and `~/.cursor/rules/ai-agent-guides.mdc` now contain only the lean core (workspace rules are no longer appended to them; Antigravity loads workspace rules cumulatively). Claude Code still `@`-imports the workspace file and Codex still bundles it.

### Added

- `rules/windows-shell.md`, `rules/git-workflow.md`, `rules/multi-session.md` (`trigger: model_decision`) and `rules/wrap-up-full.md` (`trigger: manual`).
- `scripts/install.ps1` installs `rules/*.md` from the committed ref into `~/.gemini/config/rules/ai-agent-guides-*.md` (exact snake_case `trigger:` + `description:`) and `~/.cursor/rules/ai-agent-guides-*.mdc` (`alwaysApply: false` + `description:` for `model_decision`; `alwaysApply: false` without `description` for `manual`), plus `~/.cursor/rules/ai-agent-guides-workspace.mdc` (`alwaysApply: false` + `description:`, with optional `-CursorWorkspaceAlwaysApply`) when a workspace file exists.
- `scripts/thorn_report.py` parses both legacy 4-bullet wrap-ups and standalone single-line `Thorn:` lines (skipping fenced code blocks, legacy-block interiors, and `<step>` placeholders) and normalizes `env` → `environment` and `ask` → `unclear ask`.

### Changed

- `AGENTS.md`: deduplicated overlapping scope/staging/others'-work and autonomy/act/replies rules; condensed context hygiene to one bullet; dropped `"If your tool skipped the repo's root AGENTS.md, read it first."` to prevent redundant Turn-1 reads; bumped H1 to `v4.0.0`.
- `CLAUDE.md`: trimmed to the single-line `@AGENTS.md` pointer so Grok Build (which also reads `CLAUDE.md`) avoids extra bloat.
- `scripts/check_rules.py`: enforces `AGENTS.md` ≤ 1,600 chars, OS-agnostic core, `rules/*.md` ≤ 1,200 chars with valid snake_case frontmatter (`trigger`, `description` ≤ 160 chars) and no repo-relative/machine-local paths, 1-line `CLAUDE.md`, and absence of `GEMINI.md`.
- `README.md`, `RATIONALE.md`, `file_purposes.md`: documented modular layout, Cursor Settings → User Rules, Grok Bot Settings → General → Agent, and the Grok CLI core-only rule (never dump `rules/*.md` into `~/.grok/` or `.grok/rules/`).

### Fixed

- `scripts/install.ps1` wrote through a linked target. `~/.codex/AGENTS.md` was a symlink to the main checkout's working-tree `AGENTS.md`, so each install wrote the Codex bundle into the repo, and `-Verify` read it back as OK. Install now replaces a link with a real file. `-Verify` reports a link as drift even when its content matches. Covered by tests that run wherever the account can create symlinks, including CI.
- `scripts/Test-RuleLoading.ps1`:
  - A skipped Codex probe added a second `?` row and exited 1. `continue` inside a PowerShell `switch` only leaves the switch.
  - Markers now skip headings that also appear in another layer. The workspace file quotes the repo's "Before you say done", which faked a partial hit.

## 3.3.0

The rules now reach every agent, only merged rules go live, and the wrap-up is cheaper and measurable. From the 2026-12-16 audit of what each tool actually loads and of 13 days of wrap-ups.

### Fixed

- `scripts/Test-ShellSyntax.ps1`: under pwsh 7 the hook's stdin began with a BOM, so `ConvertFrom-Json` threw and the hook failed open. On any PC with pwsh the Claude Code and Cursor shell guard was silently off. The first CI run of the Windows fixtures exposed it. Fixtures now also run the hook cases under pwsh when it is on `PATH`.

### Added

- `scripts/install.ps1`: installs `AGENTS.md` and the helper scripts from committed `main` (never the working tree) into `%USERPROFILE%\.agents\`, writes user-level imports for Claude Code, a generated copy of the global and workspace rules for Codex, Gemini/Antigravity, and Cursor, and repoints the Claude Code and Cursor shell hooks. `-Verify` reports drift; `-GitHook`, `-DailyTask`, and `-WeeklyReport` keep it current. Tests: `scripts/install.Tests.ps1`.
- `scripts/Test-RuleLoading.ps1`: probes which layers (global, workspace, repo) each agent CLI actually has in context.
- `scripts/thorn_report.py`: weekly wrap-up report from Claude, Antigravity, and Codex history (compliance, wrap-ups per session, length, `step, cost, cause` thorns by cause and cluster). Tests: `scripts/test_thorn_report.py`.
- `RATIONALE.md`: evidence and enforcement for every rule, and where a new lesson should go.

### Changed

- `AGENTS.md`:
  - The H1 carries the version (`# Agent Defaults v3.3.0`) so probes and reports can tell which rules a session loaded.
  - Narrower rules override these except Guardrails; read the repo's root `AGENTS.md` if your tool skipped it.
  - "Done means checked" split out of Honest verification, with plainer wording.
  - New **Slow checks** bullet; sharper **Context** bullet (scoped searches, read the definition, hunk edits).
  - Shell section compressed from six bullets to four; the repo-relative checker path is gone (hooks enforce it) and the unverified Codex pwsh claim is dropped.
  - Wrap-up once per task, in the final report only (not plans, interim turns, quick answers, or subagent output); thorns as `step, cost, cause`; 2 Questions answerable in a line.
- `scripts/check_rules.py`: the H1 version must match `VERSION`; no repo-relative paths in `AGENTS.md`; README size budgets must match the enforced one.
- CI: the Ubuntu job also runs the thorn-report tests; the Windows job also runs the installer tests.

## 3.2.0

Shell-syntax rules now name the failures that still parse cleanly: nested inline shells, PowerShell 5.1 quote stripping, Git Bash heredoc escapes, CRLF shell scripts run from a Windows checkout, and MSYS path rewriting.

### Changed

- `AGENTS.md`: "Shell commands on Windows" now requires a script file for nested or remote commands, message files for `git`/`gh`, LF scripts from a Linux checkout, and `MSYS_NO_PATHCONV=1` for Unix paths passed to Windows executables. A quote or escape failure means switch to a file.
- `scripts/Test-ShellSyntax.ps1`: structural checks sit on top of the parse check. `-Hook` blocks those hits for Claude Code. `-CursorHook` returns allow/deny JSON and fails open.

### Added

- `scripts/Test-ShellSyntax.Fixtures.ps1`: allow/deny cases for each structural pattern, run under Windows PowerShell 5.1.
- Windows CI job runs those fixtures. The Ubuntu job still runs `scripts/check_rules.py`.

## 3.1.0

Shell-syntax guardrails, from an analysis of shell parse errors across Codex, Claude Code, and Antigravity transcripts on two Windows PCs (most common: bash brace expansion and heredocs in PowerShell, unquoted `|`, `&&`/`||` in PowerShell 5.1, nested quoting across powershell/wsl/ssh/bash -c, CRLF in `.sh`).

### Added

- `AGENTS.md`: "Shell commands on Windows" section (PowerShell default, no `&&`/`||` in 5.1, no bash-isms or brace expansion in PowerShell, `rg -g '<glob>'`, script files instead of nested/multi-line inline commands, single quotes, LF `.sh`).
- `scripts/Test-ShellSyntax.ps1`: parse-only pre-check (PowerShell parser, `bash -n`), with an optional `-Hook` mode for Claude Code PreToolUse that blocks only definite parse errors.
- `.gitattributes`: `*.sh text eol=lf`.

### Changed

- `AGENTS.md` size budget raised from 3,000 to 4,000 characters (`scripts/check_rules.py`, README).

## 3.0.0

Distilled from a repo-installable handoff kit into a standalone global ruleset, recalibrating rules the 2.3 streamlining had over-relaxed.

### Changed

- `AGENTS.md` rewritten to ~2,500 characters of invariants with no references to kit files.
- Git: local ops, pushes, PRs, and merges (including to `main`) stay autonomous; `reset --hard`, `clean -f`, discarding uncommitted work, force-pushing shared branches, and release tags require asking.
- Restored cheap guardrails: exact-path staging (no `git add .`/`-A`), branch for non-trivial or multi-file work, `WIP:` prefix for incomplete checkpoints, scope rule (no unrelated refactors, reformatting, or lockfile churn), and a progress-based debug-loop breaker (stop after two consecutive attempts with the same root error or no diagnostic progress).
- Shims no longer mention `docs/handoffs/`; Cursor shim renamed to `.cursor/rules/agents.mdc`.

### Added

- One-line opt-in handoff rule: when multi-session work stops unfinished, leave a replace-style note (goal, decisions, blockers, next step) in the PR description or `HANDOFF.md`; delete it when the work lands.

### Removed

- The handoff framework: `docs/handoffs/` (policy docs, templates, branch records, archive, platform matrix) and `scripts/validate_handoffs.py`.
- `scripts/context_probe.py`, `scripts/compact_check.py`, `scripts/install_kit.py`, and their test suite; replaced by `scripts/check_rules.py`. Install is now "copy `AGENTS.md` and the shims you use".
- Model-switch gate, stash rules, and temporary-artifact cleanup ceremony (already relaxed in 2.3).

## 2.3.1 and earlier

The repo-installable handoff-kit era. Full notes: `git show 05f49f0:CHANGELOG.md`.
