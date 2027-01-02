#!/usr/bin/env python3
"""Reconstruct the final text screen from a raw ANSI capture.

Supports the cursor positioning and erase sequences ratatui/crossterm and
the tui ANSI backend emit (CUP/CHA/VPA, relative moves, ED/EL, ICH/DCH,
save/restore cursor, SGR ignored). Wide/combining width is not modelled;
braille glyphs are single cells. Colors are dropped; use tui SVG snapshots
or the raw capture when color matters.

Usage: ansi_screen.py [--cols 120] [--rows 30] capture.raw
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import TYPE_CHECKING, Final

if TYPE_CHECKING:
    from collections.abc import Sequence

DEFAULT_COLS: Final = 80
DEFAULT_ROWS: Final = 24
TAB_WIDTH: Final = 8
MIN_SIZE: Final = 1
ERASE_ABOVE: Final = 1
ERASE_ALL: Final = 2
ERASE_ALL_AND_SCROLLBACK: Final = 3
PARTS_ANY: Final = 0
PARTS_ZERO: Final = 0


def parse_params(params: str) -> list[int]:
    """Parse a CSI parameter string into integers, treating junk as zero."""
    parts: list[int] = []
    for token in params.split(";"):
        try:
            parts.append(int(token))
        except ValueError:
            parts.append(0)
    return parts


def _param(parts: list[int], index: int, default: int = 1) -> int:
    """Return a positive CSI parameter at index, or the default."""
    if index < len(parts) and parts[index] > 0:
        return parts[index]
    return default


def _require_size(name: str, value: object) -> int:
    """Validate that a screen dimension is a positive integer."""
    if isinstance(value, bool) or not isinstance(value, int):
        msg = f"{name} must be an integer"
        raise TypeError(msg)
    if value < MIN_SIZE:
        msg = f"{name} must be >= {MIN_SIZE}, got {value}"
        raise ValueError(msg)
    return value


class Screen:
    """Mutable terminal screen state replayed from ANSI text."""

    def __init__(self, cols: int, rows: int) -> None:
        """Create a blank screen with validated dimensions."""
        self.cols = _require_size("cols", cols)
        self.rows = _require_size("rows", rows)
        self.grid: list[list[str]] = [[" "] * self.cols for _ in range(self.rows)]
        self.row = 0
        self.col = 0
        self.saved = (0, 0)

    def clamp_row(self, value: int) -> int:
        """Clamp a row index into the screen bounds."""
        return min(self.rows - 1, max(0, value))

    def clamp_col(self, value: int) -> int:
        """Clamp a column index into the screen bounds."""
        return min(self.cols - 1, max(0, value))

    def _erase_row(self, row: int, start: int, end: int) -> None:
        """Blank columns [start, end) on one row."""
        for x in range(max(0, start), min(self.cols, end)):
            self.grid[row][x] = " "

    def _blank_row(self, row: int) -> None:
        """Replace one row with spaces."""
        self.grid[row] = [" "] * self.cols

    def _csi_cursor_relative(self, final: str, parts: list[int]) -> None:
        """Apply a relative cursor movement CSI sequence."""
        amount = _param(parts, 0)
        if final == "A":
            self.row = self.clamp_row(self.row - amount)
        elif final == "B":
            self.row = self.clamp_row(self.row + amount)
        elif final == "C":
            self.col = self.clamp_col(self.col + amount)
        elif final == "D":
            self.col = self.clamp_col(self.col - amount)
        elif final == "E":
            self.row = self.clamp_row(self.row + amount)
            self.col = 0
        elif final == "F":
            self.row = self.clamp_row(self.row - amount)
            self.col = 0

    def _csi_cursor(self, final: str, parts: list[int]) -> None:
        """Apply a cursor movement CSI sequence."""
        if final in "Hf":
            self.row = self.clamp_row(_param(parts, 0) - 1)
            self.col = self.clamp_col(_param(parts, 1) - 1)
        elif final == "G":
            self.col = self.clamp_col(_param(parts, 0) - 1)
        elif final == "d":
            self.row = self.clamp_row(_param(parts, 0) - 1)
        elif final in "ABCDEF":
            self._csi_cursor_relative(final, parts)
        elif final == "s":
            self.saved = (self.row, self.col)
        elif final == "u":
            self.row, self.col = self.saved

    def _csi_erase_display(self, parts: list[int]) -> None:
        """Apply an ED erase-display sequence."""
        mode = _param(parts, 0, PARTS_ZERO)
        if mode in (ERASE_ALL, ERASE_ALL_AND_SCROLLBACK):
            self.grid = [[" "] * self.cols for _ in range(self.rows)]
        elif mode == PARTS_ANY:
            self._erase_row(self.row, self.col, self.cols)
            for row in range(self.row + 1, self.rows):
                self._blank_row(row)
        elif mode == ERASE_ABOVE:
            for row in range(self.row):
                self._blank_row(row)
            self._erase_row(self.row, 0, self.col + 1)

    def _csi_erase_line(self, final: str, parts: list[int]) -> None:
        """Apply an EL/ECH erase sequence."""
        if final == "K":
            mode = _param(parts, 0, PARTS_ZERO)
            if mode == PARTS_ZERO:
                self._erase_row(self.row, self.col, self.cols)
            elif mode == ERASE_ABOVE:
                self._erase_row(self.row, 0, self.col + 1)
            elif mode == ERASE_ALL:
                self._blank_row(self.row)
        elif final == "X":
            shift = min(self.cols, _param(parts, 0))
            self._erase_row(self.row, self.col, self.col + shift)

    def _csi_erase(self, final: str, parts: list[int]) -> None:
        """Apply an erase CSI sequence."""
        if final == "J":
            self._csi_erase_display(parts)
        elif final in "KX":
            self._csi_erase_line(final, parts)

    def _csi_edit(self, final: str, parts: list[int]) -> None:
        """Apply insert/delete character CSI sequences."""
        shift = min(self.cols, _param(parts, 0))
        if final == "P":
            row = self.grid[self.row]
            self.grid[self.row] = (row[: self.col] + row[self.col + shift :] + [" "] * shift)[
                : self.cols
            ]
        elif final == "@":
            row = self.grid[self.row]
            self.grid[self.row] = (row[: self.col] + [" "] * shift + row[self.col :])[: self.cols]

    def handle_csi(self, final: str, params: str) -> None:
        """Apply one complete CSI sequence."""
        parts = parse_params(params)
        if final in "HfGdABCDEFsu":
            self._csi_cursor(final, parts)
        elif final in "JKX":
            self._csi_erase(final, parts)
        elif final in "P@":
            self._csi_edit(final, parts)

    def _consume_char(self, ch: str) -> None:
        """Apply one non-escape character to cursor or grid."""
        if ch == "\r":
            self.col = PARTS_ZERO
        elif ch == "\n":
            self.row = self.clamp_row(self.row + 1)
        elif ch == "\b":
            self.col = self.clamp_col(self.col - 1)
        elif ch == "\t":
            self.col = self.clamp_col((self.col // TAB_WIDTH + 1) * TAB_WIDTH)
        elif ch >= " ":
            if 0 <= self.row < self.rows and 0 <= self.col < self.cols:
                self.grid[self.row][self.col] = ch
            self.col += 1
            if self.col >= self.cols:
                self.col = self.cols - 1

    def feed(self, text: str) -> None:
        """Consume ANSI text and update the screen grid in place."""
        i = 0
        n = len(text)
        while i < n:
            ch = text[i]
            if ch == "\x1b":
                if i + 1 < n and text[i + 1] == "[":
                    j = i + 2
                    while j < n and not ("@" <= text[j] <= "~"):
                        j += 1
                    if j >= n:
                        break
                    params = text[i + 2 : j].lstrip("?<=>!")
                    final = text[j]
                    i = j + 1
                    self.handle_csi(final, params)
                    continue
                i += 2
                continue
            self._consume_char(ch)
            i += 1

    def render(self) -> str:
        """Return the stripped screen rows joined by newlines."""
        return "\n".join("".join(row).rstrip() for row in self.grid) + "\n"


def render_screen(data: bytes | str, cols: int, rows: int) -> str:
    """Render raw ANSI bytes or text into a plain final screen string."""
    if type(data) not in (bytes, str):
        msg = "data must be bytes or str"
        raise TypeError(msg)
    text = data.decode("utf-8", errors="replace") if isinstance(data, bytes) else data
    screen = Screen(cols, rows)
    screen.feed(text)
    return screen.render()


def main(argv: Sequence[str] | None = None) -> int:
    """Run the ansi_screen command line."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("capture", help="raw ANSI capture file")
    parser.add_argument("--cols", type=int, default=DEFAULT_COLS)
    parser.add_argument("--rows", type=int, default=DEFAULT_ROWS)
    parser.add_argument("--out", default="-")
    args = parser.parse_args(argv)
    capture = Path(args.capture)
    screen = render_screen(capture.read_bytes(), args.cols, args.rows)
    if args.out == "-":
        sys.stdout.write(screen)
    else:
        Path(args.out).write_text(screen, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
