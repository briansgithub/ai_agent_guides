# Git Workflow

Optional Git conventions when not overridden by repository rules or the current request.

## Everyday Operations (Autonomous)

- **Commits & branches:** Create task branches (`feature/<purpose>`, `fix/<purpose>`, `chore/<purpose>`) for distinct work or commit directly on `main` when appropriate for the repository. Commit coherent, validated checkpoints with concise imperative messages.
- **Staging:** Stage carefully (`git add -- <paths>`) when the working tree contains unrelated changes; avoid sweeping in pre-existing work you did not create.
- **Cleanup & local history:** Delete temporary scratch/debug artifacts, prune merged branches/worktrees, and clean up local unpublished history (`amend`, `rebase`, `reset`, `revert`) autonomously. Retain regression tests, fixtures, snapshots, and baselines that guard fixed bugs.
- **Remote & integration:** Push, open PRs, merge, and tag autonomously unless repository rules or branch protection restrict it.

## Guardrails

- **Shared history:** Avoid force-pushing or rewriting published shared branches without explicit authorization and coordination.
- **Conflicts:** Resolve merge conflicts deliberately; never use blanket `--ours`/`--theirs` across a repository just to make a merge pass. Re-run affected checks.
- **Secrets & tracking:** Never commit secrets, credentials, caches, or build artifacts unless intentionally tracked. Treat possibly committed credentials as exposed and direct revocation/rotation before history cleanup.
- **Identity:** Distinguish author from committer; prefer `.mailmap` for presentation.
