"""Unit tests for thorn_report.py parsing. Stdlib only: python scripts/test_thorn_report.py"""
from datetime import datetime, timezone
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import thorn_report as tr  # noqa: E402

MESSAGE = """Done: the widget builds and the test passes.

**Buds:** a weekly report.

**Roses:** the first test run passed.

**Thorns:**
- Gradle rebuild loop, 85 s per UI tweak, tool
- searched all of Projects, 20 s timeout, rule

**2 Questions:**

1. Keep the old icon?
2. Ship today?

Unrelated closing paragraph."""


class ThornReportTests(unittest.TestCase):
    def test_block_ends_after_last_section(self):
        blocks = tr.wrapup_blocks(MESSAGE)
        self.assertEqual(len(blocks), 1)
        self.assertTrue(blocks[0].startswith("**Buds:**"))
        self.assertIn("2. Ship today?", blocks[0])
        self.assertNotIn("Unrelated", blocks[0])

    def test_inline_last_section_ends_at_blank_line(self):
        text = "**Buds:** x\n**Roses:** y\n**Thorns:** none\n**2 Questions:** 1. A? 2. B?\n\nAfterword."
        self.assertNotIn("Afterword", tr.wrapup_blocks(text)[0])

    def test_no_thorns_no_wrapup(self):
        self.assertEqual(tr.wrapup_blocks("**Buds:** only buds here"), [])

    def test_structured_thorns(self):
        items = tr.thorn_items(tr.wrapup_blocks(MESSAGE)[0])
        self.assertEqual(items, ["Gradle rebuild loop, 85 s per UI tweak, tool",
                                 "searched all of Projects, 20 s timeout, rule"])
        self.assertEqual(tr.classify(items[0]), ("structured", "tool"))
        self.assertEqual(tr.classify(items[1]), ("structured", "rule"))
        self.assertEqual(tr.cluster(items[0]), "builds")
        self.assertEqual(tr.cluster(items[1]), "broad search / listing")

    def test_single_line_thorn_formats(self):
        cases = [
            ("Done.\n\nThorn: missing venv, 15 s, env", "missing venv, 15 s, env", "environment"),
            ("Done.\n\n**Thorn:** unclear flag, 1 turn, ask", "unclear flag, 1 turn, ask", "unclear ask"),
            ("- **Thorn:** PowerShell quote strip, 2 retries, tool", "PowerShell quote strip, 2 retries, tool", "tool"),
            ("> Thorn: read whole file, 10 s, rule", "read whole file, 10 s, rule", "rule"),
        ]
        for text, expected_item, expected_cause in cases:
            blocks = tr.wrapup_blocks(text)
            self.assertEqual(len(blocks), 1, text)
            items = tr.thorn_items(blocks[0])
            self.assertEqual(items, [expected_item], text)
            self.assertEqual(tr.classify(items[0]), ("structured", expected_cause), text)

    def test_single_line_multiple_and_semicolon(self):
        text = "Done.\n\nThorn: first issue, 5 s, env\nThorn: second issue, 10 s, ask"
        blocks = tr.wrapup_blocks(text)
        self.assertEqual(len(blocks), 2)
        items = [it for b in blocks for it in tr.thorn_items(b)]
        self.assertEqual(items, ["first issue, 5 s, env", "second issue, 10 s, ask"])

        semi = "Thorn: first, 5 s, env; second, 10 s, tool"
        self.assertEqual(tr.thorn_items(tr.wrapup_blocks(semi)[0]),
                         ["first, 5 s, env", "second, 10 s, tool"])

    def test_single_line_ignores_clean_and_false_positives(self):
        noise = (
            "All clean, tests passed.\n\n"
            "# Thorn report, 2026-12-10 to 2026-12-17\n"
            "## Thorns\n"
            "A thorn in the side.\n"
            "Thorn:\n"
            "Thorn: <step>, <cost>, <tool|env|rule|ask>\n"
            "`Thorn: inline code, 1 s, tool`\n"
            "```markdown\n"
            "Thorn: inside fence, 5 s, tool\n"
            "```\n"
        )
        self.assertEqual(tr.wrapup_blocks(noise), [])

    def test_mixed_legacy_and_single_line_no_double_count(self):
        text = (
            "Thorn: early snag, 5 s, env\n\n"
            "**Buds:** b\n**Roses:** r\n**Thorns:** legacy snag, 20 s, tool\n**2 Questions:** 1. A?\n\n"
            "Thorn: late snag, 10 s, ask"
        )
        blocks = tr.wrapup_blocks(text)
        self.assertEqual(len(blocks), 3)
        items = [it for b in blocks for it in tr.thorn_items(b)]
        self.assertEqual(items, ["early snag, 5 s, env", "legacy snag, 20 s, tool", "late snag, 10 s, ask"])

    def test_build_report_mixed_sessions(self):
        t = datetime(2026, 12, 17, 12, 0, tzinfo=timezone.utc)
        legacy = tr.Session("claude", "s1", t, "3.3.0", tr.wrapup_blocks(MESSAGE))
        single = tr.Session("claude", "s2", t, "4.0.0", tr.wrapup_blocks("Done.\n\nThorn: venv not found, 12 s, env"))
        clean = tr.Session("claude", "s3", t, "4.0.0", tr.wrapup_blocks("Done cleanly."))
        report = tr.build_report([legacy, single, clean], t, t)
        self.assertIn("| claude | 3.3.0 | 1 | 1 (100%) |", report)
        self.assertIn("| claude | 4.0.0 | 2 | 1 (50%) |", report)
        self.assertIn("3 thorn items: 3 in `step, cost, cause` form (100% of non-empty)", report)
        self.assertIn("| environment | 1 |", report)
        self.assertIn("| missing tool / path | 1 |", report)
        # Generated report header must not parse back as a wrap-up.
        self.assertEqual(tr.wrapup_blocks(report), [])

    def test_none_and_free_text(self):
        self.assertEqual(tr.classify("None."), ("none", None))
        self.assertEqual(tr.classify("The build was slow."), ("free", None))
        self.assertEqual(tr.classify("Signing is still blocked"), ("free", None))
        self.assertEqual(tr.classify("a, b, asking someone"), ("free", None))
        self.assertNotEqual(tr.cluster("Signing is still blocked"), "sync / concurrency")

    def test_epoch_units(self):
        for v in (1797398278, 1797398278000, 1797398278000000, 1797398278000000000):
            self.assertEqual(tr.parse_time(v).year, 2026)


if __name__ == "__main__":
    unittest.main()
