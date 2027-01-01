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

HASH = r"[0-9a-fA-F]{64}"
ID_RE = re.compile(r"""\bid\s*=\s*(?:"([0-9a-fA-F]{64})"|'([0-9a-fA-F]{64})'|([0-9a-fA-F]{64}))""")
HREF_RE = re.compile(r"""\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", re.IGNORECASE)
MISSING_HASH_RE = re.compile(rf"^{HASH}\.html(?:#(.*))?$", re.IGNORECASE)
SCHEME_RE = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:")


def html_files(docs_dir: Path) -> list[Path]:
    return sorted(p for p in docs_dir.rglob("*.html") if p.is_file())


def collect_anchors(docs_dir: Path, files: list[Path]) -> dict[str, str]:
    """Map lowercase 64-hex anchor id to its sorted-first relative HTML file."""
    anchors: dict[str, str] = {}
    for path in files:
        rel = path.relative_to(docs_dir).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        for match in ID_RE.finditer(text):
            anchor = next(group for group in match.groups() if group is not None)
            anchor = anchor.lower()
            if anchor not in anchors:
                anchors[anchor] = rel
    return anchors


def href_value(match: re.Match[str]) -> tuple[str, int]:
    for index, group in enumerate(match.groups()):
        if group is not None:
            return group, index
    raise AssertionError("href group must exist")


def rewrite_file(
    docs_dir: Path,
    path: Path,
    anchors: dict[str, str],
) -> tuple[int, str]:
    rel_dir = path.parent.relative_to(docs_dir)
    text = path.read_text(encoding="utf-8", errors="replace")
    rewritten = 0

    def replace(match: re.Match[str]) -> str:
        nonlocal rewritten
        value, group_index = href_value(match)
        if SCHEME_RE.match(value) or value.startswith("//"):
            return match.group(0)
        target = MISSING_HASH_RE.match(value)
        if not target:
            return match.group(0)
        hash_part, fragment = value.split("#", 1) if "#" in value else (value, "")
        page = hash_part[:-5]
        if (path.parent / hash_part).is_file() or (docs_dir / hash_part).is_file():
            return match.group(0)
        parent = anchors.get(page.lower())
        if parent is None:
            return match.group(0)
        rel_parent = Path(os.path.relpath(docs_dir / parent, path.parent))
        if rel_dir == Path("."):
            target_page = Path(parent).name if "/" not in parent else Path(parent).as_posix()
        else:
            target_page = rel_parent.as_posix()
        frag = fragment if fragment else page.lower()
        new_value = f"{target_page}#{frag}"
        quoted = match.group(0)
        if group_index == 0:
            rebuilt = quoted[: quoted.index('"')] + f'"{new_value}"'
        elif group_index == 1:
            rebuilt = quoted[: quoted.index("'")] + f"'{new_value}'"
        else:
            rebuilt = quoted[: quoted.index("=") + 1] + new_value
        rewritten += 1
        return rebuilt

    new_text = HREF_RE.sub(replace, text)
    if new_text != text:
        path.write_text(new_text, encoding="utf-8")
    return rewritten, new_text


def check_links(docs_dir: Path) -> list[str]:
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
            if target.startswith("/"):
                candidate = docs_dir / target.lstrip("/")
            else:
                candidate = path.parent / target
            if not candidate.is_file():
                broken.append(f"{rel}: href={value} (missing {target})")
    return broken


def main(argv: list[str]) -> int:
    if len(argv) > 2 or (len(argv) == 2 and argv[1] in ("-h", "--help")):
        print(__doc__.strip(), file=sys.stderr if len(argv) > 2 else sys.stdout)
        return 0 if len(argv) == 2 else 2
    docs_dir = Path(argv[1]) if len(argv) == 2 else Path("docs/api")
    if not docs_dir.is_dir():
        print(f"fix_gnatdoc_links: docs directory not found: {docs_dir}", file=sys.stderr)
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
        print(f"fix_gnatdoc_links: {len(broken)} broken internal link(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
