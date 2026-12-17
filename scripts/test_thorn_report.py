"""Unit tests for thorn_report.py parsing. Stdlib only: python scripts/test_thorn_report.py"""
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

    def test_none_and_free_text(self):
        self.assertEqual(tr.classify("None."), ("none", None))
        self.assertEqual(tr.classify("The build was slow."), ("free", None))
        self.assertEqual(tr.classify("Signing is still blocked"), ("free", None))
        self.assertNotEqual(tr.cluster("Signing is still blocked"), "sync / concurrency")

    def test_epoch_units(self):
        for v in (1797398278, 1797398278000, 1797398278000000, 1797398278000000000):
            self.assertEqual(tr.parse_time(v).year, 2026)


if __name__ == "__main__":
    unittest.main()
