# File purposes

| Path | Purpose | Copy into a repo? |
|---|---|---|
| `AGENTS.md` | The authoritative ruleset. | yes |
| `CLAUDE.md`, `GEMINI.md`, and the other shims listed in `README.md` | One-line pointers to `AGENTS.md` for tools with their own rule file. | only those you use |
| `README.md` | What this is, how to install and check it, entry-point matrix. | no |
| `RATIONALE.md` | Evidence and enforcement for each rule; where a new lesson goes. | no |
| `scripts/check_rules.py` | Stdlib size, version, pointer, and portability check. | optional |
| `scripts/install.ps1`, `scripts/install.Tests.ps1` | Install the live rules from `main` and point each agent tool at them; tests. | no |
| `scripts/Test-RuleLoading.ps1` | Probe which rule layers each agent CLI actually loaded. | no |
| `scripts/thorn_report.py`, `scripts/test_thorn_report.py` | Weekly wrap-up and thorn report from local agent history; tests. | no |
| `scripts/Test-ShellSyntax.ps1`, `scripts/Test-ShellSyntax.Fixtures.ps1` | Shell pre-check and Claude Code / Cursor hook; fixtures. | no (installed globally) |
| `.github/workflows/rules-check.yml` | Runs the checks and tests in CI. | optional |
| `VERSION`, `CHANGELOG.md` | Version and change history. | no |
| `LICENSE`, `.mailmap`, `.gitignore`, `.gitattributes`, `file_purposes.md` | Repository metadata. | no |
