#!/usr/bin/env python3
"""Deterministic tests for tools/apply_gnatdoc_theme.py and theme assets."""

from __future__ import annotations

import subprocess  # nosec B404
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Final

ROOT: Final = Path(__file__).resolve().parent.parent
SCRIPT: Final = ROOT / "tools" / "apply_gnatdoc_theme.py"
ASSETS: Final = ROOT / "docs"
TIMEOUT_SECONDS: Final = 30


def run_theme(docs_dir: Path) -> subprocess.CompletedProcess[str]:
    """Run the theme injector script and capture its output."""
    return subprocess.run(  # nosec B603
        [sys.executable, str(SCRIPT), str(docs_dir)],
        capture_output=True,
        text=True,
        check=False,
        timeout=TIMEOUT_SECONDS,
    )


class ApplyGnatdocThemeTest(unittest.TestCase):
    """Regression tests for theme asset injection."""

    def test_injects_once_and_preserves_relative_paths(self) -> None:
        """Inject markup once, preserve markup, and stay idempotent."""
        with tempfile.TemporaryDirectory() as tmp:
            docs = Path(tmp)
            (docs / "sub").mkdir()
            index = (
                "<!DOCTYPE html>\n<html class=main>\n"
                "<link rel=stylesheet href=gnatdoc.css>"
                "<body class=main><a href=unit.html>Unit</a>"
                "<script src=app.js></script></body>\n"
            )
            nested = (
                "<!DOCTYPE html>\n<html class=content>\n"
                "<link rel=stylesheet href=../gnatdoc.css>"
                "<body><a href=../index.html>Home</a></body>\n"
            )
            (docs / "index.html").write_text(index, encoding="utf-8")
            (docs / "sub" / "page.html").write_text(nested, encoding="utf-8")

            first = run_theme(docs)
            self.assertEqual(first.returncode, 0, first.stderr)
            self.assertIn("updated 2 page(s)", first.stdout)

            index_out = (docs / "index.html").read_text(encoding="utf-8")
            nested_out = (docs / "sub" / "page.html").read_text(encoding="utf-8")
            for text, prefix in ((index_out, ""), (nested_out, "../")):
                self.assertEqual(text.count(f'href="{prefix}gnatdoc-theme.css?v=2"'), 1)
                self.assertEqual(text.count(f'src="{prefix}gnatdoc-theme.js?v=2"'), 1)
                self.assertEqual(text.count('id="gnatdoc-theme-toggle"'), 1)
                self.assertIn('rel="stylesheet"', text)
                self.assertIn("defer></script>", text)
                self.assertIn('aria-label="Switch to dark theme"', text)
                self.assertIn('title="Switch to dark theme"', text)
                self.assertIn('type="button"', text)
            self.assertIn("href=unit.html", index_out)
            self.assertIn("src=app.js", index_out)
            self.assertIn("href=../index.html", nested_out)
            for text in (index_out, nested_out):
                self.assertNotRegex(text, r"https?://")
                self.assertNotRegex(text, r"\bcdn\b")
            self.assertTrue((docs / "gnatdoc-theme.css").is_file())
            self.assertTrue((docs / "gnatdoc-theme.js").is_file())
            self.assertEqual(
                (docs / "gnatdoc-theme.css").read_bytes(),
                (ASSETS / "gnatdoc-theme.css").read_bytes(),
            )
            self.assertEqual(
                (docs / "gnatdoc-theme.js").read_bytes(),
                (ASSETS / "gnatdoc-theme.js").read_bytes(),
            )

            snapshot = {
                path: path.read_bytes() for path in sorted(docs.rglob("*")) if path.is_file()
            }
            second = run_theme(docs)
            self.assertEqual(second.returncode, 0, second.stderr)
            self.assertIn("updated 0 page(s)", second.stdout)
            after = {path: path.read_bytes() for path in sorted(docs.rglob("*")) if path.is_file()}
            self.assertEqual(after, snapshot)

    def test_partial_theme_markup_is_completed_without_duplicates(self) -> None:
        """Complete partial theme markup without duplicating tags or button."""
        with tempfile.TemporaryDirectory() as tmp:
            docs = Path(tmp)
            page = (
                '<html>\n<link rel="stylesheet" href="gnatdoc-theme.css">'
                "<body><a href=unit.html>Unit</a></body>\n"
            )
            (docs / "index.html").write_text(page, encoding="utf-8")
            result = run_theme(docs)
            self.assertEqual(result.returncode, 0, result.stderr)
            out = (docs / "index.html").read_text(encoding="utf-8")
            self.assertEqual(out.count("gnatdoc-theme.css"), 1)
            self.assertEqual(out.count("gnatdoc-theme.js"), 1)
            self.assertEqual(out.count('id="gnatdoc-theme-toggle"'), 1)

    def test_theme_assets_are_local_and_cover_both_themes(self) -> None:
        """Verify theme assets stay local and support both color themes."""
        css = (ASSETS / "gnatdoc-theme.css").read_text(encoding="utf-8")
        js = (ASSETS / "gnatdoc-theme.js").read_text(encoding="utf-8")
        for token in (
            '[data-theme="light"]',
            '[data-theme="dark"]',
            "prefers-color-scheme: dark",
            "--gd-bg",
            "--gd-fg",
            "--gd-link",
            "#gnatdoc-theme-toggle",
            "body.content",
        ):
            self.assertIn(token, css)
        for token in (
            "gnatdoc-theme",
            "localStorage",
            "try",
            "catch",
            "prefers-color-scheme: dark",
            "storage",
            "aria-label",
            "postMessage",
            "gnatdoc-theme-state",
            "parentTheme",
            "IN_FRAME",
        ):
            self.assertIn(token, js)
        for text in (css, js):
            self.assertNotRegex(text, r"https?://")
            self.assertNotIn("@import", text)
            self.assertNotIn("url(", text)


if __name__ == "__main__":
    unittest.main()
