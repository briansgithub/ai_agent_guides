# Changelog

The kit is distributed by copying its contents into a repository root, so an
installed copy cannot be upgraded by a package manager. Record the installed
version in that repository's handoff history, and consult this file when
upgrading.

## 2.3.1

### Changed

- `MODEL_ROUTING.md` delegation guidance now says which route fits (kept out of `AGENTS.md`, which is at its 5,000-character budget): a multi-pool runner for work moved onto another provider's quota or a zero-token shell step, the host's built-in subagents for same-provider fan-out.

## 2.3.0

Makes delegation, model-routing, and multi-agent coordination rules fully tool-agnostic and adaptable across dynamic agent topologies (subagents, swarms, MCP/CLI task workers, and durable worktree branches) while optimizing token efficiency.

### Added

- Explicit distinction in `MULTI_AGENT.md`, `MASTER_HANDOFF.md`, `REPOSITORY.md`, and `README.md` between **ephemeral / orchestrator-managed workers** (working directly in harness-assigned checkouts without `docs/handoffs/` boilerplate) and **durable concurrent branches** (full sibling-worktree + mirrored branch handoffs).
- Regression test in `scripts/test_agent_tools.py` guarding shipping rules against hardcoded personal orchestrator identifiers or machine-local paths.

### Changed

- Updated `AGENTS.md` (within the strict 5,000-character low-risk budget) and `GIT_WORKFLOW.md` to scope local `git status` and pre-reads to direct work, skip duplicate coordinator reads when delegating to workspace-capable workers, prefer fresh sessions or isolated workers over appending unrelated work to bloated conversations, and offload deterministic build/test/lint checks directly to shell execution.
- Broadened `MODEL_ROUTING.md` to permit autonomous use of any already-configured runtime, subagent, MCP, or CLI delegation tool (including zero-token deterministic runners) without forcing a manual human model-switch pause, while keeping primary-session switches and unconfigured providers developer-gated.
- Clarified external worktree placement (sibling path or dedicated external harness root, never nested inside a repository) and disposable ephemeral worktree cleanup when zero unmerged unique work remains, while preserving authorization gates for default-branch merges and durable branch/worktree deletion.

## 2.2.0

Restores portability, compliance-friendly `AGENTS.md` structure, and passing self-validation; resolves cross-file rule contradictions; upgrades all three tools and adds a stdlib installer.

### Added

- `scripts/install_kit.py`: stdlib-only installer that copies only shipping kit files into a target repository, renames default-branch skeletons, and resets the active index and close ledger cleanly.
- Hard-invariant tier in `AGENTS.md` covering portable blocked-step reporting, honest verification (no assertion weakening/skipping), native-tool/host-shell discipline, and concise output calibration.
- Regression tests covering cross-doc `AGENTS.md` budget consistency, code generics in `--installed` handoffs, head+tail failure excerpts, collision-free `compact_check.py` temp directories, CRLF normalization in `validate_append_only`, `context_probe.py` fast-path/skips, and `AGENTS.md` low-risk token budget.
- Pointer shims for Grok: `.grok/rules/agents.md` for xAI Grok CLI/Build, and
  `.grok/GROK.md` for community grok-cli. Cursor Grok already used the existing
  `.cursor/rules/` pointer; official Grok also discovers `AGENTS.md`.
- Formal plans now identify the runtime-reported provider/model, route each phase
  to the least-cost capable model, and pause before a phase when a known available
  alternative is materially better. The on-demand `MODEL_ROUTING.md` policy
  defines capability classes, total-token accounting, and a developer switch gate
  without hard-coding model catalogs that will go stale.
- Normal task-branch commits and branch creation are now standing-authorized.
  `GIT_WORKFLOW.md` requires automatic coherent checkpoint commits, exact-path
  staging, narrow feature/fix/chore branches, and explicit authorization for
  deletion, discarded work, ancestry changes, pushes, PRs, and merges.
- “Clean up” now triggers an inventory and exact confirmation before disposable
  debug, research, or testing artifacts are deleted. The policy keeps regression
  and backward-compatibility coverage and records each deleted group’s purpose and
  disposition for posterity before committing the cleanup.
- Coordination now has three explicit tiers: routine branches use Git only,
  durable work adds branch records, and concurrent work adds isolated sibling
  worktrees. `--require-current-handoff` preserves strict validation where the
  records are warranted without taxing every one-line change.
