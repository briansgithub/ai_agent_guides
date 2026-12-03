# File purposes

| Path | Purpose | Copy into a repo? |
|---|---|---|
| `AGENTS.md` | The authoritative ruleset. | yes |
| `CLAUDE.md`, `GEMINI.md`, and the other shims listed in `README.md` | One-line pointers to `AGENTS.md` for tools with their own rule file. | only those you use |
| `README.md` | What this is, how to use it, entry-point matrix. | no |
| `scripts/check_rules.py` | Stdlib size/pointer/portability check. | optional |
| `.github/workflows/rules-check.yml` | Runs the check in CI. | optional |
| `VERSION`, `CHANGELOG.md` | Version and change history. | no |
| `LICENSE`, `.mailmap`, `.gitignore`, `file_purposes.md` | Repository metadata. | no |
