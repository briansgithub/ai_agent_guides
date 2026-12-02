# Git Workflow and Commit Policy

Follow these defaults unless the user's current request or a narrower repository policy says otherwise. A filled standing grant in `REPOSITORY.md` counts as prior authorization only when the action, resolved targets, and conditions match exactly; a blank, example, or ambiguous entry grants nothing. A current request may narrow or revoke a grant. Words such as “finish,” “clean up,” “sync,” or “commit” alone are not deletion or history-rewrite authorization.

## 1. Inspect and protect

1. For direct local work, start with `git status --short --branch` and inspect the relevant diff before editing. When immediately delegating a self-contained task to a configured worker that runs inside the workspace, skip duplicate coordinator `git status` and file reads—let the worker inspect its checkout.
2. Treat every pre-existing change as someone else's work until proven otherwise. Never overwrite, restore, stash, stage, or commit unrelated paths.
3. Use `git diff --stat` before a full diff, scope commands with `-- <paths>`, and inspect `git diff --cached` before committing.
4. Never commit secrets, credentials, machine-local configuration, build products, generated artifacts, or large binaries unless the repository intentionally tracks them.

## 2. Branch by default

1. Keep the default branch for integration. Start new features on `feature/<purpose>`, fixes on `fix/<purpose>`, and maintenance on `chore/<purpose>` unless the repository defines another pattern. In repositories without `REPOSITORY.md` where the user is actively working on `main` (or `main` already has dirty WIP), respect the active branch or ask before switching away from dirty work.
2. Use one branch for one coherent purpose. Create a new branch autonomously when starting distinct work; do not mix unrelated changes to avoid another branch. When running as an ephemeral worker inside a worktree/branch already assigned by a coordinator or orchestration harness, work directly in that assigned branch instead of creating nested branches.
3. Start from the correct base. Distinguish local branches, remote-tracking refs, and actual remote branches: run `git fetch` and inspect upstream/divergence before drawing conclusions about the server or integrating remote changes. Rejected pushes signal other work, not barriers to bypass.
4. Use a separate external worktree (sibling or harness-managed external root) for concurrent writing agents. Never nest a worktree inside a repository or switch/repurpose another agent's branch or dirty checkout.

## 3. Stage narrowly

1. Stage exact owned paths with `git add -- <paths>`. Avoid `git add .` or `git add -A` when the tree contains unrelated changes.
2. Review the staged names and diff. Split unrelated or independently reversible changes into separate commits.
3. Preserve useful formatting and line endings; avoid drive-by reformatting, generated churn, or dependency-lock changes unrelated to the task.

## 4. Commit automatically

Normal additive commits on the current task branch are standing-authorized. Do not ask for permission each time.

Commit after a reasonable checkpoint: the requested change or a coherent milestone is complete, the smallest relevant checks pass or limitations are recorded, conflicts are resolved, and the staged diff contains only intended files. Also make a recoverable WIP commit before long idle periods, handoffs, or risky experiments when losing the work would be costly.

Do not create a commit for read-only work, no-op sessions, every prompt, or an incoherent failed attempt. Do not hide known failures in an ordinary completion commit; use a clearly labeled `WIP:` commit only when recoverability justifies it.

Use a concise imperative subject that describes the outcome. Add a body when the reason, risk, migration, or verification is not obvious. After committing, report the commit ID and run `git status --short --branch` once.

## 5. Require explicit authorization for destructive or ancestry-changing Git

Do not perform any of the following without current explicit authorization or an exact standing grant for the operation and target:

- Delete tracked files or directories, branches, tags, remotes, worktrees, stashes, refs, or reflog entries. This includes `git rm`, `git clean`, `git branch -d/-D`, `git tag -d`, `git stash drop/clear`, `git worktree remove/prune`, and remote branch deletion.
- Discard or replace uncommitted work with `restore`, `checkout --`, `reset`, clean operations, or equivalent filesystem actions.
- Rewrite, remove, reorder, or transplant history with `commit --amend`, rebase, reset, revert, cherry-pick, filter tools, replace refs, reflog expiration, aggressive pruning, or similar operations.
- Force-update refs with `push --force`, `--force-with-lease`, non-fast-forward pushes, or refspec deletion.
- Bypass safeguards such as hooks or signing requirements.

A normal new commit is the explicit exception: it appends history and is autonomous under section 4. Creating a task branch is also autonomous. An orchestrator/harness may also clean up a disposable ephemeral worktree it created for the current task once the work is already merged, read-only, or explicitly abandoned and no unmerged unique work remains. Push, PR creation, merge into the default branch, release/tag creation, durable branch/worktree deletion, and remote changes remain authorization-gated unless `REPOSITORY.md` contains a matching standing grant.

## 6. Integrate and recover safely

