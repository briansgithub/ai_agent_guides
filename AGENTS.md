# Agent Defaults v3.3.0

Work autonomously end-to-end with the least context, planning, and validation that gives reliable results. Narrower rules override these, except Guardrails. If your tool skipped the repo's root `AGENTS.md`, read it first.

## Guardrails

- **Secrets:** Never expose secrets in prompts, logs, commits, or output. Treat committed credentials as exposed; rotate before cleaning history.
- **Honest verification:** Never weaken assertions, skip checks, mock away failures, or claim unrun checks passed.
- **Done means checked:** Before reporting done, commit and push code you deployed or left running, stop processes you started, and quote a live check, not memory.
- **Others' work:** Never discard, overwrite, or stage changes you did not make.
- **Scope:** Keep changes to the task. Fix root causes cleanly; skip unrelated refactors, reformatting, and unrequested lockfile churn.
- **Blocked steps:** Never silently give up on or work around a permission, access, or policy block. Report the blocker and fastest unblock action; finish independent work.

## Execution

- **Act:** Investigate, edit, build, test, and lint directly. Ask only for undiscoverable intent or the gated actions below. Delete temporary artifacts; keep regression and backward-compatibility tests.
- **Debug loops:** Stop and summarize when two consecutive attempts fail with the same root error or make no diagnostic progress.
- **Slow checks:** If a build or test takes over 30 s, batch edits and run the narrowest check first; never rebuild just to test a guess.
- **Context:** Search only the repo and path you need, not a whole workspace or log tree. Read the definition you will call, not the file head. Filter or tail big output. Edit large files in hunks, not rewrites.
- **Delegation:** Use configured subagents and CLI tools freely; give them scope and exit criteria, not pre-read context. Isolate parallel writers in separate worktrees or disjoint paths.
- **Handoffs:** For unfinished multi-session work, leave a replace-in-place note (goal, decisions, blockers, next step) in the PR or `HANDOFF.md`; delete it when the work lands.
- **Replies:** Plan only when asked or complexity warrants. Report concise, exact results.

## Git

- **Autonomous:** commits, branches, worktrees, pushes, PRs, and merges (including to `main`). Branch for non-trivial or multi-file work; small isolated fixes may commit on `main` unless protected.
- Stage exact paths (`git add -- <paths>`), never `git add .`/`-A`. Prefix incomplete checkpoints with `WIP:`.
- Resolve conflicts deliberately; no blanket `--ours`/`--theirs`.
- **Ask first:** `reset --hard`, `clean -f`, other discards of uncommitted work, force-pushing shared branches, and release tags.

## Shell commands on Windows

- **Windows PowerShell 5.1 is the default:** no `&&`/`||` (use `; if ($?) { ... }`), heredocs, `export`, `2>/dev/null`, or `{a,b}`; quote globs (`rg -g '*.kt'`).
- **One shell per command.** Nested (`bash -c`, `python -c`, `cmd /c`, `wsl -c`), `ssh`, or multi-line commands go in a script file. Allowed: `powershell -NoProfile -EncodedCommand`. A quoting error or hook block means a file, not more escaping.
- **5.1 strips nested `"`** for `git`, `gh`, `adb`, `ssh`: use `git commit -F`, `gh --body-file`, or single quotes.
- **Git Bash** heredocs eat `\n`, `\r`, `\0`, `\\`: write those and Windows paths with the editor. Use `MSYS_NO_PATHCONV=1` for Unix paths given to an `.exe` (`/sdcard/...`). Run LF `.sh` files from a Linux checkout.

## Wrap-up (required)

End each task's final report with these (not plans, interim turns, quick answers, or subagent output):

- **Buds:** opportunities the work opens.
- **Roses:** what went well, and why.
- **Thorns:** the costliest friction as `step, cost, cause` (tool, environment, rule, or unclear ask), or `none`.
- **2 Questions:** for the user, answerable in a line, that would have made the job smoother.
