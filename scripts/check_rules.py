#!/usr/bin/env python3
"""Keep the ruleset small and the shims pure pointers. Stdlib only; exit 1 on failure."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
AGENTS_LIMIT, SHIM_LIMIT = 4_000, 300
SHIMS = [
    "CLAUDE.md", "GEMINI.md", ".cursor/rules/agents.mdc", ".github/copilot-instructions.md",
    ".clinerules", ".windsurfrules", ".rules", "CONVENTIONS.md", ".junie/guidelines.md",
    ".amazonq/rules/agents.md", ".roo/rules/agents.md", "best_practices.md", "QWEN.md",
    "AGENT.md", ".trae/rules/project_rules.md", ".idx/airules.md", ".kilocode/rules/agents.md",
    ".grok/rules/agents.md", ".grok/GROK.md",
]
NON_PORTABLE = ("c:/users/", "c:" + chr(92) + "users", "agent-dispatch", "bigboy", "docs/handoffs")

errors = []
agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
if len(agents) > AGENTS_LIMIT:
    errors.append(f"AGENTS.md is {len(agents)} chars (limit {AGENTS_LIMIT})")
readme = (ROOT / "README.md").read_text(encoding="utf-8")
for rel in SHIMS:
    path = ROOT / rel
    if not path.is_file():
        continue  # targets may omit unused shims
    text = path.read_text(encoding="utf-8")
    if "AGENTS.md" not in text:
        errors.append(f"{rel} does not point at AGENTS.md")
    if len(text) > SHIM_LIMIT:
        errors.append(f"{rel} is {len(text)} chars (limit {SHIM_LIMIT}); shims must not restate rules")
    if f"`{rel}`" not in readme:
        errors.append(f"README.md does not list {rel}")
for name in ("AGENTS.md", "README.md"):
    text = (ROOT / name).read_text(encoding="utf-8").lower()
    errors += [f"{name} contains non-portable {t!r}" for t in NON_PORTABLE if t.lower() in text]

print("\n".join(errors) or f"OK: AGENTS.md {len(agents)} chars; shims are pointers")
sys.exit(1 if errors else 0)
