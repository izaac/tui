#!/usr/bin/env python3
"""Deterministic check for massif_summary.py using a tiny synthetic sample."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from massif_summary import summarize  # noqa: E402

SAMPLE = """\
desc: (none)
cmd: ./demo
time_unit: B
#-----------
snapshot=1
#-----------
time=10
mem_heap_B=1000
mem_heap_extra_B=0
mem_stacks_B=0
heap_tree=peak
n3: 1000 (heap allocation functions) malloc/new/new[]
 n2: 700 0x1: tui.buffer.create
  n1: 400 0x2: tui.buffer.adjust
   n0: 300 0x3: caller
 n1: 300 0x4: other
#-----------
snapshot=2
#-----------
time=20
mem_heap_B=1200
mem_heap_extra_B=0
mem_stacks_B=0
heap_tree=empty
"""

path = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".massif-sample.out")
with open(path, "w", encoding="utf-8") as fh:
    fh.write(SAMPLE)
try:
    out = summarize(path, top=3)
finally:
    os.remove(path)

checks = [
    ("peak 1200 bytes", "Peak heap: 1200 bytes" in out),
    ("top entry first", out.splitlines()[2].strip().startswith("1000 B")),
    ("second entry", "700 B" in out),
    ("caller listed", "tui.buffer.adjust" in out),
]
failures = [name for name, ok in checks if not ok]
for name, ok in checks:
    print(("PASS: " if ok else "FAIL: ") + name)
if failures:
    print("RESULT: FAIL")
    sys.exit(1)
print("RESULT: PASS")
