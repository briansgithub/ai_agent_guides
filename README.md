# Agent Guides

A small, portable `AGENTS.md` ruleset for coding agents (Claude, Codex, Gemini, and others), plus one-line pointer shims for tools that read their own rule file. Version: [VERSION](VERSION); changes: [CHANGELOG.md](CHANGELOG.md).

## Design

- **Small on purpose.** Every line is loaded into every session, so `AGENTS.md` stays under 3,000 characters of invariants. Shorter rulesets are followed more reliably.
- **High autonomy, cheap guardrails.** Agents act without routine approval but keep secrets, honest verification, scope, exact-path staging, a progress-based debug-loop breaker, and an ask-first gate for destructive Git actions and release tags.
- **One source.** Tool-specific files override `AGENTS.md` in clients that read both, so each shim only points at it and never restates rules.

## Use

- **Globally:** point your tool's user-level instructions at this `AGENTS.md` (e.g. `@/path/to/AGENTS.md` in `~/.claude/CLAUDE.md`).
- **In a repository:** copy `AGENTS.md` and only the shims your tools need. Add repo-specific rules below the defaults or in a narrower file; narrower rules win.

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

Shims are discovered relative to the workspace a tool opens; unsupported conventions stay inert. Verify a new client with a small rule-following smoke task.

## Check

```bash
python scripts/check_rules.py
```

Enforces the size budgets (`AGENTS.md` ≤ 4,000 chars, shims ≤ 300), that every shim points at `AGENTS.md` and is listed above, and that no machine-local paths leak into the shipped rules. CI runs it on every push.

`scripts/Test-ShellSyntax.ps1` pre-checks PowerShell and bash (`-Command`, `-CommandFile`, or `-File`; `-Shell bash` uses `bash -n`) and rejects nested inline shells, PowerShell 5.1 nested quotes, Git Bash heredoc escapes, CRLF shell scripts, and MSYS path rewriting. `-Hook` is the Claude Code PreToolUse hook (exit 2 on a definite hit, otherwise fail open). `-CursorHook` prints allow/deny JSON for a Cursor `beforeShellExecution` hook and always exits 0. Fixtures: `scripts/Test-ShellSyntax.Fixtures.ps1` under Windows PowerShell 5.1.
