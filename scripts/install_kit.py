#!/usr/bin/env python3
"""Install or upgrade the portable agent handoff kit into a target repository.

Copies only shipping files, excludes this repository's own branch records and
archive history, renames default-branch skeletons, and resets the index and
global close ledger cleanly. Standard library only.
"""

from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent
KIT_ROOT = SCRIPTS.parent
sys.path.insert(0, str(SCRIPTS))

import validate_handoffs  # noqa: E402

SHIPPING_STATIC = [
    "AGENTS.md",
    "README.md",
    "VERSION",
    "CHANGELOG.md",
    ".github/workflows/handoff-validation.yml",
    "docs/handoffs/MASTER_HANDOFF.md",
    "docs/handoffs/MULTI_AGENT.md",
    "docs/handoffs/MODEL_ROUTING.md",
    "docs/handoffs/GIT_WORKFLOW.md",
    "docs/handoffs/PLATFORM_COMPATIBILITY.md",
    "docs/handoffs/archive/README.md",
    "docs/handoffs/templates/BRANCH_HANDOFF.md",
    "docs/handoffs/templates/BRANCH_HISTORY.md",
    "docs/handoffs/templates/ARCHIVED_HANDOFF.md",
    "scripts/validate_handoffs.py",
    "scripts/context_probe.py",
    "scripts/compact_check.py",
    "scripts/test_agent_tools.py",
]

SEEDED_PRESERVE = [
    ".gitignore",
    "docs/handoffs/REPOSITORY.md",
]


def resolve_shims(selection: str) -> list[str]:
    all_shims = [
        rel for rel in validate_handoffs.ENTRYPOINT_LIMITS if rel != "AGENTS.md"
    ]
    if selection.strip().lower() == "all":
        return [rel for rel in all_shims if (KIT_ROOT / rel).is_file()]
    if selection.strip().lower() in ("none", ""):
        return []
    requested = [item.strip() for item in selection.split(",") if item.strip()]
    unknown = [item for item in requested if item not in all_shims]
    if unknown:
        raise ValueError(f"unknown shim(s): {', '.join(unknown)}")
    return requested


def copy_file(src: Path, dst: Path, overwrite: bool) -> bool:
    if dst.exists() and not overwrite:
        return False
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    return True


def seed_index(target_handoffs: Path, default_branch: str, overwrite: bool) -> None:
    index_path = target_handoffs / "README.md"
    if index_path.exists() and not overwrite:
        return
    index_path.parent.mkdir(parents=True, exist_ok=True)
    text = (
        "# Branch Handoff Index\n\n"
        "Active branch inventory and merge order. Consult the linked handoff when resuming "
        "that branch; detailed lifecycle and multi-agent guides are conditional references, "
        "not required startup reading.\n\n"
        "| Branch | Role | Handoff | History |\n"
        "|---|---|---|---|\n"
        f"| `{default_branch}` | Shared integration branch | "
        f"[{default_branch}.md]({default_branch}.md) | "
        f"[history]({default_branch}.history.md) |\n\n"
        "## Current merge order\n\n"
        "No active dependent branches. Add durable/concurrent branches here in dependency "
        "order; routine branches remain unindexed.\n"
    )
    index_path.write_text(text, encoding="utf-8")


def seed_history(target_handoffs: Path, default_branch: str, overwrite: bool) -> None:
    history_path = target_handoffs / "HISTORY.md"
    if history_path.exists() and not overwrite:
        return
    history_path.parent.mkdir(parents=True, exist_ok=True)
    text = (
        "# Branch Handoff History\n\n"
        "Append-only repository ledger of closed branches. Add exactly one close entry per "
        "branch at the bottom. Never rewrite older entries.\n\n"
        "## Entry format\n\n"
        "```markdown\n"
        f"### YYYY-MM-DD — `feature/example` → merged into `{default_branch}`\n"
        "- Final tip: `<sha>`\n"
        "- Merge / PR: `<sha or URL>`\n"
        "- Summary: <one or two sentences>\n"
        "- Archive: `archive/feature/example.md`\n"
        "```\n\n"
        "## Entries\n\n"
        "<!-- Append below. Before 12,000 characters, start HISTORY/YYYY.md and link it here. -->\n"
    )
    history_path.write_text(text, encoding="utf-8")


def seed_default_branch_records(
    target_handoffs: Path, default_branch: str, overwrite: bool
) -> None:
    handoff_dst = target_handoffs / f"{default_branch}.md"
    history_dst = target_handoffs / f"{default_branch}.history.md"
    if overwrite or not handoff_dst.exists():
        raw = (KIT_ROOT / "docs/handoffs/main.md").read_text(encoding="utf-8")
        updated = raw.replace("`main`", f"`{default_branch}`").replace(
            "main.history.md", f"{default_branch}.history.md"
        ).replace("origin/main", f"origin/{default_branch}")
        handoff_dst.parent.mkdir(parents=True, exist_ok=True)
        handoff_dst.write_text(updated, encoding="utf-8")
    if overwrite or not history_dst.exists():
        raw = (KIT_ROOT / "docs/handoffs/main.history.md").read_text(encoding="utf-8")
        updated = raw.replace("`main`", f"`{default_branch}`").replace(
            "main.md", f"{default_branch}.md"
        )
        history_dst.parent.mkdir(parents=True, exist_ok=True)
        history_dst.write_text(updated, encoding="utf-8")


def install(
    target: Path,
    default_branch: str = "main",
    shims: str = "all",
    force: bool = False,
    overwrite_config: bool = False,
) -> list[str]:
    target = target.resolve()
    if target == KIT_ROOT.resolve():
        raise ValueError("target cannot be the kit repository itself")
    target.mkdir(parents=True, exist_ok=True)

    written: list[str] = []
    for rel in SHIPPING_STATIC + resolve_shims(shims):
        if copy_file(KIT_ROOT / rel, target / rel, overwrite=force):
            written.append(rel)

    for rel in SEEDED_PRESERVE:
        if copy_file(KIT_ROOT / rel, target / rel, overwrite=overwrite_config):
            written.append(rel)

    target_handoffs = target / "docs" / "handoffs"
    seed_index(target_handoffs, default_branch, overwrite=overwrite_config)
    seed_history(target_handoffs, default_branch, overwrite=overwrite_config)
    seed_default_branch_records(target_handoffs, default_branch, overwrite=overwrite_config)
    return written


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=Path, help="target repository root")
    parser.add_argument(
        "--default-branch",
        default="main",
        help="target repository default branch name (default: main)",
    )
    parser.add_argument(
        "--shims",
        default="all",
        help="comma-separated shim paths, 'all', or 'none' (default: all)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="overwrite existing shipping kit files (preserves REPOSITORY.md and branch records)",
    )
    parser.add_argument(
        "--overwrite-config",
        action="store_true",
        help="also overwrite seeded REPOSITORY.md, .gitignore, index, and default-branch skeletons",
    )
    args = parser.parse_args()

    try:
        written = install(
            args.target,
            default_branch=args.default_branch,
            shims=args.shims,
            force=args.force,
            overwrite_config=args.overwrite_config,
        )
    except ValueError as exc:
        print(f"install failed: {exc}", file=sys.stderr)
        return 2

    print(
        f"Installed kit to {args.target.resolve()} "
        f"({len(written)} shipping files written; default branch `{args.default_branch}`)."
    )
    print("Next: customize docs/handoffs/REPOSITORY.md and fill default-branch placeholders,")
    print("then run: python scripts/validate_handoffs.py --installed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
