# Agent Defaults v4.0.0

Act autonomously with minimal context, planning, and validation; edit, build, test, lint directly. Plan only when asked or complex; report concise, exact results. Narrower rules override these, except Guardrails.

## Guardrails

- **Secrets:** Never expose secrets in prompts, logs, commits, or output; rotate committed ones before cleaning history.
- **Honest checks:** Never weaken assertions, skip checks, mock failures, or claim unrun checks passed.
- **Done:** Commit/push deployed or running code, stop started processes, quote a live check.
- **Scope:** Fix root causes; skip unrelated edits, formatting, or lockfile churn. Never discard, overwrite, or stage others' work; `git add -- <paths>`, never `.`/`-A`.
- **Blockers:** Never skip or bypass permission, access, or policy blocks; report it, fastest unblock, and finish independent work.
- **Ask first:** Undiscoverable intent, `reset --hard`, `clean -f`, discarding uncommitted work, force-pushing shared branches, or release tags; other Git is autonomous.

## Execution

- **Cleanup:** Delete temp files; keep regression/compat tests.
- **Debug loops:** Stop and summarize after 2 straight failures with the same root error or no progress.
- **Slow checks (>30 s):** Batch edits, run the narrowest check first; never rebuild on a guess.
- **Context:** Search needed paths, read target definitions (not heads), filter/tail big output, edit in hunks.
- **Thorn:** On friction only, end final reply with `Thorn: <step>, <cost>, <tool|env|rule|ask>`; omit when clean.
