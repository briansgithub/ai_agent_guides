# Changelog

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
