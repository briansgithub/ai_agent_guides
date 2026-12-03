# Multi-Agent Parallel Work

Use this only when two or more writing agents are active in the same repository at the same time.

## Isolation Rule

- **Do not run parallel writing agents in one shared working directory without disjoint path ownership.** Read-only researchers/verifiers may share a checkout safely.
- **Isolate parallel writers with Git worktrees:** create one external worktree per agent/branch (e.g., `git worktree add -b feature/<purpose> ../repo-wt-<slug> main`), outside the primary clone.
- Open the worktree folder as that agent's workspace instead of switching branches in a shared checkout.
- If another agent has modified an overlapping path, coordinate or merge cleanly rather than overwriting their WIP.

## Cleanup

- Remove finished worktrees (`git worktree remove <path>`) and merged branches once their work is landed or abandoned. Verify no unique unmerged work is lost before deleting a dirty worktree.
- Ephemeral delegated workers work directly in their assigned checkout/branch without handoff boilerplate.
