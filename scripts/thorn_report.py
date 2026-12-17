#!/usr/bin/env python3
"""Tally agent wrap-ups (legacy 4-bullet Buds/Roses/Thorns/2 Questions and single-line `Thorn:`)
from local agent history.

Read-only, stdlib only. Sources: Claude Code transcripts (~/.claude/projects), Antigravity's search
index (~/.gemini/antigravity/conversation_summaries.db), and Codex history (~/.codex/*.sqlite).
Sessions whose first user message starts with [rules-probe] are skipped.

  python scripts/thorn_report.py                 # last 7 days, report to ~/.agents/reports
  python scripts/thorn_report.py --since 2026-12-03 --stdout
"""
import argparse
import json
import os
import re
import sqlite3
import statistics
import sys
from collections import Counter
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from pathlib import Path

HOME = Path(os.environ.get("USERPROFILE") or Path.home())
PROBE = "[rules-probe]"


def heading(word):
    return re.compile(r"(?im)^[ \t>*#_\-]{0,8}" + word + r"\b")


BUDS, THORNS = heading("buds"), heading("thorns")
THORN_LINE = re.compile(r"(?im)^[ \t>*#_\-]{0,8}thorn[*_]{0,2}:[*_]{0,2}[ \t]*(\S.*)$")
FENCE = re.compile(r"(?m)^[ \t]*(`{3,}|~{3,})[^\n]*$")
NEXT_HEADING = heading(r"(?:buds|roses|thorns|2 questions|questions)")
VERSION = re.compile(r"# Agent Defaults v(\d+\.\d+\.\d+)")
CAUSE_ALIASES = (
    ("tool", "tool"),
    ("environment", "environment"),
    ("env", "environment"),
    ("rule", "rule"),
    ("unclear ask", "unclear ask"),
    ("ask", "unclear ask"),
)
CLUSTERS = [  # first match wins
    ("shell quoting", r"quot|escap|backslash|inline (?:python|script)|powershell|heredoc|encodedcommand|crlf|bash -c|ssh"),
    ("builds", r"gradle|assemble|rebuild|recompil|kotlin|incremental|build"),
    ("broad search / listing", r"search|grep|\brg\b|ripgrep|listing|recursive|whole (?:tree|repo|workspace)|truncat"),
    ("devices / adb", r"\badb\b|phone|pixel|wireless|localsend|tailscale|flash"),
    ("reading / editing", r"slice|lines? 1|rewrit|whole file|output budget|wrong (?:range|section)"),
    ("missing tool / path", r"not on path|not found|missing|dotnet|\bjdk\b|bleak|discord\.py|venv"),
    ("sync / concurrency", r"syncthing|another agent|two agents|\blocked\b|mirror|concurren"),
    ("wsl / memory", r"\bwsl\b|memory|no_system_resources"),
    ("quota / model", r"quota|rate limit|token|context window"),
]


@dataclass
class Session:
    source: str
    sid: str
    start: datetime
    version: str = "n/a"
    wrapups: list = field(default_factory=list)  # wrap-up blocks (from Buds to the end of the message)


def parse_time(value):
    if value is None:
        return None
    if isinstance(value, (int, float)) or (isinstance(value, str) and value.isdigit()):
        v = float(value)
        while v > 1e11:  # ms, us, or ns since the epoch
            v /= 1000
        return datetime.fromtimestamp(v, timezone.utc)
    try:
        t = datetime.fromisoformat(str(value).replace("Z", "+00:00").replace(" ", "T", 1))
        return t if t.tzinfo else t.replace(tzinfo=timezone.utc)
    except ValueError:
        return None


SECTION_END = re.compile(r"\n[ \t]*\n(?![ \t]*(?:[-*+]|\d+[.)])\s)(?=[ \t]*\S)")


def _fenced_spans(text):
    spans, open_pos, open_char, open_len = [], None, None, 0
    for m in FENCE.finditer(text):
        marker = m.group(1)
        if open_pos is None:
            open_pos, open_char, open_len = m.start(), marker[0], len(marker)
        elif marker[0] == open_char and len(marker) >= open_len and m.group(0).strip() == marker:
            spans.append((open_pos, m.end()))
            open_pos = None
    if open_pos is not None:
        spans.append((open_pos, len(text)))
    return spans


def _inside(pos, spans):
    return any(a <= pos < b for a, b in spans)


