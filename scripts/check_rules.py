#!/usr/bin/env python3
"""Keep the core ruleset lean, modular rules valid, and shims pure pointers. Stdlib only; exit 1 on failure."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
AGENTS_LIMIT, MODULE_LIMIT, DESC_LIMIT, SHIM_LIMIT = 1_600, 1_200, 160, 300
ALLOWED_TRIGGERS = {"model_decision", "manual"}
ALLOWED_FM_KEYS = {"trigger", "description"}
SHIMS = [
    "CLAUDE.md", ".cursor/rules/agents.mdc", ".github/copilot-instructions.md",
    ".clinerules", ".windsurfrules", ".rules", "CONVENTIONS.md", ".junie/guidelines.md",
    ".amazonq/rules/agents.md", ".roo/rules/agents.md", "best_practices.md", "QWEN.md",
    "AGENT.md", ".trae/rules/project_rules.md", ".idx/airules.md", ".kilocode/rules/agents.md",
    ".grok/rules/agents.md", ".grok/GROK.md",
]
NON_PORTABLE = ("c:/users/", "c:" + chr(92) + "users", "agent-dispatch", "bigboy", "docs/handoffs")
WINDOWS_ONLY = ("powershell", "git bash", "msys_no_pathconv")
REPO_PATH_RE = re.compile(r"`((?:\./)?(?:scripts|docs|rules)/[^`]*)`")
FRONTMATTER_RE = re.compile(r"\A---\n(.*?)\n---\n?(.*)\Z", re.DOTALL)

errors = []
agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
if len(agents) > AGENTS_LIMIT:
    errors.append(f"AGENTS.md is {len(agents)} chars (limit {AGENTS_LIMIT})")
readme = (ROOT / "README.md").read_text(encoding="utf-8")

# Repo-level GEMINI.md shadows AGENTS.md in Android Studio and is redundant in Antigravity.
if (ROOT / "GEMINI.md").exists():
    errors.append("GEMINI.md must be removed; Antigravity and Android Studio read AGENTS.md natively")

claude_shim = ROOT / "CLAUDE.md"
if claude_shim.is_file() and claude_shim.read_text(encoding="utf-8").strip() != "@AGENTS.md":
    errors.append("CLAUDE.md must be a single-line '@AGENTS.md' pointer (Grok Build also reads it)")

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

agents_low = agents.lower()
errors += [f"AGENTS.md must stay OS-agnostic (found {t!r}); put Windows rules in rules/windows-shell.md"
           for t in WINDOWS_ONLY if t in agents_low]

# The H1 carries the version so a probe can tell which rules an agent actually loaded.
version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
h1 = agents.splitlines()[0] if agents else ""
if h1 != f"# Agent Defaults v{version}":
    errors.append(f"AGENTS.md H1 {h1!r} must be '# Agent Defaults v{version}' (VERSION)")
# AGENTS.md is loaded in every repo, so a path into this repo cannot be followed anywhere else.
errors += [f"AGENTS.md names repo-relative path {m!r}" for m in REPO_PATH_RE.findall(agents)]

# Validate modular on-demand rules in rules/*.md.
rules_dir = ROOT / "rules"
modules = sorted(rules_dir.glob("*.md")) if rules_dir.is_dir() else []
if not modules:
    errors.append("rules/ must contain at least one modular .md rule file")
for path in modules:
    rel = f"rules/{path.name}"
    text = path.read_text(encoding="utf-8")
    if len(text) > MODULE_LIMIT:
        errors.append(f"{rel} is {len(text)} chars (limit {MODULE_LIMIT})")
    fm = FRONTMATTER_RE.match(text)
    if not fm:
        errors.append(f"{rel} must begin with YAML frontmatter delimited by '---'")
    else:
        meta = {}
        for line in fm.group(1).splitlines():
            if not line.strip():
                continue
            kv = re.match(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$", line)
            if not kv:
                errors.append(f"{rel} has invalid frontmatter line {line!r}")
                continue
            key, val = kv.group(1), kv.group(2).strip()
            if key not in ALLOWED_FM_KEYS:
                errors.append(f"{rel} has unsupported frontmatter key {key!r} (allowed: {sorted(ALLOWED_FM_KEYS)})")
            if len(val) >= 2 and val[0] == val[-1] and val[0] in ("'", '"'):
                val = val[1:-1]
            meta[key] = val
        trigger = meta.get("trigger", "")
        if trigger not in ALLOWED_TRIGGERS:
            errors.append(f"{rel} trigger {trigger!r} must be exact snake_case in {sorted(ALLOWED_TRIGGERS)}")
        desc = meta.get("description", "")
        if not desc or desc[0] in ("|", ">"):
            errors.append(f"{rel} must provide a non-empty single-line description")
        elif len(desc) > DESC_LIMIT:
            errors.append(f"{rel} description is {len(desc)} chars (limit {DESC_LIMIT})")
        if not fm.group(2).strip():
            errors.append(f"{rel} body is empty")
    low = text.lower()
    errors += [f"{rel} contains non-portable {t!r}" for t in NON_PORTABLE if t.lower() in low]
    errors += [f"{rel} names repo-relative path {m!r}" for m in REPO_PATH_RE.findall(text)]
    if f"`{rel}`" not in readme:
        errors.append(f"README.md does not list {rel}")

# Stated size budgets must match the enforced ones.
for n in re.findall(r"`AGENTS\.md`[^\n;]*?(?:≤|<=|under)\s*(\d{1,2},\d{3}) char", readme):
    if n != f"{AGENTS_LIMIT:,}":
        errors.append(f"README.md states an AGENTS.md budget of {n} chars; check enforces {AGENTS_LIMIT:,}")
for n in re.findall(r"(?:`rules/\*\.md`|modules)\s*\(?[^\n;]*?(?:≤|<=|under)\s*(\d{1,2},\d{3}) char", readme):
    if n != f"{MODULE_LIMIT:,}":
        errors.append(f"README.md states a module budget of {n} chars; check enforces {MODULE_LIMIT:,}")

print("\n".join(errors) or f"OK: AGENTS.md {len(agents)} chars; {len(modules)} rule module(s); shims are pointers")
sys.exit(1 if errors else 0)
