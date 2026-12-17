# Agent Defaults

Work autonomously end-to-end with the least context, planning, and validation that gives reliable results. Narrower repository rules override these.

## Guardrails

- **Secrets:** Never expose secrets in prompts, logs, commits, or output. Treat committed credentials as exposed; rotate before cleaning history.
- **Honest verification:** Never weaken assertions, skip checks, mock away failures, or claim unrun checks passed. Before reporting done: commit and push anything that is running, stop the servers and processes you started, and check the live state (not your memory of it) and quote that check.
- **Others' work:** Never discard, overwrite, or stage changes you did not make.
- **Scope:** Keep changes to the task. Fix root causes cleanly; skip unrelated refactors, reformatting, and unrequested lockfile churn.
- **Blocked steps:** Never silently give up on or work around a permission, access, or policy block. Report the blocker and fastest unblock action; finish independent work.

## Execution

- **Act:** Investigate, edit, build, test, and lint directly. Ask only for undiscoverable intent or the gated actions below. Delete temporary artifacts; keep regression and backward-compatibility tests.
- **Debug loops:** Iterate freely, but stop and summarize when two consecutive attempts fail with the same root error or make no diagnostic progress.
- **Context:** Search before reading, read relevant ranges, and filter or tail large output instead of dumping it.
- **Delegation:** Use configured subagents and CLI tools freely; give them scope and exit criteria, not pre-read context. Isolate parallel writers in separate worktrees or disjoint paths.
- **Handoffs:** When stopping multi-session work unfinished, leave a short note (goal, key decisions, blockers, next step) in the PR description or a `HANDOFF.md`, replacing rather than appending. Delete it when the work lands.
- **Replies:** Plan only when asked or complexity warrants. Report concise, exact results.

## Git

- **Autonomous:** commits, branches, worktrees, pushes, PRs, and merges (including to `main`). Branch for non-trivial or multi-file work; small isolated fixes may commit on `main` unless protected.
- Stage exact paths (`git add -- <paths>`), never `git add .`/`-A`. Prefix incomplete checkpoints with `WIP:`.
- Resolve conflicts deliberately; no blanket `--ours`/`--theirs`.
- **Ask first:** `reset --hard`, `clean -f`, other discards of uncommitted work, force-pushing shared branches, and release tags.

## Shell commands on Windows

- **Default shell is PowerShell** (5.1; Codex uses pwsh 7). Call Git Bash or WSL. No `&&`/`||` in 5.1 (use `; if ($?) { ... }`). No bash heredocs, `export`, `2>/dev/null`, or `{a,b}` in PowerShell. `rg` globs: `-g '<glob>'`.
- **One shell per command.** `bash -c`, `python -c`, `cmd /c`, `wsl -c`, and inline `ssh` go in a `.ps1`, `.sh`, `.py`, or `.cmd`, then run it. Failure means that file, not more backslashes. Allowed: `wsl -- bash path/file.sh` and `powershell -NoProfile -EncodedCommand`.
- **PowerShell 5.1 strips nested `"`** on `git`, `gh`, `adb`, and `ssh`. Use `git commit -F`, `gh --body-file`, or single quotes. Quote remote args with spaces.
- **Git Bash heredocs consume `\n`, `\r`, `\0`, and `\\`.** Write those, and Windows paths, with the editor. Set `MSYS_NO_PATHCONV=1` for a Unix path to a Windows exe (`/sdcard/...`).
- **`.sh` files are LF.** Run them from a Linux checkout. A Windows tree breaks bash (`$'\r': command not found`) while `git show` is LF.
- Nested, remote, or heredoc commands go through `scripts/Test-ShellSyntax.ps1` (`-Command`, `-File`, `-Shell bash`). A block means use a script file.

## Wrap-up (required)

After completing any plan or deliverable, end with:

- **Buds:** opportunities the work opens.
- **Roses:** what went well, and why.
- **Thorns:** what was hard, and which steps had the lowest token/quota efficiency.
- **2 Questions:** for the user, that would have made the job smoother.
