#!/usr/bin/env python3
"""Run the tui_bench binary and append peak RSS and wall time rows."""

import argparse
import os
import platform
import resource
import subprocess
import sys
import tempfile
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


def read_vm_hwm_kb(pid):
    try:
        with open(f"/proc/{pid}/status", encoding="ascii") as status:
            for line in status:
                if line.startswith("VmHWM:"):
                    return int(line.split()[1])
    except (OSError, ValueError):
        return 0
    return 0


def run_child(binary):
    """Run the child and return (stdout, stderr, returncode, wall ms, rss MB).

    Linux ru_maxrss through RUSAGE_CHILDREN inherits the Python parent's
    RSS at fork time, which swamps the child's own footprint. On Linux we
    sample the child's monotonic VmHWM high-water mark from /proc instead.
    macOS posix_spawn does not have this problem, so ru_maxrss is used there.
    """
    start = time.perf_counter()
    with tempfile.TemporaryFile() as out_file, tempfile.TemporaryFile() as err_file:
        proc = subprocess.Popen(
            [str(binary)],
            stdout=out_file,
            stderr=err_file,
        )
        peak_kb = 0
        if sys.platform.startswith("linux"):
            while proc.poll() is None:
                peak_kb = max(peak_kb, read_vm_hwm_kb(proc.pid))
                time.sleep(0.002)
        returncode = proc.wait()
        elapsed_ms = (time.perf_counter() - start) * 1000.0
        out_file.seek(0)
        err_file.seek(0)
        stdout = out_file.read().decode("utf-8", errors="replace")
        stderr = err_file.read().decode("utf-8", errors="replace")

    if sys.platform == "darwin":
        rss_bytes = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    elif peak_kb > 0:
        rss_bytes = peak_kb * 1024
    else:
        # Fast child that exited before the first VmHWM sample.
        rss_bytes = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss * 1024
    rss_mb = rss_bytes / (1024 * 1024)
    return stdout, stderr, returncode, elapsed_ms, rss_mb


def main(argv=None):
    args = parse_args(argv)
    binary = Path(args.binary)
    if not binary.exists():
        print(f"benchmark binary not found: {binary}", file=sys.stderr)
        return 1

    try:
        stdout, stderr, returncode, elapsed_ms, rss_mb = run_child(binary)
    except OSError as exc:
        print(f"failed to run {binary}: {exc}", file=sys.stderr)
        return 1

    if stderr:
        sys.stderr.write(stderr)
    if returncode != 0:
        if stdout:
            sys.stderr.write(stdout)
        print(
            f"benchmark failed with exit code {returncode}",
            file=sys.stderr,
        )
        return returncode if returncode > 0 else 1

    commit = detect_commit()
    runner = detect_runner()
    table = stdout.rstrip("\n")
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
