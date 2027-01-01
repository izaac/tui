#!/usr/bin/env python3
"""Inject the light/dark theme picker into generated GNATdoc HTML docs.

Copies docs/gnatdoc-theme.css and docs/gnatdoc-theme.js into the docs
directory (default docs/api) and injects a relative stylesheet link, a
deferred script tag, and a fixed top-right theme toggle button into every
HTML page.  The operation is idempotent: running it again does not duplicate
links, scripts, or the button, and leaves unrelated markup untouched.

Usage: python3 tools/apply_gnatdoc_theme.py [DOCS_DIR]
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

CSS_NAME = "gnatdoc-theme.css"
JS_NAME = "gnatdoc-theme.js"
ASSET_VERSION = "2"
CSS_URL = f"{CSS_NAME}?v={ASSET_VERSION}"
JS_URL = f"{JS_NAME}?v={ASSET_VERSION}"
ASSET_DIR = Path(__file__).resolve().parent.parent / "docs"
BUTTON_ID = "gnatdoc-theme-toggle"
BUTTON_HTML = (
    f'<button type="button" id="{BUTTON_ID}" class="gnatdoc-theme-toggle" '
    'aria-label="Switch to dark theme" title="Switch to dark theme">Dark</button>'
)
THEME_CSS_RE = re.compile(r"""<link\b[^>]*href\s*=\s*(?:"[^"]*gnatdoc-theme\.css"|'[^']*gnatdoc-theme\.css'|[^\s>]*gnatdoc-theme\.css)""", re.IGNORECASE)
THEME_JS_RE = re.compile(r"""<script\b[^>]*src\s*=\s*(?:"[^"]*gnatdoc-theme\.js"|'[^']*gnatdoc-theme\.js'|[^\s>]*gnatdoc-theme\.js)""", re.IGNORECASE)
BUTTON_RE = re.compile(rf"""\bid\s*=\s*(?:"{BUTTON_ID}"|'{BUTTON_ID}'|{BUTTON_ID})(?=[\s>])""")
GNATDOC_CSS_RE = re.compile(r"""<link\b[^>]*href\s*=\s*(?:"[^"]*gnatdoc\.css"|'[^']*gnatdoc\.css'|[^\s>]*gnatdoc\.css)[^>]*>""", re.IGNORECASE)
HTML_TAG_RE = re.compile(r"<html\b[^>]*>", re.IGNORECASE)
BODY_END_RE = re.compile(r"</body\s*>", re.IGNORECASE)


def html_files(docs_dir: Path) -> list[Path]:
    return sorted(p for p in docs_dir.rglob("*.html") if p.is_file())


def url_prefix(path: Path, docs_dir: Path) -> str:
    rel_dir = path.parent.relative_to(docs_dir)
    depth = len(rel_dir.parts)
    return "../" * depth


def ensure_asset_link(text: str, page: Path, docs_dir: Path) -> tuple[str, bool]:
    if THEME_CSS_RE.search(text):
        return text, False
    prefix = url_prefix(page, docs_dir)
    tag = f'<link rel="stylesheet" href="{prefix}{CSS_URL}">'
    gnatdoc = GNATDOC_CSS_RE.search(text)
    if gnatdoc:
        end = gnatdoc.end()
        return text[:end] + tag + text[end:], True
    html = HTML_TAG_RE.search(text)
    if html:
        end = html.end()
        return text[:end] + "\n" + tag + text[end:], True
    return tag + "\n" + text, True


def ensure_script(text: str, page: Path, docs_dir: Path) -> tuple[str, bool]:
    if THEME_JS_RE.search(text):
        return text, False
    prefix = url_prefix(page, docs_dir)
    tag = f'<script src="{prefix}{JS_URL}" defer></script>'
    body_end = BODY_END_RE.search(text)
    if body_end:
        start = body_end.start()
        return text[:start] + tag + text[start:], True
    if text and not text.endswith("\n"):
        text += "\n"
    return text + tag + "\n", True


def inject_page(page: Path, docs_dir: Path) -> bool:
    original = page.read_text(encoding="utf-8", errors="replace")
    text, changed_css = ensure_asset_link(original, page, docs_dir)
    script_start = text.find(f'src="{url_prefix(page, docs_dir)}{JS_URL}"')
    if BUTTON_RE.search(text):
        changed_button = False
    else:
        if script_start != -1:
            tag_start = text.rfind("<script", 0, script_start)
            if tag_start == -1:
                tag_start = script_start
            text = text[:tag_start] + BUTTON_HTML + "\n" + text[tag_start:]
        else:
            body_end = BODY_END_RE.search(text)
            if body_end:
                start = body_end.start()
                text = text[:start] + BUTTON_HTML + "\n" + text[start:]
            else:
                if text and not text.endswith("\n"):
                    text += "\n"
                text += BUTTON_HTML + "\n"
        changed_button = True
    text, changed_script = ensure_script(text, page, docs_dir)
    if text != original:
        page.write_text(text, encoding="utf-8")
        return True
    return changed_css or changed_script or changed_button


def copy_assets(docs_dir: Path) -> None:
    for name in (CSS_NAME, JS_NAME):
        source = ASSET_DIR / name
        if not source.is_file():
            raise FileNotFoundError(f"theme asset not found: {source}")
        destination = docs_dir / name
        destination.write_bytes(source.read_bytes())


def main(argv: list[str]) -> int:
    if len(argv) > 2 or (len(argv) == 2 and argv[1] in ("-h", "--help")):
        print(__doc__.strip(), file=sys.stderr if len(argv) > 2 else sys.stdout)
        return 0 if len(argv) == 2 else 2
    docs_dir = Path(argv[1]) if len(argv) == 2 else Path("docs/api")
    if not docs_dir.is_dir():
        print(f"apply_gnatdoc_theme: docs directory not found: {docs_dir}", file=sys.stderr)
        return 1
    files = html_files(docs_dir)
    if not files:
        print(f"apply_gnatdoc_theme: no HTML files under {docs_dir}", file=sys.stderr)
        return 1
    try:
        copy_assets(docs_dir)
    except OSError as error:
        print(f"apply_gnatdoc_theme: {error}", file=sys.stderr)
        return 1
    updated = 0
    for page in files:
        if inject_page(page, docs_dir):
            updated += 1
    missing = [
        page.relative_to(docs_dir).as_posix()
        for page in files
        if not (THEME_CSS_RE.search(page.read_text(encoding="utf-8", errors="replace"))
                and THEME_JS_RE.search(page.read_text(encoding="utf-8", errors="replace"))
                and BUTTON_RE.search(page.read_text(encoding="utf-8", errors="replace")))
    ]
    if missing:
        for entry in missing:
            print(f"apply_gnatdoc_theme: theme incomplete in {entry}", file=sys.stderr)
        return 1
    print(f"apply_gnatdoc_theme: updated {updated} page(s) in {docs_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