- `REPOSITORY.md` now supports owner-recorded standing grants for exact actions,
  targets, and conditions such as safe task-branch pushes or bounded generated
  artifact cleanup. Missing or ambiguous grants remain deny-by-default.
- Added `PLATFORM_COMPATIBILITY.md`, a live-client smoke matrix that distinguishes
  registered instruction filenames from actually verified discovery behavior.

### Changed

- Restored the 5,000-character `AGENTS.md` budget (bringing `AGENTS.md` back to `low` token risk), restructured it into an explicit 3-tier hierarchy (Hard Invariants, Work & Context, Git & Verification, On-Demand Routing Table), removed machine-local BigBoy config and `docs/IDE_GLOBAL_RULES.md`, and moved low-frequency Git/PR/release/file-classification checklists into `docs/handoffs/GIT_WORKFLOW.md`.
- Resolved contradictions across `AGENTS.md`, `GIT_WORKFLOW.md`, `MASTER_HANDOFF.md`, and `MODEL_ROUTING.md` (`amend`/`reset`/`revert` gating, transient Git state vs. point-in-time transition snapshots, read-only `git status`, opt-in teaching vs. operational questions, and host-native subagent delegation).
- Updated `CLAUDE.md` to use native `@AGENTS.md` include syntax and tightened plain-text shims to an explicit imperative read directive.
- Upgraded `compact_check.py` (head/first-error + tail failure output, path-hashed temp log directory), `context_probe.py` (fast ASCII counting, expanded `DEFAULT_SKIPS`, `--number` on by default), and `validate_handoffs.py` (code-generic-safe `PLACEHOLDER` check, CRLF normalization in `validate_append_only`, non-hardcoded default branch in `report_parallel_state`, broader link validation).
- `MASTER_HANDOFF.md` is now a compact lifecycle router instead of repeating the
  context, validation, Git, model, and concurrency policies it links to.
- The multi-agent startup flow now fetches and inspects the base, then requires
  authorization before an explicit update; it no longer recommends implicit
  `git pull` integration.

### Clarified

- Root-level pointer shims improve discovery only when the client supports that
  convention and opens this directory as its workspace. Agents working elsewhere
  still need an installed copy or a global/user instruction pointing here.

## 2.1.0

Flattens the kit to the repository root so agent rules are discoverable without
per-tool configuration. **The install procedure changed** — see below.

### Fixed

- **No agent-instruction file was discoverable.** `AGENTS.md`, `CLAUDE.md`,
  `GEMINI.md`, `.cursor/`, and `.github/` all sat one directory below the
  repository root, where no tool looks. They are now at the root.
- **CI had never run.** GitHub only executes `<repo-root>/.github/workflows/`;
  the workflow was one level down and therefore inert.
- **`validate_append_only` had never run.** It builds paths with
  `relative_to(root)`; with `root` as the nested kit directory those paths did
  not exist in the repository, so `git show` failed and every history file was
  silently skipped. Append-only enforcement is live for the first time.
- **The validator did not know it was in a repository.** `git rev-parse
  --show-toplevel` did not match its computed root, so `in_repo` was false and
  the checked-out branch was never required to have a handoff record. The
  repository now validates itself.

### Changed

- **Install is no longer "copy this directory's contents."** That instruction is
  now actively destructive: it would drag `.git/`, `file_purposes.md`, and this
  repository's own branch records into the target, producing an install that
  *passes validation while carrying this repository's history as its own*.
  `README.md` now leads with an explicit exclusion list, and `file_purposes.md`
  carries a `Ships` column (`yes` / `no` / `seeded`) for every file.
- **`AGENTS.md` works when read from another repository.** Rules that depend on
  kit files are marked *if present* so the principle survives where the mechanism
  does not; universal rules stay unconditional. Added a precedence rule: where an
  ancestor-directory or global instruction file conflicts, follow the narrower
  repository-scoped rule and name the instruction set aside rather than silently
  choosing.
- **Default branch renamed `master` → `main`**, matching the kit's own docs,
  templates, and CI trigger.
- This repository now keeps live branch records under `docs/handoffs/`, so the
  end-to-end test is coupled to repository state: a new branch needs its records
  before the suite passes. That is the kit applying to itself.

### Added

- Per-tool shims for every known convention beyond the original five: Cline,
  Windsurf, Zed, Aider, JetBrains Junie, Amazon Q, Roo Code, Qodo, and several
  plausible-but-unverified ones. A wrong guess costs one unread 185-byte file; a
  miss means a tool silently applies no rules. Each is a pointer to `AGENTS.md`,
  never a copy — tool-specific files take precedence over `AGENTS.md` in clients
  that read both, so a pointer redirects to the single source.
