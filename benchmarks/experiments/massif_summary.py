#!/usr/bin/env python3
"""Summarize peak heap from a Valgrind massif raw output file (massif.out).

Prints peak heap bytes/MiB and the largest allocation tree entries by bytes.
Usage: massif_summary.py massif.out [--top N]
"""
import argparse
import os
import re
import sys

NODE_RE = re.compile(r"^\s*n\d+:\s+(\d+)\s+(.*)$")


def summarize(path, top=10):
    peak = 0
    tree = []
    in_peak = False
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if line.startswith("mem_heap_B="):
                try:
                    peak = max(peak, int(line.split("=", 1)[1]))
                except ValueError:
                    pass
            elif line.strip() == "heap_tree=peak":
                in_peak = True
            elif in_peak and line.startswith("snapshot="):
                in_peak = False
            elif in_peak and line.startswith("mem_heap_B="):
                try:
                    peak = max(peak, int(line.split("=", 1)[1]))
                except ValueError:
                    pass
            elif in_peak:
                match = NODE_RE.match(line)
                if match:
                    tree.append((int(match.group(1)), match.group(2).strip()))
    lines = [f"Peak heap: {peak} bytes ({peak / (1024 * 1024):.2f} MiB)"]
    if not tree:
        lines.append("No heap_tree=peak snapshot found (use valgrind --tool=heap-tree "
                     "or run under valgrind --tool=massif with --massif-out-file).")
        return "\n".join(lines)
    lines.append("Top allocation chains at peak:")
    for nbytes, desc in sorted(tree, key=lambda item: -item[0])[:top]:
        pct = (100.0 * nbytes / peak) if peak else 0.0
        lines.append(f"  {nbytes:>9} B ({pct:5.1f}%)  {desc}")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("massif_out", help="raw massif.out file")
    parser.add_argument("--top", type=int, default=10)
    args = parser.parse_args()
    if not os.path.exists(args.massif_out):
        parser.error(f"no such file: {args.massif_out}")
    print(summarize(args.massif_out, args.top))


if __name__ == "__main__":
    main()
