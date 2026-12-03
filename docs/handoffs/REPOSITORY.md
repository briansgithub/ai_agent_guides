# Repository Configuration

Customize this file during installation to override global defaults in `AGENTS.md`.

## Git & Workflow

- Default branch: `main` (rename `docs/handoffs/main.md` and `main.history.md` if different)
- Shared remote: `origin`
- Branch naming: `feature/<purpose>`, `fix/<purpose>`, `chore/<purpose>`
- Worktree layout: external sibling `../<repo>-wt-<slug>` or harness-managed external root
- Restrictions: none beyond `AGENTS.md` (add any repo-specific branch/deploy restrictions here)

## Validation Profile

Run the smallest checks covering a change; broaden for shared interfaces, dependencies, migrations, security, or releases.

- Handoff structure: `python scripts/validate_handoffs.py --installed`
- Tool tests: `python -m unittest discover -s scripts -p "test_*.py"` (when `scripts/` changes)
- Build: `<command or not configured>`
- Unit tests: `<command or not configured>`
- Lint/type checks: `<command or not configured>`

## Toolchain Notes

- Worktree setup / gitignored files to copy: `<e.g. .env.local, or none>`
- IDE/project notes: `<none>`
