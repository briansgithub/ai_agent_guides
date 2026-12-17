# Agent Guides

A lean, OS-agnostic `AGENTS.md` core ruleset for coding agents (prioritizing Antigravity, Cursor, and Grok Bot / Grok Build, with lightweight compatibility for Claude Code, Android Studio, Codex, and others), plus on-demand situational modules in `rules/` and minimal pointer shims for tools that read their own rule file. Version: [VERSION](VERSION); changes: [CHANGELOG.md](CHANGELOG.md); why each rule exists: [RATIONALE.md](RATIONALE.md).

## Design

- **Lean core, on-demand details.** `AGENTS.md` is loaded into every session (including cloud/Linux agents), so it stays OS-agnostic and under 1,600 chars of invariants, one rule in and one out. Situational guidance lives in `rules/*.md` (≤ 1,200 chars each) so progressive-disclosure clients load only a one-line description until needed.
- **High autonomy, cheap guardrails.** Agents act without routine approval while keeping secrets hygiene, honest verification, done-means-checked, scope/others' work protection, exact-path staging, a 2-failure debug-loop breaker, >30 s slow-check batching, and an ask-first gate for destructive Git actions and release tags.
- **Enforce before you write prose.** Prefer an environment fix, then a hook or CI check, then a repo or workspace rule; a global rule is the last resort.
- **Three layers.** Global defaults (`AGENTS.md`), a workspace file for one machine's setup (for example `Desktop/Projects/AGENTS.md`), and each repo's root `AGENTS.md`. Narrower layers override the global one, except its Guardrails.
- **Zero-noise wrap-up.** Clean tasks omit wrap-ups entirely; when friction occurs, the agent appends one `Thorn: <step>, <cost>, <tool|env|rule|ask>` line. The legacy four-bullet format stays available as a manual opt-in module.
- **One source.** Shims only point at `AGENTS.md` and never restate rules.

## Modular rules (`rules/`)

| Path | Trigger | Purpose |
|---|---|---|
| `rules/windows-shell.md` | `model_decision` | PowerShell 5.1 and Git Bash syntax, quoting, and script-file rules on Windows |
| `rules/git-workflow.md` | `model_decision` | Branching, exact-path staging, `WIP:` checkpoints, and conflict resolution |
| `rules/multi-session.md` | `model_decision` | Subagent/tool delegation and unfinished multi-session handoffs |
| `rules/wrap-up-full.md` | `manual` | Optional opt-in full 4-bullet wrap-up (`Buds`, `Roses`, `Thorns`, `2 Questions`) |

## Use

