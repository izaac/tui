#!/usr/bin/env python3
"""Run the tui_bench binary and append peak RSS and wall time rows."""

from __future__ import annotations

import argparse
import contextlib
import os
import platform
import resource
import signal
import subprocess  # nosec B404
import sys
import tempfile
import time
from pathlib import Path
from typing import TYPE_CHECKING, Final

if TYPE_CHECKING:
    from collections.abc import Sequence

REPO_ROOT: Final = Path(__file__).resolve().parent.parent
DEFAULT_BINARY: Final = REPO_ROOT / "benchmarks" / "bin" / "tui_bench"
GIT_TIMEOUT_SECONDS: Final = 10.0
CHILD_TIMEOUT_SECONDS: Final = 300.0
POLL_SECONDS: Final = 0.002
TERMINATE_GRACE_SECONDS: Final = 2.0
KILL_WAIT_SECONDS: Final = 10.0
BYTES_PER_KIB: Final = 1024
BYTES_PER_MIB: Final = 1024 * 1024
MS_PER_SECOND: Final = 1000.0
UNKNOWN: Final = "unknown"
VM_HWM_FIELDS: Final = 2


class BenchmarkError(RuntimeError):
    """Raised when the benchmark child cannot be run or times out."""


def parse_vm_hwm_kb(text: str) -> int:
    """Parse a VmHWM value in KiB from /proc status text, or return zero."""
    for line in text.splitlines():
        if line.startswith("VmHWM:"):
            parts = line.split()
            if len(parts) >= VM_HWM_FIELDS:
                with contextlib.suppress(ValueError):
                    return max(0, int(parts[1]))
    return 0


def read_vm_hwm_kb(pid: int) -> int:
    """Read a child's Linux VmHWM peak in KiB, returning zero if absent."""
    try:
        text = Path(f"/proc/{pid}/status").read_text(encoding="ascii", errors="replace")
    except OSError:
        return 0
    return parse_vm_hwm_kb(text)


def detect_commit() -> str:
    """Return the benchmark commit from env or git, or unknown."""
    for key in ("GITHUB_SHA", "BENCH_COMMIT"):
        value = os.environ.get(key)
        if value:
            return value.strip()
    try:
        done = subprocess.run(  # nosec B603 B607
            ["git", "rev-parse", "HEAD"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            check=True,
            timeout=GIT_TIMEOUT_SECONDS,
        )
    except (OSError, subprocess.SubprocessError):
        return UNKNOWN
    return done.stdout.strip()


def detect_runner() -> str:
    """Return the benchmark runner label from env or platform."""
    value = os.environ.get("BENCH_RUNNER")
    if value:
        return value.strip()
    return platform.platform()


def parse_args(argv: Sequence[str] | None) -> argparse.Namespace:
    """Parse run.py command line arguments."""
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


def format_report(
    commit: str,
    runner: str,
    table: str,
    rss_mb: float,
    elapsed_ms: float,
) -> str:
    """Build the markdown benchmark report text."""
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
    return "\n".join(lines) + "\n"


def _terminate_process_group(proc: subprocess.Popen[bytes]) -> None:
    """Terminate then kill the child's process group and reap it."""
    if proc.poll() is not None:
        return
    with contextlib.suppress(OSError):
        os.killpg(proc.pid, signal.SIGTERM)
    try:
        proc.wait(timeout=TERMINATE_GRACE_SECONDS)
    except subprocess.TimeoutExpired:
        pass
    else:
        return
    with contextlib.suppress(OSError):
        os.killpg(proc.pid, signal.SIGKILL)
    with contextlib.suppress(OSError, subprocess.SubprocessError):
        proc.wait(timeout=KILL_WAIT_SECONDS)


def run_child(
    binary: Path,
    timeout_seconds: float = CHILD_TIMEOUT_SECONDS,
) -> tuple[str, str, int, float, float]:
    """Run the child and return (stdout, stderr, returncode, wall ms, rss MB).

    Linux ru_maxrss through RUSAGE_CHILDREN inherits the Python parent's
    RSS at fork time, which swamps the child's own footprint. On Linux we
    sample the child's monotonic VmHWM high-water mark from /proc instead.
    macOS posix_spawn does not have this problem, so ru_maxrss is used there.
    A monotonic deadline bounds both the Linux polling loop and the wait.
    """
    start = time.perf_counter()
    deadline = time.monotonic() + max(0.0, timeout_seconds)
    timeout_msg = f"benchmark timed out after {timeout_seconds:.0f}s"
    with tempfile.TemporaryFile() as out_file, tempfile.TemporaryFile() as err_file:
        proc = subprocess.Popen(  # nosec B603
            [str(binary)],
            stdout=out_file,
            stderr=err_file,
            start_new_session=True,
        )
        peak_kb = 0
        if sys.platform.startswith("linux"):
            while proc.poll() is None:
                if time.monotonic() >= deadline:
                    _terminate_process_group(proc)
                    raise BenchmarkError(timeout_msg)
                peak_kb = max(peak_kb, read_vm_hwm_kb(proc.pid))
                remaining = deadline - time.monotonic()
                time.sleep(min(POLL_SECONDS, max(0.0, remaining)))
        try:
            returncode = proc.wait(timeout=max(0.0, deadline - time.monotonic()))
        except subprocess.TimeoutExpired as error:
            _terminate_process_group(proc)
            raise BenchmarkError(timeout_msg) from error
        elapsed_ms = (time.perf_counter() - start) * MS_PER_SECOND
        out_file.seek(0)
        err_file.seek(0)
        stdout = out_file.read().decode("utf-8", errors="replace")
        stderr = err_file.read().decode("utf-8", errors="replace")

    if sys.platform == "darwin":
        rss_bytes = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    elif peak_kb > 0:
        rss_bytes = peak_kb * BYTES_PER_KIB
    else:
        # Fast child that exited before the first VmHWM sample.
        rss_bytes = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss * BYTES_PER_KIB
    rss_mb = rss_bytes / BYTES_PER_MIB
    return stdout, stderr, returncode, elapsed_ms, rss_mb


def main(argv: Sequence[str] | None = None) -> int:
    """Run the benchmark wrapper command line."""
    args = parse_args(argv)
    binary = Path(args.binary)
    if not binary.exists():
        print(f"benchmark binary not found: {binary}", file=sys.stderr)
        return 1

    try:
        stdout, stderr, returncode, elapsed_ms, rss_mb = run_child(binary)
    except (OSError, BenchmarkError) as exc:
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
    report = format_report(commit, runner, table, rss_mb, elapsed_ms)

    sys.stdout.write(report)
    if args.out:
        Path(args.out).write_text(report, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
