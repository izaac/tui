#!/usr/bin/env python3
"""Deterministic Hypothesis property tests for benchmark helper logic."""

from __future__ import annotations

import sys
from datetime import timedelta
from pathlib import Path
from typing import Final

from hypothesis import given, settings
from hypothesis import strategies as st

sys.dont_write_bytecode = True
BENCH_DIR: Final = Path(__file__).resolve().parent
sys.path.insert(0, str(BENCH_DIR))
sys.path.insert(0, str(BENCH_DIR / "experiments"))

import massif_summary  # noqa: E402
import run  # noqa: E402

MAX_EXAMPLES: Final = 40
DEADLINE: Final = timedelta(milliseconds=1000)
SETTINGS: Final = settings(
    max_examples=MAX_EXAMPLES,
    deadline=DEADLINE,
    derandomize=True,
)


class PropertyFailureError(RuntimeError):
    """Raised when a property check fails."""


def expect(condition: bool, message: str) -> None:
    """Raise PropertyFailureError when a property check fails."""
    if not condition:
        raise PropertyFailureError(message)


@SETTINGS
@given(value=st.integers(min_value=0, max_value=1_000_000_000))
def property_parse_vm_hwm_roundtrip(value: int) -> None:
    """Round-trip a clean VmHWM status line exactly."""
    parsed = run.parse_vm_hwm_kb(f"VmHWM:\t{value} kB\n")
    expect(parsed == value, f"VmHWM round-trip failed for {value}: {parsed}")


@SETTINGS
@given(noise=st.text(alphabet="abc \n", max_size=40))
def property_parse_vm_hwm_total(noise: str) -> None:
    """VmHWM status parsing is total and non-negative on arbitrary noise."""
    expect(run.parse_vm_hwm_kb(noise) >= 0, "VmHWM must be non-negative")


@SETTINGS
@given(
    commit=st.text(alphabet="0123456789abcdef", max_size=40),
    runner=st.text(alphabet="abc-_. 0123456789", max_size=40),
    table=st.text(alphabet="abc |0123456789\n", max_size=80),
    rss_mb=st.floats(min_value=0.0, max_value=100_000.0, allow_nan=False),
    elapsed_ms=st.floats(min_value=0.0, max_value=10_000_000.0, allow_nan=False),
)
def property_format_report(
    commit: str,
    runner: str,
    table: str,
    rss_mb: float,
    elapsed_ms: float,
) -> None:
    """Benchmark reports carry all metadata and their metric rows."""
    report = run.format_report(commit, runner, table, rss_mb, elapsed_ms)
    expect(report.endswith("\n"), "report must end with newline")
    expect(f"- commit: {commit}" in report, "report must contain commit")
    expect(f"- runner: {runner}" in report, "report must contain runner")
    expect("| Process peak RSS | - |" in report, "report must contain RSS row")
    expect(f"{rss_mb:.1f} MB" in report, "report must format RSS with one decimal")
    expect(f"{elapsed_ms:.0f} ms" in report, "report must format wall time")
    if table:
        expect(table in report, "non-empty table must be included")


@SETTINGS
@given(text=st.text(max_size=200), top=st.integers(min_value=-2, max_value=10))
def property_summarize_text_total(text: str, top: int) -> None:
    """Massif summary generation is total and bounded by top."""
    report = massif_summary.summarize_text(text, top)
    expect(report.startswith("Peak heap: "), "summary must start with peak heap")
    lines = report.splitlines()
    if "Top allocation chains at peak:" in lines:
        entries = lines[lines.index("Top allocation chains at peak:") + 1 :]
        expect(len(entries) <= max(0, top), "entry count must respect top")


@SETTINGS
@given(
    values=st.lists(st.integers(min_value=0, max_value=10_000_000), max_size=8),
    top=st.integers(min_value=0, max_value=8),
)
def property_parse_massif(values: list[int], top: int) -> None:
    """Synthetic massif snapshots parse peak and sorted entries exactly."""
    peak = max(values, default=0)
    lines = ["snapshot=1", f"mem_heap_B={peak}", "heap_tree=peak"]
    lines.extend(f"n{idx}: {value} p{idx}" for idx, value in enumerate(values))
    lines.extend(["snapshot=2", "mem_heap_B=0", "heap_tree=empty"])
    parsed_peak, tree = massif_summary.parse_massif("\n".join(lines) + "\n")
    expect(parsed_peak == peak, f"expected peak {peak}, got {parsed_peak}")
    expect(
        [size for size, _ in tree] == values,
        f"tree mismatch: {tree!r} vs {values!r}",
    )
    report = massif_summary.summarize_text("\n".join(lines) + "\n", top)
    if values:
        header = "Top allocation chains at peak:"
        entries = report.splitlines()[report.splitlines().index(header) + 1 :]
        expect(len(entries) == min(top, len(values)), "top entries count mismatch")
        sizes = [int(entry.split(" B ", 1)[0]) for entry in entries]
        expect(sizes == sorted(values, reverse=True)[:top], "top entries must be sorted")


PROPERTIES: Final = (
    property_parse_vm_hwm_roundtrip,
    property_parse_vm_hwm_total,
    property_format_report,
    property_summarize_text_total,
    property_parse_massif,
)


def main() -> int:
    """Run every property test."""
    for prop in PROPERTIES:
        prop()
    print(f"PROPERTY PASS: {len(PROPERTIES)} properties")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
