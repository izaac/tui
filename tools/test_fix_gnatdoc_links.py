#!/usr/bin/env python3
"""Deterministic tests for tools/fix_gnatdoc_links.py."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools" / "fix_gnatdoc_links.py"

H1 = "a" * 64
H2 = "b" * 64
H3 = "c" * 64
H4 = "d" * 64
H5 = "e" * 64
H6 = "f" * 64


def run_fixer(docs_dir: Path | None = None, cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
    cmd = [sys.executable, str(SCRIPT)]
    if docs_dir is not None:
        cmd.append(str(docs_dir))
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, check=False)


class FixGnatdocLinksTest(unittest.TestCase):
    def test_rewrites_missing_hash_pages_and_preserves_other_links(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            docs = Path(tmp)
            (docs / "unit.html").write_text(
                f"<h4 id={H1}>Frame</h4>\n"
                f'<h4 id="{H2}">Quoted</h4>\n'
                f"<h4 id='{H3}'>Single</h4>\n"
                f"<h4 id={H5}>WithFrag</h4>\n",
                encoding="utf-8",
            )
            (docs / "alpha.html").write_text(f"<h4 id={H6}>Dup</h4>\n", encoding="utf-8")
            (docs / "beta.html").write_text(f"<h4 id={H6}>Dup</h4>\n", encoding="utf-8")
            (docs / "existing.html").write_text("<p>page</p>\n", encoding="utf-8")
            (docs / f"{H4}.html").write_text(f"<p id={H4}>existing hash page</p>\n", encoding="utf-8")
            index = (
                "<!DOCTYPE html>\n<html class=main>\n"
                f"<link rel=stylesheet href=site.css>\n"
                f"<a href={H1}.html>Frame</a>\n"
                f'<a href="{H2}.html">Quoted</a>\n'
                f"<a href='{H3.upper()}.html'>Upper</a>\n"
                f"<a href={H5}.html#frag>Fragment</a>\n"
                f"<a href={H6}.html>Duplicate</a>\n"
                f"<a href={H4}.html>ExistingHashPage</a>\n"
                "<a href=unit.html>Unit</a>\n"
                "<a href=existing.html>Existing</a>\n"
                "<a href=https://example.com/page.html>External</a>\n"
                "<a href=mailto:docs@example.com>Mail</a>\n"
                "<a href=#section>SamePage</a>\n"
                "<a href=site.css>Stylesheet</a>\n"
                "</html>\n"
            )
            (docs / "index.html").write_text(index, encoding="utf-8")

            result = run_fixer(docs)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("rewrote 5 link(s)", result.stdout)
            self.assertEqual(result.stderr, "")

            rewritten = (docs / "index.html").read_text(encoding="utf-8")
            self.assertIn(f"href=unit.html#{H1}", rewritten)
            self.assertIn(f'href="unit.html#{H2}"', rewritten)
            self.assertIn(f"href='unit.html#{H3}'", rewritten)
            self.assertIn(f"href=unit.html#frag", rewritten)
            self.assertIn(f"href=alpha.html#{H6}", rewritten)
            for preserved in (
                f"href={H4}.html",
                "href=unit.html",
                "href=existing.html",
                "href=https://example.com/page.html",
                "href=mailto:docs@example.com",
                "href=#section",
                "href=site.css",
            ):
                self.assertIn(preserved, rewritten)

            again = run_fixer(docs)
            self.assertEqual(again.returncode, 0, again.stderr)
            self.assertIn("rewrote 0 link(s)", again.stdout)
            self.assertEqual((docs / "index.html").read_text(encoding="utf-8"), rewritten)

    def test_broken_links_exit_nonzero(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            docs = Path(tmp)
            (docs / "index.html").write_text(
                "<a href=missing.html>Missing</a>\n"
                f"<a href={H1}.html>NoAnchor</a>\n",
                encoding="utf-8",
            )
            result = run_fixer(docs)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("rewrote 0 link(s)", result.stdout)
            self.assertIn("missing.html", result.stderr)
            self.assertIn(f"{H1}.html", result.stderr)
            self.assertIn("2 broken internal link(s)", result.stderr)

    def test_default_docs_api_path(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            docs = root / "docs" / "api"
            docs.mkdir(parents=True)
            (docs / "index.html").write_text("<a href=#top>Top</a>\n", encoding="utf-8")
            result = run_fixer(cwd=root)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("rewrote 0 link(s)", result.stdout)


if __name__ == "__main__":
    unittest.main()
