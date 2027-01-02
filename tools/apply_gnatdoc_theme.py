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
import sys
from pathlib import Path
from typing import Final

CSS_NAME: Final = "gnatdoc-theme.css"
JS_NAME: Final = "gnatdoc-theme.js"
ASSET_VERSION: Final = "2"
CSS_URL: Final = f"{CSS_NAME}?v={ASSET_VERSION}"
JS_URL: Final = f"{JS_NAME}?v={ASSET_VERSION}"
ASSET_DIR: Final = Path(__file__).resolve().parent.parent / "docs"
BUTTON_ID: Final = "gnatdoc-theme-toggle"
BUTTON_HTML: Final = (
    f'<button type="button" id="{BUTTON_ID}" class="gnatdoc-theme-toggle" '
    'aria-label="Switch to dark theme" title="Switch to dark theme">Dark</button>'
)
THEME_CSS_RE: Final = re.compile(
    r"""<link\b[^>]*href\s*=\s*(?:"[^"]*gnatdoc-theme\.css"|'[^']*gnatdoc-theme\.css'|[^\s>]*gnatdoc-theme\.css)""",
    re.IGNORECASE,
)
THEME_JS_RE: Final = re.compile(
    r"""<script\b[^>]*src\s*=\s*(?:"[^"]*gnatdoc-theme\.js"|'[^']*gnatdoc-theme\.js'|[^\s>]*gnatdoc-theme\.js)""",
    re.IGNORECASE,
)
BUTTON_RE: Final = re.compile(
    rf"""\bid\s*=\s*(?:"{BUTTON_ID}"|'{BUTTON_ID}'|{BUTTON_ID})(?=[\s>])"""
)
GNATDOC_CSS_RE: Final = re.compile(
    r"""<link\b[^>]*href\s*=\s*(?:"[^"]*gnatdoc\.css"|'[^']*gnatdoc\.css'|[^\s>]*gnatdoc\.css)[^>]*>""",
    re.IGNORECASE,
)
HTML_TAG_RE: Final = re.compile(r"<html\b[^>]*>", re.IGNORECASE)
BODY_END_RE: Final = re.compile(r"</body\s*>", re.IGNORECASE)
CLI_ARGS: Final = 2


def usage_text() -> str:
    """Return the module docstring text for help output."""
    return (__doc__ or "").strip()


def html_files(docs_dir: Path) -> list[Path]:
    """Return sorted HTML files under docs_dir."""
    return sorted(path for path in docs_dir.rglob("*.html") if path.is_file())


def url_prefix(path: Path, docs_dir: Path) -> str:
    """Return the relative prefix from a page to docs_dir."""
    try:
        rel_dir = path.parent.relative_to(docs_dir)
    except ValueError as error:
        msg = f"page {path} is not under docs directory {docs_dir}"
        raise ValueError(msg) from error
    return "../" * len(rel_dir.parts)


def ensure_asset_link(text: str, page: Path, docs_dir: Path) -> tuple[str, bool]:
    """Ensure the page links the theme stylesheet; return (text, changed)."""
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
    """Ensure the page loads the theme script; return (text, changed)."""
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


def _insert_before_body(text: str, fragment: str) -> str:
    """Insert a fragment before </body>, or append at the end."""
    body_end = BODY_END_RE.search(text)
    if body_end:
        start = body_end.start()
        return text[:start] + fragment + text[start:]
    if text and not text.endswith("\n"):
        text += "\n"
    return text + fragment + "\n"


def inject_text(text: str, page: Path, docs_dir: Path) -> tuple[str, bool]:
    """Inject theme markup into one HTML document; return (text, changed)."""
    original = text
    text, _ = ensure_asset_link(text, page, docs_dir)
    if BUTTON_RE.search(text):
        changed_button = False
    else:
        script_start = text.find(f'src="{url_prefix(page, docs_dir)}{JS_URL}"')
        if script_start != -1:
            tag_start = text.rfind("<script", 0, script_start)
            if tag_start == -1:
                tag_start = script_start
            text = text[:tag_start] + BUTTON_HTML + "\n" + text[tag_start:]
        else:
            text = _insert_before_body(text, BUTTON_HTML + "\n")
        changed_button = True
    text, changed_script = ensure_script(text, page, docs_dir)
    changed = text != original or changed_button or changed_script
    return text, changed


def inject_page(page: Path, docs_dir: Path) -> bool:
    """Apply theme markup to one page file and report whether it changed."""
    original = page.read_text(encoding="utf-8", errors="replace")
    text, changed = inject_text(original, page, docs_dir)
    if text != original:
        page.write_text(text, encoding="utf-8")
    return changed


def copy_assets(docs_dir: Path) -> None:
    """Copy the local theme CSS and JS assets into docs_dir."""
    for name in (CSS_NAME, JS_NAME):
        source = ASSET_DIR / name
        if not source.is_file():
            msg = f"theme asset not found: {source}"
            raise FileNotFoundError(msg)
        destination = docs_dir / name
        destination.write_bytes(source.read_bytes())


def theme_complete(text: str) -> bool:
    """Report whether HTML text already carries all theme markup."""
    return bool(THEME_CSS_RE.search(text) and THEME_JS_RE.search(text) and BUTTON_RE.search(text))


def main(argv: list[str]) -> int:
    """Run the apply_gnatdoc_theme command line."""
    if len(argv) > CLI_ARGS or (len(argv) == CLI_ARGS and argv[1] in ("-h", "--help")):
        print(
            usage_text(),
            file=sys.stderr if len(argv) > CLI_ARGS else sys.stdout,
        )
        return 0 if len(argv) == CLI_ARGS else 2
    docs_dir = Path(argv[1]) if len(argv) == CLI_ARGS else Path("docs/api")
    if not docs_dir.is_dir():
        print(
            f"apply_gnatdoc_theme: docs directory not found: {docs_dir}",
            file=sys.stderr,
        )
        return 1
    files = html_files(docs_dir)
    if not files:
        print(
            f"apply_gnatdoc_theme: no HTML files under {docs_dir}",
            file=sys.stderr,
        )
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
        if not theme_complete(page.read_text(encoding="utf-8", errors="replace"))
    ]
    if missing:
        for entry in missing:
            print(
                f"apply_gnatdoc_theme: theme incomplete in {entry}",
                file=sys.stderr,
            )
        return 1
    print(f"apply_gnatdoc_theme: updated {updated} page(s) in {docs_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
