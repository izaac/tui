#!/usr/bin/env python3
"""Deterministic checks for tools/ansi_screen.py (no terminal needed)."""

from __future__ import annotations

import sys
from pathlib import Path
from typing import TYPE_CHECKING

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from ansi_screen import render_screen  # noqa: E402

if TYPE_CHECKING:
    from collections.abc import Sequence

CUP_SIZE: tuple[int, int] = (10, 2)
WIDE_SIZE: tuple[int, int] = (10, 3)
SINGLE_ROW: tuple[int, int] = (10, 1)
BRAILLE_COLS: tuple[int, int] = (4, 1)
CRLF_ROWS: tuple[int, int] = (10, 2)


def lines(screen: str) -> list[str]:
    """Split a rendered screen into rows without the final newline."""
    return screen[:-1].split("\n") if screen.endswith("\n") else screen.split("\n")


def check(
    name: str,
    actual: object,
    expected: object,
    failures: list[str],
) -> None:
    """Print one check result and record failures by name."""
    if actual == expected:
        print(f"PASS: {name}")
    else:
        failures.append(name)
        print(f"FAIL: {name}\n  actual:   {actual!r}\n  expected: {expected!r}")


def run_checks() -> int:
    """Run every parser check and return the process exit code."""
    failures: list[str] = []
    cases: Sequence[tuple[str, bytes, tuple[int, int], list[str]]] = [
        (
            "CUP overwrite",
            b"\x1b[2J\x1b[1;1Hhello\x1b[1;3HXX",
            CUP_SIZE,
            ["heXXo", ""],
        ),
        (
            "CHA column",
            b"\x1b[2;1Habc\x1b[2;5Hdef",
            CUP_SIZE,
            ["", "abc def"],
        ),
        (
            "VPA row keeps column",
            b"\x1b[3;1Htop\x1b[1d\x1b[1GLOW",
            WIDE_SIZE,
            ["LOW", "", "top"],
        ),
        (
            "CU+D and CUF",
            b"\x1b[1;1Ha\x1b[2Cb\x1b[1Bc",
            CUP_SIZE,
            ["a  b", "    c"],
        ),
        (
            "EL to end",
            b"abcdef\x1b[3G\x1b[K",
            SINGLE_ROW,
            ["ab"],
        ),
        (
            "ED screen",
            b"abc\x1b[2J",
            SINGLE_ROW,
            [""],
        ),
        (
            "SGR ignored + braille",
            b"\x1b[32m" + "\u2821".encode() + b"\x1b[0m",
            BRAILLE_COLS,
            ["\u2821"],
        ),
        (
            "DCH and ICH",
            b"abcdef\x1b[2G\x1b[2P",
            SINGLE_ROW,
            ["adef"],
        ),
        (
            "save/restore cursor",
            b"ab\x1b[sX\x1b[uY",
            SINGLE_ROW,
            ["abY"],
        ),
        (
            "CR LF",
            b"one\rtwo\r\nthree",
            CRLF_ROWS,
            ["two", "three"],
        ),
    ]
    for name, raw, (cols, rows), expected in cases:
        check(name, lines(render_screen(raw, cols, rows)), expected, failures)
    if failures:
        print(f"RESULT: FAIL ({len(failures)} failing)")
        return 1
    print("RESULT: PASS")
    return 0


def main() -> int:
    """Run the deterministic ansi_screen checks."""
    return run_checks()


if __name__ == "__main__":
    raise SystemExit(main())