- **Globally (Windows):** run `scripts/install.ps1`. It reads `AGENTS.md`, `rules/*.md`, and the helper scripts from committed `main` (never the working tree, so branches and unmerged edits do not go live), copies the core and scripts to `%USERPROFILE%\.agents\`, and generates each tool's entry points (skipping tools whose folder does not exist; backing up changed files once a day as `<file>.bak-yyyyMMdd`):
  - **Antigravity:** slim `~/.gemini/GEMINI.md` (core only—workspace rules are not appended, avoiding double injection by Antigravity's cumulative loader) plus `~/.gemini/config/rules/ai-agent-guides-*.md` with exact snake_case `trigger: model_decision` (or `trigger: manual` for `wrap-up-full`) and `description:`.
  - **Cursor:** slim `~/.cursor/rules/ai-agent-guides.mdc` (`alwaysApply: true`, core only), a separate `~/.cursor/rules/ai-agent-guides-workspace.mdc` (`alwaysApply: false` + `description:` for "Apply Intelligently" when a workspace file exists, keeping workspace rules reachable in child repos without duplicating them when opening the parent folder; pass `-CursorWorkspaceAlwaysApply` on read-only mirror PCs or put a short mirror warning in **Settings → User Rules**), plus `~/.cursor/rules/ai-agent-guides-*.mdc` (`alwaysApply: false` + `description:` for situational modules; `alwaysApply: false` without `description` for `wrap-up-full` so it is "Apply Manually"), and the `beforeShellExecution` shell hook. Cursor's official global user rules live in **Settings → User Rules**—paste the lean `AGENTS.md` core there if `~/.cursor/rules/*.mdc` is not picked up across all workspaces.
  - **Grok Bot / Grok CLI:** for **Grok Bot** cloud sessions, paste only the lean `AGENTS.md` core into **Settings → General → Agent**. `install.ps1` does not write to `~/.grok/`; if you install anything for **Grok CLI** (`~/.grok/`), copy **only** the lean core—never put `rules/*.md` as plain `.md` files into `~/.grok/` or `.grok/rules/`, because Grok Terminal UI strips frontmatter and loads every `.md` file in full on every session.
  - **Claude Code:** user-level `@`imports of the lean core and workspace file in `~/.claude/CLAUDE.md`, plus the `PreToolUse` shell hook.
  - **Codex:** generated copy of core + workspace rules in `~/.codex/AGENTS.md` (Codex has no imports).
  - **Android Studio:** reads `AGENTS.md` natively; no shim or installer target needed.
  - `-WhatIf` shows the writes; `-Verify` exits 1 if anything installed differs from `main`.
  - On the machine where you merge: `-GitHook` re-installs whenever `main` moves. On every machine: `-DailyTask` re-installs daily (picking up workspace-file edits for Claude/Codex); `-WeeklyReport` schedules the thorn report.
- **In a repository:** keep repo-specific rules in its root `AGENTS.md`, and add only the shims your tools need (for Claude Code, a 1-line `CLAUDE.md` containing `@AGENTS.md`; keep it 1-line because Grok Build also reads `CLAUDE.md`). Do not add a repo-level `GEMINI.md` shim: Antigravity and Android Studio read `AGENTS.md` natively, and in Android Studio `GEMINI.md` shadows `AGENTS.md`.

## Entry points

| Path | Tool |
|---|---|
| `AGENTS.md` | **authoritative** — Antigravity, Cursor, Grok Bot / Grok Build / Grok CLI (xAI), Android Studio, Codex, OpenCode, Zed, VS Code chat |
| `CLAUDE.md` | Claude Code, VS Code chat (kept 1-line `@AGENTS.md` because Grok Build also reads it) |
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

Enforces the size budgets (`AGENTS.md` ≤ 1,600 chars, `rules/*.md` modules ≤ 1,200 chars, descriptions ≤ 160 chars, shims ≤ 300), that `AGENTS.md` H1 carries `VERSION` and stays OS-agnostic with no repo-relative paths, that `rules/*.md` files carry valid snake_case frontmatter (`trigger` and `description`), that `CLAUDE.md` is the 1-line `@AGENTS.md` pointer, that `GEMINI.md` does not exist, that every shim points at `AGENTS.md` and is listed above, and that no machine-local paths leak into shipped rules. CI runs it on every push, plus the tests below.

- `scripts/install.Tests.ps1` runs the installer against a throwaway home folder and a temp clone.
- `scripts/Test-RuleLoading.ps1` asks each installed agent CLI (Claude, Antigravity `agy`, `cursor-agent`, Codex) for the headings in its context and reports which layers (global, workspace, repo) it actually loaded. Claude is judged from its transcript. Run it after changing how rules are installed; each probe costs a little quota.
- `scripts/thorn_report.py` tallies both legacy 4-bullet wrap-ups and single-line `Thorn:` lines from Claude, Antigravity, and Codex history (mapping `env` → `environment` and `ask` → `unclear ask` for continuity). Reports go to `%USERPROFILE%\.agents\reports\` and are never committed.
- `scripts/Test-ShellSyntax.ps1` pre-checks PowerShell and bash (`-Command`, `-CommandFile`, or `-File`; `-Shell bash` uses `bash -n`) and rejects nested inline shells, PowerShell 5.1 nested quotes, Git Bash heredoc escapes, CRLF shell scripts, and MSYS path rewriting. `-Hook` is the Claude Code PreToolUse hook (exit 2 on a definite hit, otherwise fail open). `-CursorHook` prints allow/deny JSON for a Cursor `beforeShellExecution` hook and always exits 0. Fixtures: `scripts/Test-ShellSyntax.Fixtures.ps1`, under Windows PowerShell 5.1 and, when present, pwsh.
