#!/usr/bin/env python3
"""Deterministic timeout regression test for benchmarks/run.py."""

from __future__ import annotations

import contextlib
import os
import shlex
import signal
import subprocess  # nosec B404
import sys
import tempfile
from pathlib import Path
from typing import Final

sys.dont_write_bytecode = True
BENCH_DIR: Final = Path(__file__).resolve().parent
TEST_TIMEOUT_SECONDS: Final = 0.5
OUTER_TIMEOUT_SECONDS: Final = 5.0
MAX_ELAPSED_SECONDS: Final = 3.0
KILL_WAIT_SECONDS: Final = 2.0
SNIPPET: Final = """\
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[3])
import run  # noqa: E402

# Force the Linux polling branch on every host so the regression is portable.
run.sys.platform = "linux"
start = time.monotonic()
try:
    run.run_child(Path(sys.argv[1]), timeout_seconds=float(sys.argv[2]))
except run.BenchmarkError:
    print(f"{time.monotonic() - start:.3f}")
else:
    raise SystemExit("expected BenchmarkError")
"""


class TimeoutRegressionError(RuntimeError):
    """Raised when the benchmark timeout regression check fails."""


def expect(condition: bool, message: str) -> None:
    """Raise TimeoutRegressionError when a check fails."""
    if not condition:
        raise TimeoutRegressionError(message)


def process_alive(pid: int) -> bool:
    """Return True when a process with pid still exists."""
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    return True


def kill_process_group(proc: subprocess.Popen[str]) -> None:
    """Kill an outer test helper process group and reap it."""
    with contextlib.suppress(OSError, subprocess.SubprocessError):
        if proc.poll() is None:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait(timeout=KILL_WAIT_SECONDS)


def run_hanging_child_check() -> None:
    """Assert run_child enforces its timeout and kills the hanging child."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        script = root / "hang.sh"
        pid_file = root / "child.pid"
        script.write_text(
            f"#!/bin/sh\necho $$ > {shlex.quote(str(pid_file))}\nexec sleep 30\n",
            encoding="utf-8",
        )
        script.chmod(0o700)
        command = [
            sys.executable,
            "-c",
            SNIPPET,
            str(script),
            str(TEST_TIMEOUT_SECONDS),
            str(BENCH_DIR),
        ]
        proc = subprocess.Popen(  # nosec B603
            command,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            start_new_session=True,
        )
        child_pid: int | None = None
        try:
            try:
                stdout, stderr = proc.communicate(timeout=OUTER_TIMEOUT_SECONDS)
            except subprocess.TimeoutExpired as error:
                kill_process_group(proc)
                msg = "run_child exceeded the outer regression deadline"
                raise TimeoutRegressionError(msg) from error
            expect(
                proc.returncode == 0,
                f"timeout helper failed: rc={proc.returncode} stderr={stderr!r}",
            )
            elapsed = float(stdout.strip())
            expect(
                elapsed <= MAX_ELAPSED_SECONDS,
                f"run_child took {elapsed:.3f}s to enforce timeout",
            )
            expect(pid_file.is_file(), "hanging child did not record its pid")
            child_pid = int(pid_file.read_text(encoding="utf-8").strip())
            expect(
                not process_alive(child_pid),
                f"hanging child {child_pid} survived the timeout",
            )
        finally:
            kill_process_group(proc)
            if child_pid is not None and process_alive(child_pid):
                with contextlib.suppress(OSError):
                    os.kill(child_pid, signal.SIGKILL)


def main() -> int:
    """Run the benchmark timeout regression test."""
    try:
        run_hanging_child_check()
    except TimeoutRegressionError as error:
        print(f"FAIL: {error}")
        return 1
    print("PASS: benchmark timeout enforces monotonic deadline and kills child")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
