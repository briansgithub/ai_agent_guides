# Agent Guides

A small, portable `AGENTS.md` ruleset for coding agents (Claude, Codex, Gemini, and others), plus one-line pointer shims for tools that read their own rule file. Version: [VERSION](VERSION); changes: [CHANGELOG.md](CHANGELOG.md); why each rule exists: [RATIONALE.md](RATIONALE.md).

## Design

- **Small on purpose.** Every line is loaded into every session, so `AGENTS.md` stays under 4,000 characters of invariants, one rule in and one out. Shorter rulesets are followed more reliably.
- **High autonomy, cheap guardrails.** Agents act without routine approval but keep secrets, honest verification, scope, exact-path staging, a progress-based debug-loop breaker, and an ask-first gate for destructive Git actions and release tags.
- **Enforce before you write prose.** Prefer an environment fix, then a hook or CI check, then a repo or workspace rule; a global rule is the last resort.
- **Three layers.** Global defaults (this file), a workspace file for one machine's setup (for example `Desktop/Projects/AGENTS.md`), and each repo's root `AGENTS.md`. Narrower layers override the global one, except its Guardrails.
- **One source.** Tool-specific files override `AGENTS.md` in clients that read both, so each shim only points at it and never restates rules.

## Use

- **Globally (Windows):** run `scripts/install.ps1`. It reads `AGENTS.md` and the helper scripts from committed `main` (never the working tree, so branches and unmerged edits do not go live), copies them to `%USERPROFILE%\.agents\`, and generates each tool's entry point: user-level imports in `~/.claude/CLAUDE.md`, a full copy of the global and workspace rules in `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, and `~/.cursor/rules/ai-agent-guides.mdc`, and the Claude Code and Cursor shell hooks pointed at the installed checker. Changed files are backed up as `<file>.bak-yyyyMMdd`.
  - `-WhatIf` shows the writes; `-Verify` exits 1 if anything installed differs from `main`.
  - On the machine where you merge: `-GitHook` re-installs whenever `main` moves. On every machine: `-DailyTask` re-installs daily, which also picks up workspace-file edits; `-WeeklyReport` schedules the thorn report.
- **In a repository:** keep repo-specific rules in its root `AGENTS.md`, and add only the shims your tools need (for Claude Code, a `CLAUDE.md` containing `@AGENTS.md`; Claude Code does not read `AGENTS.md` by itself).

## Entry points

| Path | Tool |
|---|---|
| `AGENTS.md` | **authoritative** — Codex, OpenCode, Zed, Cursor, VS Code chat, Grok CLI (xAI) |
| `CLAUDE.md` | Claude Code, VS Code chat |
| `GEMINI.md` | Gemini CLI, Antigravity, Gemini Code Assist, Android Studio |
| `.cursor/rules/agents.mdc` | Cursor, including Grok in Cursor |
| `.grok/rules/agents.md` | Grok CLI (xAI) |
| `.grok/GROK.md` | community grok-cli |
| `.github/copilot-instructions.md` | GitHub Copilot |
| `.clinerules` | Cline |
| `.windsurfrules` | Windsurf |
| `.rules` | Zed |
| `CONVENTIONS.md` | Aider |
| `.junie/guidelines.md` | JetBrains Junie |
| `.amazonq/rules/agents.md` | Amazon Q Developer |
| `.roo/rules/agents.md` | Roo Code |
| `best_practices.md` | Qodo |
| `QWEN.md`, `AGENT.md`, `.trae/rules/project_rules.md`, `.idx/airules.md`, `.kilocode/rules/agents.md` | Qwen, Amp, Trae, Firebase Studio, Kilo |

Shims are discovered relative to the workspace a tool opens; unsupported conventions stay inert.

## Check

```bash
python scripts/check_rules.py
```

Enforces the size budgets (`AGENTS.md` ≤ 4,000 chars, shims ≤ 300), that the H1 carries the version in `VERSION`, that `AGENTS.md` names no repo-relative paths, that every shim points at `AGENTS.md` and is listed above, and that no machine-local paths leak into the shipped rules. CI runs it on every push, plus the Windows tests below.

- `scripts/install.Tests.ps1` runs the installer against a throwaway home folder and a temp clone.
- `scripts/Test-RuleLoading.ps1` asks each installed agent CLI (Claude, Antigravity `agy`, `cursor-agent`, Codex) for the headings in its context and reports which layers (global, workspace, repo) it actually loaded. Claude is judged from its transcript. Run it after changing how rules are installed; each probe costs a little quota.
- `scripts/thorn_report.py` tallies wrap-ups from Claude, Antigravity, and Codex history: compliance, wrap-ups per session, length, and `step, cost, cause` thorns. Reports go to `%USERPROFILE%\.agents\reports\` and are never committed.
- `scripts/Test-ShellSyntax.ps1` pre-checks PowerShell and bash (`-Command`, `-CommandFile`, or `-File`; `-Shell bash` uses `bash -n`) and rejects nested inline shells, PowerShell 5.1 nested quotes, Git Bash heredoc escapes, CRLF shell scripts, and MSYS path rewriting. `-Hook` is the Claude Code PreToolUse hook (exit 2 on a definite hit, otherwise fail open). `-CursorHook` prints allow/deny JSON for a Cursor `beforeShellExecution` hook and always exits 0. Fixtures: `scripts/Test-ShellSyntax.Fixtures.ps1`, under Windows PowerShell 5.1 and, when present, pwsh.