- A test asserting every shim present points at `AGENTS.md` and stays under budget.
- `.claude/settings.local.json` added to `.gitignore`; it was excluded only by a
  user-level global ignore and would otherwise become tracked for a second contributor.

## 2.0.0

Corrects defects that made documented workflows fail validation, recalibrates
the context estimator against measured tokenizer output, and adds the test suite
that now covers all three tools.

### Fixed

- **Token estimates were roughly 50% high and routed on the pessimistic end.**
  Bands are now computed from a calibrated midpoint (ASCII ~4.5 characters per
  token, CJK ~1.1), measured against `cl100k_base`. Previously a CJK document of
  ~9,600 real tokens was banded `extreme`, whose documented action is to stop and
  ask the owner; ordinary English files were promoted a full band by smart quotes
  and em dashes alone.
- **Batch `TOTAL` risk used single-file thresholds.** Scanning eleven small
  documents reported `TOTAL high [chunk; justify full read]` while every file in
  the set was individually low or medium. `TOTAL` now has its own larger scale.
- **Documented history rollover names failed validation.** `HISTORY/<year>.md`
  and numbered segments such as `feature/foo.history.2.md` received the 6,000
  character handoff limit instead of the 12,000 history limit, and archive
  pairing demanded a peer named `foo.history.2.history.md`. Both forms are now
  recognised, and `MASTER_HANDOFF.md` states the naming convention explicitly.
- **The active-index regex required literal link text.** A row reading
  `[History](...)` or `[feature/foo.md](...)` was silently dropped from the
  index and surfaced later as a confusing "missing from active index" error.
  Link text is now free; only the branch name and both targets are contractual.
  The format is documented in `docs/handoffs/README.md`.
- **`compact_check.py` could not run its own documented example.** `./gradlew
  build` failed to launch and no pipeline or shell builtin was runnable. Added
  `--shell`; a launch failure without it now suggests the flag.
- **A timeout orphaned child processes.** The command now runs in its own
  process group and a timeout reaps the whole tree.
- **Shim size limits contradicted the documentation.** `MASTER_HANDOFF.md`
  specified 600 characters while the validator enforced 400 for `GEMINI.md`.

### Changed

- **`AGENTS.md` budget raised from 3,500 to 5,000 characters** and the file
  rewritten as one imperative rule per line. It had 18 characters of headroom,
  and the pressure to compress had produced dense comma-packed clauses that are
  followed less reliably than short directives.
- **The context probe is scoped to generated and unfamiliar artifacts** — logs,
  build output, data dumps, vendored trees — rather than any unknown file. A
  preflight on ordinary source costs a round trip that a targeted read avoids.
- **Only `AGENTS.md` is required.** Per-tool shims are optional and deleting an
  unused one no longer fails validation. Any shim present is still size-checked.
- **Android Studio guidance moved out of `MULTI_AGENT.md`** into a customizable
  toolchain section in `REPOSITORY.md`. The portable guide is toolchain-neutral;
  the always-loaded file no longer spends its budget naming one IDE.
- Failure logs are pruned to the most recent 20 per artifact directory.

### Added

- `scripts/test_agent_tools.py` — 31 standard-library tests covering all three
  tools. Every fix above has a regression test that fails against the old code.
- CI runs the tests on Linux and Windows; several fixed defects were
  platform-specific.
- `--installed` mode rejects unfilled template placeholders in live branch
  records. The kit's own repository ships those placeholders deliberately and
  does not use the flag.
- `CLAUDE.md` and `.github/copilot-instructions.md` shims.
- `.gitignore`, so an installing repository does not commit tool bytecode.
- `VERSION` and this changelog.
- Efficiency rules in `AGENTS.md`: search before reading, batch independent
  calls, do not re-read a just-written file, cite `path:line` rather than pasting
  contents, `git diff --stat` before `git diff`, report the exact command run.
- An operational test for the vocabulary that carries every append/update
  decision: record something only if an agent resuming the branch would act
  differently without it.
- Filled worked examples in the branch handoff and history templates, including
  history entries that are *not* worth appending.
- Install steps now cover renaming the default-branch records when the default
  branch is not `main`, which previously failed validation on first run.

## 1.0.0

Initial portable handoff framework: permanent branch handoffs, append-only
histories, archive lifecycle, worktree isolation, templates, structural
validator, and CI.