def wrapup_blocks(text):
    """Wrap-up blocks in one text: legacy Buds..last-section blocks plus standalone single-line
    `Thorn: ...` entries outside legacy blocks and fenced code blocks, in document order."""
    found = []  # (start, end, block)
    legacy_spans = []
    if BUDS.search(text) and THORNS.search(text):
        starts = [m.start() for m in BUDS.finditer(text)]
        for s, limit in zip(starts, starts[1:] + [len(text)]):
            seg = text[s:limit]
            last = list(NEXT_HEADING.finditer(seg))[-1]
            line_end = seg.find("\n", last.start())
            if line_end < 0:
                body_start = len(seg)
            elif re.sub(r"(?i)^[\s>*#_\-]*(?:buds|roses|thorns|2 questions|questions)\b[\s:*_]*", "", seg[last.start():line_end]):
                body_start = line_end  # inline section: it ends at the next blank line
            else:
                body_start = line_end + len(seg[line_end:]) - len(seg[line_end:].lstrip())
            m = SECTION_END.search(seg, body_start)
            end = s + (m.start() if m else len(seg))
            legacy_spans.append((s, end))
            found.append((s, end, text[s:end].rstrip()))
    excluded = legacy_spans + _fenced_spans(text)
    for m in THORN_LINE.finditer(text):
        if _inside(m.start(), excluded):
            continue
        body = m.group(1).strip(" `*_")
        if not body or re.match(r"(?i)^<step>", body):
            continue
        found.append((m.start(), m.end(), m.group(0).strip()))
    found.sort(key=lambda t: t[0])
    return [blk for _, _, blk in found]


def claude_sessions(since):
    root = HOME / ".claude" / "projects"
    for path in root.glob("*/*.jsonl"):
        if datetime.fromtimestamp(path.stat().st_mtime, timezone.utc) < since:
            continue
        s, first_user, version = None, None, "n/a"
        with path.open(encoding="utf-8", errors="replace") as fh:
            for line in fh:
                try:
                    obj = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if obj.get("isSidechain"):
                    continue
                kind = obj.get("type")
                # Loaded rule files are stored as instruction attachments; the H1 carries the version.
                if kind == "attachment" and version == "n/a" and \
                        (obj.get("attachment") or {}).get("type") in ("instructions", "session_context"):
                    m = VERSION.search(line)
                    version = m.group(1) if m else version
                if s is None:
                    t = parse_time(obj.get("timestamp"))
                    if t:
                        s = Session("claude", path.stem, t)
                content = (obj.get("message") or {}).get("content")
                texts = [content] if isinstance(content, str) else [
                    c.get("text", "") for c in (content or []) if isinstance(c, dict) and c.get("type") == "text"]
                text = "".join(texts)
                if kind == "user" and first_user is None and text.strip() and not str(text).startswith("<"):
                    first_user = text
                if kind == "assistant" and s is not None:
                    s.wrapups += wrapup_blocks(text)
        if s and s.start >= since and not (first_user or "").lstrip().startswith(PROBE):
            s.version = version if version != "n/a" else "pre-3.3"
            yield s


def antigravity_sessions(since):
    db = HOME / ".gemini" / "antigravity" / "conversation_summaries.db"
    if not db.exists():
        return
    con = sqlite3.connect(f"file:{db.as_posix()}?mode=ro", uri=True)
    try:
        rows = con.execute("select conversation_id, chunk_index, last_modified_time, user_body, agent_body "
                           "from conversations_fts order by conversation_id, cast(chunk_index as integer)").fetchall()
    except sqlite3.Error:
        return
    finally:
        con.close()
    convs = {}
    for cid, idx, modified, user_body, agent_body in rows:
        c = convs.setdefault(cid, {"t": None, "user": None, "agent": []})
        t = parse_time(modified)
        c["t"] = max(filter(None, [c["t"], t]), default=None)
        if c["user"] is None and user_body:
            c["user"] = user_body
        c["agent"].append(agent_body or "")
    for cid, c in convs.items():
        if not c["t"] or c["t"] < since or (c["user"] or "").lstrip().startswith(PROBE):
            continue
        s = Session("antigravity", cid, c["t"])
        for body in c["agent"]:
            s.wrapups += wrapup_blocks(body)
        yield s


def codex_sessions(since):
    hist = HOME / ".codex" / "thread_history_1.sqlite"
    if not hist.exists():
        return
    con = sqlite3.connect(f"file:{hist.as_posix()}?mode=ro", uri=True)
    try:
        rows = con.execute("select thread_id, created_at_ms, item_type, item_json from thread_items "
                           "where item_type in ('userMessage', 'agentMessage') and created_at_ms >= ? "
                           "order by thread_id, created_at_ms", (int(since.timestamp() * 1000),)).fetchall()
    except sqlite3.Error:
        return
    finally:
        con.close()
    threads = {}
    for tid, ms, kind, item in rows:
        s, first = threads.setdefault(tid, [Session("codex", tid, parse_time(ms)), None])
        try:
            obj = json.loads(item)
        except json.JSONDecodeError:
            continue
        text = obj.get("text") or "".join(c.get("text", "") for c in obj.get("content", []) if isinstance(c, dict))
        if kind == "userMessage" and first is None:
            threads[tid][1] = text
        elif kind == "agentMessage":
            s.wrapups += wrapup_blocks(text)
    for s, first in threads.values():
        if not (first or "").lstrip().startswith(PROBE):
            yield s


