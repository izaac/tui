#!/usr/bin/env python3
"""Repair GNATdoc 26 nested-entity links in generated HTML docs.

GNATdoc 26 emits index links for nested entities such as Tui.Terminal.Frame as
``<64hex>.html`` even though no such page is generated; the entity lives as an
anchor ``id=<64hex>`` inside its parent unit page.  This tool scans every HTML
file under the docs directory, collects the 64-hex anchor ids present in each
file, and rewrites any link to a missing ``<hash>.html`` (optionally with a
fragment) to ``<parent-file>.html#<hash>``.  An existing fragment is kept;
otherwise the entity hash becomes the fragment.  Quoted and unquoted attribute
styles are preserved.

After rewriting, every internal HTML link must resolve to an existing file
under the docs directory; otherwise the tool lists the broken links and exits
nonzero.

Usage: python3 tools/fix_gnatdoc_links.py [DOCS_DIR]
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path
from typing import Final

HASH: Final = r"[0-9a-fA-F]{64}"
ID_RE: Final = re.compile(rf"""\bid\s*=\s*(?:"({HASH})"|'({HASH})'|({HASH}))""")
HREF_RE: Final = re.compile(
    r"""\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""",
    re.IGNORECASE,
)
MISSING_HASH_RE: Final = re.compile(rf"^{HASH}\.html(?:#(.*))?$", re.IGNORECASE)
SCHEME_RE: Final = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:")
EXPECTED_ARGS: Final = 2
QUOTE_GROUP: Final = 0
SINGLE_QUOTE_GROUP: Final = 1


def usage_text() -> str:
    """Return the module docstring text for help output."""
    return (__doc__ or "").strip()


def html_files(docs_dir: Path) -> list[Path]:
    """Return sorted HTML files under docs_dir."""
    return sorted(path for path in docs_dir.rglob("*.html") if path.is_file())


def collect_anchors(docs_dir: Path, files: list[Path]) -> dict[str, str]:
    """Map lowercase 64-hex anchor id to its sorted-first relative HTML file."""
    anchors: dict[str, str] = {}
    for path in files:
        rel = path.relative_to(docs_dir).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        for match in ID_RE.finditer(text):
            anchors_candidate = (group for group in match.groups() if group is not None)
            anchor = next(anchors_candidate, None)
            if anchor is None:
                continue
            lowered = anchor.lower()
            if lowered not in anchors:
                anchors[lowered] = rel
    return anchors


def href_value(match: re.Match[str]) -> tuple[str, int]:
    """Extract the first href group and its group index from a match."""
    for index, group in enumerate(match.groups()):
        if group is not None:
            return group, index
    msg = "href match must contain a capture group"
    raise ValueError(msg)


def _rebuild_href(quoted: str, group_index: int, new_value: str) -> str:
    """Replace the attribute value in a matched href fragment."""
    if group_index == QUOTE_GROUP:
        return quoted[: quoted.index('"')] + f'"{new_value}"'
    if group_index == SINGLE_QUOTE_GROUP:
        return quoted[: quoted.index("'")] + f"'{new_value}'"
    return quoted[: quoted.index("=") + 1] + new_value


def _rewrite_match(
    match: re.Match[str],
    path: Path,
    docs_dir: Path,
    anchors: dict[str, str],
    rel_dir: Path,
) -> str | None:
    """Return a rewritten href fragment, or None when it stays unchanged."""
    value, group_index = href_value(match)
    if SCHEME_RE.match(value) or value.startswith("//"):
        return None
    if not MISSING_HASH_RE.match(value):
        return None
    hash_part, _, fragment = value.partition("#")
    page = hash_part[:-5]
    if (path.parent / hash_part).is_file() or (docs_dir / hash_part).is_file():
        return None
    parent = anchors.get(page.lower())
    if parent is None:
        return None
    rel_parent = Path(os.path.relpath(docs_dir / parent, path.parent))
    if rel_dir == Path():
        target_page = Path(parent).name if "/" not in parent else Path(parent).as_posix()
    else:
        target_page = rel_parent.as_posix()
    frag = fragment or page.lower()
    new_value = f"{target_page}#{frag}"
    return _rebuild_href(match.group(0), group_index, new_value)


def rewrite_text(
    docs_dir: Path,
    path: Path,
    text: str,
    anchors: dict[str, str],
) -> tuple[int, str]:
    """Rewrite one HTML document's text and return (count, new_text)."""
    rel_dir = path.parent.relative_to(docs_dir)
    count = 0

    def replace(match: re.Match[str]) -> str:
        """Substitute one href match when it targets a nested entity."""
        nonlocal count
        rebuilt = _rewrite_match(match, path, docs_dir, anchors, rel_dir)
        if rebuilt is None:
            return match.group(0)
        count += 1
        return rebuilt

    new_text = HREF_RE.sub(replace, text)
    return count, new_text


def rewrite_file(
    docs_dir: Path,
    path: Path,
    anchors: dict[str, str],
) -> tuple[int, str]:
    """Rewrite one HTML file in place and return (count, new_text)."""
    text = path.read_text(encoding="utf-8", errors="replace")
    rewritten, new_text = rewrite_text(docs_dir, path, text, anchors)
    if new_text != text:
        path.write_text(new_text, encoding="utf-8")
    return rewritten, new_text


def check_links(docs_dir: Path) -> list[str]:
    """Return descriptions of broken internal HTML links under docs_dir."""
    broken: list[str] = []
    for path in html_files(docs_dir):
        rel = path.relative_to(docs_dir).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        for match in HREF_RE.finditer(text):
            value, _ = href_value(match)
            if not value or value.startswith("#"):
                continue
            if SCHEME_RE.match(value) or value.startswith("//"):
                continue
            target = value.split("#", 1)[0].split("?", 1)[0]
            if not target.lower().endswith(".html"):
                continue
            candidate = (
                docs_dir / target.lstrip("/") if target.startswith("/") else path.parent / target
            )
            if not candidate.is_file():
                broken.append(f"{rel}: href={value} (missing {target})")
    return broken


def main(argv: list[str]) -> int:
    """Run the fix_gnatdoc_links command line."""
    if len(argv) > EXPECTED_ARGS or (len(argv) == EXPECTED_ARGS and argv[1] in ("-h", "--help")):
        print(
            usage_text(),
            file=sys.stderr if len(argv) > EXPECTED_ARGS else sys.stdout,
        )
        return 0 if len(argv) == EXPECTED_ARGS else 2
    docs_dir = Path(argv[1]) if len(argv) == EXPECTED_ARGS else Path("docs/api")
    if not docs_dir.is_dir():
        print(
            f"fix_gnatdoc_links: docs directory not found: {docs_dir}",
            file=sys.stderr,
        )
        return 1
    files = html_files(docs_dir)
    if not files:
        print(f"fix_gnatdoc_links: no HTML files under {docs_dir}", file=sys.stderr)
        return 1

    anchors = collect_anchors(docs_dir, files)
    rewritten = 0
    for path in files:
        count, _ = rewrite_file(docs_dir, path, anchors)
        rewritten += count

    broken = check_links(docs_dir)
    print(f"fix_gnatdoc_links: rewrote {rewritten} link(s)")
    if broken:
        for entry in broken:
            print(f"broken: {entry}", file=sys.stderr)
        print(
            f"fix_gnatdoc_links: {len(broken)} broken internal link(s)",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
