# Global IDE rule locations (this account)

The kit lives in the `ai_agent_guides` checkouts under Projects, not on the Desktop:

- MACHINE1: `H:\Desktop\projects\ai_agent_guides`
- BigBoy: `C:\Users\user1\Desktop\Projects\ai_agent_guides`

Desktop copies of the repo (and MACHINE1's old `AI IDE Agent Instructions` shortcut folder) were removed on 2026-11-30. Point every client at the Projects `AGENTS.md`. After a pointer change, reload the window or restart the app and do a small rule-following smoke test.

## Pointers already installed

These are files or symlinks, not in-app settings that have to be pasted by hand:

| Client | MACHINE1 | BigBoy |
| --- | --- | --- |
| Codex CLI | `%USERPROFILE%\.codex\AGENTS.md` symlink to the Projects `AGENTS.md`; `global_instructions` in `%USERPROFILE%\.codex\config.toml`; allow rules in `%USERPROFILE%\.codex\rules\default.rules` | `%USERPROFILE%\.codex\AGENTS.md` symlink to the Projects `AGENTS.md` |
| Claude Code | `%USERPROFILE%\.claude\CLAUDE.md` is `@H:/Desktop/projects/ai_agent_guides/AGENTS.md` | `%USERPROFILE%\.claude\CLAUDE.md` is `@C:/Users/user1/Desktop/Projects/ai_agent_guides/AGENTS.md` |
| Gemini CLI / Antigravity / Gemini Code Assist | `%USERPROFILE%\.gemini\GEMINI.md` points at the MACHINE1 Projects tree; VS Code User Settings `geminicodeassist.customCommands.rules` uses the same path | No `GEMINI.md` or VS Code rules path was present |
| Cursor | `%USERPROFILE%\.cursor\rules\ai-agent-guides.mdc` (`alwaysApply`) points at the MACHINE1 Projects `AGENTS.md`. Cursor Settings → Rules → User Rules is empty; the file is the live rule. | Same filename, pointing at the BigBoy Projects `AGENTS.md`. BigBoy also has `%USERPROFILE%\.cursor\rules\admin-shell.mdc`, which now describes `admin-exec.cmd` (see below). |
| Grok CLI | `%USERPROFILE%\.grok\AGENTS.md` and `GROK.md` point at the MACHINE1 Projects `AGENTS.md` | No Grok pointer files were present |

On BigBoy, administrative commands go through `C:\Users\user1\Desktop\Projects\system-scripts\machines\bigboy\admin-exec\admin-exec.cmd` (shim: `%LOCALAPPDATA%\BigBoy\admin-exec.cmd`), matching root `AGENTS.md`.

## What to confirm in each IDE

Reload or restart after these path changes, then:

- Cursor: reload the window. If a recent/additional project still lists the old Desktop folder, remove it from the sidebar. Do not hand-edit Cursor's SQLite state database.
- Claude Code: open the Projects checkout once and accept the trust dialog if shown. Do not hand-edit `.claude.json`.
- Codex: confirm the GUI Global instructions field (if shown) matches the Projects path; it is the same `config.toml` key.
- VS Code / Gemini Code Assist (MACHINE1): Preferences → Open User Settings (JSON) and confirm `geminicodeassist.customCommands.rules`.
- Antigravity and Gemini CLI (MACHINE1): they follow `GEMINI.md`.
- Android Studio: File → Settings → Tools → AI → Prompt Library is this IDE's own store; this kit does not keep prompts there. `GEMINI.md` is the documented pointer.
- Grok CLI (MACHINE1): restart if it was running.

Workspace-relative files such as `CLAUDE.md` and `.cursor/rules/` inside *other* repos are unchanged; this document is only for user-global pointers.
