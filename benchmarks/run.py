#!/usr/bin/env python3
"""Run the tui_bench binary and append peak RSS and wall time rows."""

import argparse
import os
import platform
import resource
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_BINARY = REPO_ROOT / "benchmarks" / "bin" / "tui_bench"


def detect_commit():
    for key in ("GITHUB_SHA", "BENCH_COMMIT"):
        value = os.environ.get(key)
        if value:
            return value.strip()
    try:
        done = subprocess.run(
            ["git", "rev-parse", "HEAD"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            check=True,
        )
        return done.stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def detect_runner():
    value = os.environ.get("BENCH_RUNNER")
    if value:
        return value.strip()
    return platform.platform()


def parse_args(argv):
    parser = argparse.ArgumentParser(
        description="Run tui_bench and emit a markdown report.",
    )
    parser.add_argument(
        "binary",
        nargs="?",
        default=str(DEFAULT_BINARY),
        help="path to the tui_bench binary",
    )
    parser.add_argument(
        "--out",
        metavar="FILE",
        help="also write the report to FILE",
    )
    return parser.parse_args(argv)


def main(argv=None):
    args = parse_args(argv)
    binary = Path(args.binary)
    if not binary.exists():
        print(f"benchmark binary not found: {binary}", file=sys.stderr)
        return 1

    start = time.perf_counter()
    try:
        proc = subprocess.run(
            [str(binary)],
            capture_output=True,
            text=True,
        )
    except OSError as exc:
        print(f"failed to run {binary}: {exc}", file=sys.stderr)
        return 1
    elapsed_ms = (time.perf_counter() - start) * 1000.0
    usage = resource.getrusage(resource.RUSAGE_CHILDREN)
    raw_rss = usage.ru_maxrss

    if proc.stderr:
        sys.stderr.write(proc.stderr)
    if proc.returncode != 0:
        if proc.stdout:
            sys.stderr.write(proc.stdout)
        print(
            f"benchmark failed with exit code {proc.returncode}",
            file=sys.stderr,
        )
        return proc.returncode if proc.returncode > 0 else 1

    # macOS reports ru_maxrss in bytes; Linux reports KiB.
    if sys.platform == "darwin":
        rss_bytes = raw_rss
    else:
        rss_bytes = raw_rss * 1024
    rss_mb = rss_bytes / (1024 * 1024)

    commit = detect_commit()
    runner = detect_runner()
    table = proc.stdout.rstrip("\n")
    lines = [
        "# tui benchmarks",
        "",
        f"- commit: {commit}",
        f"- runner: {runner}",
        "",
    ]
    if table:
        lines.append(table)
    lines.append(f"| Process peak RSS | - | {rss_mb:.1f} MB | - |")
    lines.append(f"| Process wall time | - | {elapsed_ms:.0f} ms | - |")
    report = "\n".join(lines) + "\n"

    sys.stdout.write(report)
    if args.out:
        Path(args.out).write_text(report, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