1. Choose integration by ownership and history shape: merges are not inherently mistakes; rebase only unpublished private work when authorized; squash logical changes without erasing valuable steps; analyze dependencies and duplicate patches before cherry-picking. Explain history-shape tradeoffs when they affect collaboration.
2. Resolve conflicts deliberately; never choose “ours” or “theirs” across the repository merely to make a merge pass. Re-run affected checks.
3. Prefer additional corrective commits over rewriting published history. When history changes are explicitly authorized, amend/reset only private unpublished work and revert shared commits; unstage while preserving working content.
4. Force-pushing shared branches, rebasing shared commits, or overwriting remote history requires explicit authorization, current remote verification, a recovery plan, and collaborator coordination.
5. Before any authorized cleanup, verify the feature tip is reachable from the intended default branch and that no dirty or unique work remains.
6. Keep a pushed-but-unmerged branch. Deletion is a separate authorized action, never an automatic consequence of completion or push.
7. Recommend repo-wide history rewriting only as a coordinated last-resort migration: define the problem, measure benefit, inventory paths/renames, branches, tags, PRs, releases, forks, caches, worktrees, and clones; preserve a recovery copy, rehearse in an isolated clone, verify, and give explicit instructions so old clones do not reintroduce old history. Prevent non-sensitive bloat forward unless measured costs justify disruption.
8. Distinguish author from committer; confirm identity ownership before consolidating identities, and prefer `.mailmap` for presentation.

## 7. Files, ignores, secrets, PRs, and releases

1. **Tracking classification:** Source, tests, schemas, migrations, build definitions, lockfiles, intentional fixtures, config examples, and maintained tools normally belong in Git; installed dependencies, caches, build products, local databases, process state, ordinary logs, diagnostic exports, credentials, and machine-local settings normally do not.
2. **Generated files and large datasets:** Establish producers, consumers, authority, reproducibility, update frequency, licensing, reviewability, and offline needs before adding or removing. Names like `temp`, `trash`, `archive`, `generated`, or `debug` never prove disposability.
3. **Ignores and untracking:** `.gitignore` prevents accidental untracked selection; it does not untrack tracked files or erase history. Before making tracked content local-only, confirm producers/consumers and clean-checkout behavior, add precise ignores (never broad patterns hiding source/fixtures/config), and validate.
4. **Secret exposure:** Never expose secrets in prompts, logs, tool output, issues/comments, commit messages, shell history, or commands. Treat possibly committed credentials as exposed; direct revocation/rotation before history cleanup without repeating secret values. Removal or ignores prevent recurrence, not prior exposure.
5. **PRs:** Make PRs testable proposals covering problem, behavior, validation, and risks. Review actual diffs, update descriptions with scope, and validate the exact proposed revision. Workflow files do not prove host branch protection or required-check settings.
6. **Releases:** Link releases to immutable source, artifact/build, checks, platform, distribution event, and stable release ref. Branch names and build numbers alone are incomplete provenance.

## 8. Clean temporary artifacts with confirmation

A request such as “clean up” authorizes a bounded inventory and recommendation, not deletion. Find candidates locally, group them by purpose, and ask for confirmation before deleting anything. A matching `REPOSITORY.md` cleanup grant may supply that confirmation in advance, but the inventory, target recheck, durable note, and validation below still apply.

Classify a file as disposable only when both are highly likely:

- It is temporary debug, scratch, research, experiment, generated diagnostic, or one-off testing material that is not part of the final deliverable.
- It will not provide future implementation, operational, audit, reproduction, or maintenance value.

Do **not** classify regression assets as temporary merely because they were created while debugging. Keep tests, fixtures, snapshots, scripts, and baselines that verify a fixed bug, confirm previously implemented behavior, prevent recurrence, or improve backward compatibility. If coverage is genuinely duplicated, recommend consolidation separately; deletion still requires exact authorization and equivalent retained coverage.

Before confirmation, provide:

1. Exact paths or tightly bounded patterns, separated into tracked, untracked, and ignored files.
2. Each group’s original purpose and why it is unlikely to be needed again.
3. Any residual value, dependency/reference check, recovery option, and relevant validation to run afterward.
4. Where the durable deletion note will be recorded.

After exact confirmation:

1. Recheck the resolved targets and delete only those approved. A changed or expanded list needs new confirmation.
2. Record a concise durable note in the active handoff/history or the repository's existing decision log. Include the date, grouped paths, original purpose, reason for deletion, and any retained conclusion or replacement. Do not preserve secrets or bulky deleted contents in the note.
3. Run `git status --short --branch`, search for broken references when relevant, and run the smallest check covering the cleanup.
4. Automatically commit tracked deletions and the durable note as one coherent cleanup checkpoint. Report separately any confirmed untracked/ignored deletions that Git cannot record.
