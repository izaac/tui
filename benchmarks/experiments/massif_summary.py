#!/usr/bin/env python3
"""Summarize peak heap from a Valgrind massif raw output file (massif.out).

Prints peak heap bytes/MiB and the largest allocation tree entries by bytes.
Usage: massif_summary.py massif.out [--top N]
"""

from __future__ import annotations

import argparse
import contextlib
import re
from pathlib import Path
from typing import TYPE_CHECKING, Final

if TYPE_CHECKING:
    from collections.abc import Sequence

NODE_RE: Final = re.compile(r"^\s*n\d+:\s+(\d+)\s+(.*)$")
DEFAULT_TOP: Final = 10
MIB: Final = 1024 * 1024


def _mem_heap_bytes(line: str) -> int:
    """Parse the integer value from a mem_heap_B line, or return zero."""
    _, _, raw_value = line.partition("=")
    with contextlib.suppress(ValueError):
        return max(0, int(raw_value))
    return 0


def parse_massif(text: str) -> tuple[int, list[tuple[int, str]]]:
    """Parse massif text into (peak heap bytes, allocation tree entries)."""
    peak = 0
    tree: list[tuple[int, str]] = []
    in_peak = False
    for raw_line in text.splitlines():
        line = raw_line.rstrip("\n")
        if line.startswith("mem_heap_B="):
            peak = max(peak, _mem_heap_bytes(line))
        elif line.strip() == "heap_tree=peak":
            in_peak = True
        elif in_peak and line.startswith("snapshot="):
            in_peak = False
        elif in_peak:
            match = NODE_RE.match(line)
            if match:
                with contextlib.suppress(ValueError):
                    tree.append((max(0, int(match.group(1))), match.group(2).strip()))
    return peak, tree


def summarize_text(text: str, top: int = DEFAULT_TOP) -> str:
    """Build the peak heap summary report from massif text."""
    peak, tree = parse_massif(text)
    lines = [f"Peak heap: {peak} bytes ({peak / MIB:.2f} MiB)"]
    if not tree:
        lines.append(
            "No heap_tree=peak snapshot found (use valgrind --tool=heap-tree "
            "or run under valgrind --tool=massif with --massif-out-file)."
        )
        return "\n".join(lines)
    lines.append("Top allocation chains at peak:")
    limit = max(0, top)
    for nbytes, desc in sorted(tree, key=lambda item: -item[0])[:limit]:
        pct = (100.0 * nbytes / peak) if peak else 0.0
        lines.append(f"  {nbytes:>9} B ({pct:5.1f}%)  {desc}")
    return "\n".join(lines)


def summarize(path: str | Path, top: int = DEFAULT_TOP) -> str:
    """Read a massif output file and return its summary report."""
    text = Path(path).read_text(encoding="utf-8", errors="replace")
    return summarize_text(text, top)


def main(argv: Sequence[str] | None = None) -> int:
    """Run the massif_summary command line."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("massif_out", help="raw massif.out file")
    parser.add_argument("--top", type=int, default=DEFAULT_TOP)
    args = parser.parse_args(argv)
    massif_out = Path(args.massif_out)
    if not massif_out.exists():
        parser.error(f"no such file: {args.massif_out}")
    print(summarize(massif_out, args.top))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