def thorn_items(block):
    m = THORNS.search(block)
    if m:
        rest = block[m.end():]
        nxt = NEXT_HEADING.search(rest)
        body = rest[: nxt.start()] if nxt else rest
        body = re.sub(r"^[\s:*_]+", "", body).strip()
        lines = [re.sub(r"^\s*(?:[-*+]|\d+[.)])\s+", "", ln).strip(" *_") for ln in body.splitlines()]
        items = [ln for ln in lines if ln]
    else:
        items = [lm.group(1).strip(" *_") for lm in THORN_LINE.finditer(block) if lm.group(1).strip(" *_")]
    if len(items) == 1 and ";" in items[0]:
        items = [p.strip() for p in items[0].split(";") if p.strip()]
    return items


def classify(item):
    plain = re.sub(r"[`*_]", "", item).strip().rstrip(".")
    if re.fullmatch(r"(?i)none\.?|n/?a|nothing( notable)?", plain):
        return "none", None
    parts = [p.strip() for p in re.split(r",\s*", plain)]
    cause = parts[-1].lower().strip("() ") if len(parts) >= 3 else ""
    structured = next((canon for alias, canon in CAUSE_ALIASES
                       if re.match(rf"^{re.escape(alias)}\b", cause)), None)
    return ("structured" if structured else "free"), structured


def cluster(item):
    low = item.lower()
    return next((name for name, rx in CLUSTERS if re.search(rx, low)), "other")


def pct(a, b):
    return f"{100 * a / b:.0f}%" if b else "-"


def build_report(sessions, since, now):
    out = [f"# Thorn report, {since:%Y-%m-%d} to {now:%Y-%m-%d}", ""]
    out += ["## Wrap-up compliance", "",
            "| Source | Rules | Sessions | With wrap-up | Wrap-ups per wrapped session | Median wrap-up chars |",
            "|---|---|---|---|---|---|"]
    groups = {}
    for s in sessions:
        groups.setdefault((s.source, s.version), []).append(s)
    for (source, version), group in sorted(groups.items()):
        wrapped = [s for s in group if s.wrapups]
        lengths = [len(b) for s in wrapped for b in s.wrapups]
        per = f"{sum(len(s.wrapups) for s in wrapped) / len(wrapped):.1f}" if wrapped else "-"
        med = f"{statistics.median(lengths):.0f}" if lengths else "-"
        out.append(f"| {source} | {version} | {len(group)} | {len(wrapped)} ({pct(len(wrapped), len(group))}) | {per} | {med} |")
    out += ["", "_Note: v4.0+ omits `Thorn:` on clean tasks, so `With wrap-up` reflects friction or manual full wrap-ups._"]
    items = [(s, it) for s in sessions for b in s.wrapups for it in thorn_items(b)]
    kinds = Counter()
    causes, clusters, examples, latest = Counter(), Counter(), {}, []
    for s, it in items:
        kind, cause = classify(it)
        kinds[kind] += 1
        if kind == "none":
            continue
        if cause:
            causes[cause] += 1
            latest.append((s.start, s.source, it))
        c = cluster(it)
        clusters[c] += 1
        examples.setdefault(c, it)
    total = sum(kinds.values())
    out += ["", "## Thorns", "",
            f"{total} thorn items: {kinds['structured']} in `step, cost, cause` form ({pct(kinds['structured'], total - kinds['none'])} of non-empty), "
            f"{kinds['free']} free text, {kinds['none']} none.", ""]
    if causes:
        out += ["| Cause | Count |", "|---|---|"] + [f"| {c} | {n} |" for c, n in causes.most_common()] + [""]
    out += ["| Cluster | Count | Example |", "|---|---|---|"]
    for c, n in clusters.most_common():
        ex = examples[c].replace("|", "/")
        out.append(f"| {c} | {n} | {ex[:140]}{'...' if len(ex) > 140 else ''} |")
    if latest:
        out += ["", "## Latest structured thorns", ""]
        out += [f"- {t:%Y-%m-%d} {src}: {it}" for t, src, it in sorted(latest, reverse=True)[:25]]
    out += ["", "Route a cluster seen 3+ times in a week: environment or tool fix, then repo rule, "
            "then workspace rule, then global rule (see RATIONALE.md)."]
    return "\n".join(out) + "\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--since", help="YYYY-MM-DD (default: --days ago)")
    ap.add_argument("--days", type=int, default=7)
    ap.add_argument("--out", default=str(HOME / ".agents" / "reports"), help="report folder")
    ap.add_argument("--stdout", action="store_true", help="print the report instead of writing it")
    args = ap.parse_args(argv)
    now = datetime.now(timezone.utc)
    since = (datetime.fromisoformat(args.since).replace(tzinfo=timezone.utc) if args.since
             else now - timedelta(days=args.days))
    sessions = [s for gen in (claude_sessions, antigravity_sessions, codex_sessions) for s in gen(since)]
    report = build_report(sessions, since, now)
    if args.stdout:
        sys.stdout.write(report)
        return 0
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    path = out_dir / f"thorns-{now:%Y-%m-%d}.md"
    path.write_text(report, encoding="utf-8")
    print(f"wrote {path} ({len(sessions)} sessions)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
