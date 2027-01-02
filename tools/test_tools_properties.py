#!/usr/bin/env python3
"""Deterministic Hypothesis property tests for the shared tui Python tools."""

from __future__ import annotations

import struct
import sys
import tempfile
from datetime import timedelta
from pathlib import Path
from typing import Final

from hypothesis import given, settings
from hypothesis import strategies as st

sys.dont_write_bytecode = True
TOOLS_DIR: Final = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS_DIR))

import ansi_screen  # noqa: E402
import apply_gnatdoc_theme  # noqa: E402
import fix_gnatdoc_links  # noqa: E402
import pty_capture  # noqa: E402

MAX_EXAMPLES: Final = 40
DEADLINE: Final = timedelta(milliseconds=1000)
SETTINGS: Final = settings(
    max_examples=MAX_EXAMPLES,
    deadline=DEADLINE,
    derandomize=True,
)
PRINTABLE_ALPHABET: Final = st.characters(blacklist_categories=("Cc", "Cs"))
HASH_TEXT: Final = st.text(alphabet="0123456789abcdef", min_size=64, max_size=64)


class PropertyFailureError(RuntimeError):
    """Raised when a property check fails."""


def expect(condition: bool, message: str) -> None:
    """Raise PropertyFailureError when a property check fails."""
    if not condition:
        raise PropertyFailureError(message)


@SETTINGS
@given(
    data=st.binary(max_size=256),
    cols=st.integers(min_value=1, max_value=40),
    rows=st.integers(min_value=1, max_value=20),
)
def property_render_total(data: bytes, cols: int, rows: int) -> None:
    """Render arbitrary bytes into rows of bounded width without raising."""
    screen = ansi_screen.render_screen(data, cols, rows)
    rendered_rows = screen.split("\n")
    expect(rendered_rows[-1] == "", "rendered screen must end with newline")
    rendered_rows = rendered_rows[:-1]
    expect(len(rendered_rows) == rows, f"expected {rows} rows, got {len(rendered_rows)}")
    for row in rendered_rows:
        expect(len(row) <= cols, f"row wider than {cols}: {row!r}")
        expect(
            all(ord(ch) >= 32 for ch in row),
            f"control character leaked into row: {row!r}",
        )


@SETTINGS
@given(data=st.text(max_size=128))
def property_parse_params_total(data: str) -> None:
    """CSI parameter parsing is total and preserves token count."""
    parts = ansi_screen.parse_params(data)
    expect(
        len(parts) == data.count(";") + 1,
        f"unexpected parameter count for {data!r}: {parts!r}",
    )


@SETTINGS
@given(
    cols=st.integers(min_value=1, max_value=1000),
    rows=st.integers(min_value=1, max_value=1000),
)
def property_winsize_roundtrip(cols: int, rows: int) -> None:
    """Winsize encoding round-trips dimensions."""
    packed = pty_capture.winsize_bytes(cols, rows)
    expect(len(packed) == 8, "winsize struct must be 8 bytes")
    unpacked = struct.unpack("HHHH", packed)
    expect(unpacked == (rows, cols, 0, 0), f"winsize mismatch: {unpacked!r}")


@SETTINGS
@given(value=st.integers(min_value=0, max_value=1_000_000_000))
def property_parse_vm_hwm_roundtrip(value: int) -> None:
    """Round-trip a clean VmHWM status line exactly."""
    parsed = pty_capture.parse_vm_hwm_kb(f"VmHWM:\t{value} kB\n")
    expect(parsed == value, f"VmHWM round-trip failed for {value}: {parsed}")


@SETTINGS
@given(noise=st.text(alphabet="abc \n", max_size=40))
def property_parse_vm_hwm_total(noise: str) -> None:
    """VmHWM status parsing is total and non-negative on arbitrary noise."""
    parsed = pty_capture.parse_vm_hwm_kb(noise)
    expect(parsed >= 0, "VmHWM must be non-negative")


@SETTINGS
@given(text=st.text(alphabet=PRINTABLE_ALPHABET, max_size=120))
def property_theme_helpers_idempotent(text: str) -> None:
    """Theme markup helpers are idempotent and never raise."""
    docs_dir = Path(__file__).resolve().parent / "fake-docs"
    page = docs_dir / "page.html"
    linked, _ = apply_gnatdoc_theme.ensure_asset_link(text, page, docs_dir)
    linked_again, changed_again = apply_gnatdoc_theme.ensure_asset_link(linked, page, docs_dir)
    expect(
        not changed_again and linked_again == linked,
        "asset link injection must be idempotent",
    )
    scripted, _ = apply_gnatdoc_theme.ensure_script(text, page, docs_dir)
    scripted_again, script_changed = apply_gnatdoc_theme.ensure_script(scripted, page, docs_dir)
    expect(
        not script_changed and scripted_again == scripted,
        "script injection must be idempotent",
    )
    injected, _ = apply_gnatdoc_theme.inject_text(text, page, docs_dir)
    injected_again, changed = apply_gnatdoc_theme.inject_text(injected, page, docs_dir)
    expect(not changed and injected_again == injected, "theme injection must be idempotent")
    expect(
        apply_gnatdoc_theme.theme_complete(injected),
        "injected theme markup must be complete",
    )


@SETTINGS
@given(
    text=st.text(alphabet=PRINTABLE_ALPHABET, max_size=160),
    anchors=st.dictionaries(
        keys=HASH_TEXT,
        values=st.sampled_from(["unit.html", "sub/unit.html", "index.html"]),
        max_size=3,
    ),
)
def property_link_rewrite_total(text: str, anchors: dict[str, str]) -> None:
    """Link rewriting is total, non-negative, and leaves other text alone."""
    with tempfile.TemporaryDirectory() as tmp:
        docs_dir = Path(tmp)
        page = docs_dir / "index.html"
        count, rewritten = fix_gnatdoc_links.rewrite_text(docs_dir, page, text, anchors)
        expect(count >= 0, "rewrite count must be non-negative")
        expect(
            count != 0 or rewritten == text,
            "zero rewrites must leave text unchanged",
        )


@SETTINGS
@given(text=st.text(max_size=200))
def property_href_value_total(text: str) -> None:
    """Every href regex match yields a value and valid group index."""
    for match in fix_gnatdoc_links.HREF_RE.finditer(text):
        value, group_index = fix_gnatdoc_links.href_value(match)
        expect(group_index in (0, 1, 2), f"bad group index for {match.group(0)!r}")
        expect(value in match.group(0), f"bad href extraction for {match.group(0)!r}")


PROPERTIES: Final = (
    property_render_total,
    property_parse_params_total,
    property_winsize_roundtrip,
    property_parse_vm_hwm_roundtrip,
    property_parse_vm_hwm_total,
    property_theme_helpers_idempotent,
    property_link_rewrite_total,
    property_href_value_total,
)


def main() -> int:
    """Run every property test."""
    for prop in PROPERTIES:
        prop()
    print(f"PROPERTY PASS: {len(PROPERTIES)} properties")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
