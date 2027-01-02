#!/usr/bin/env python3
"""Capture a TUI program running under a pseudo-terminal.

Spawns COMMAND on a fresh pty with a fixed window size and records raw ANSI
output for up to --seconds. One-shot commands exit on their own and the
capture finishes immediately; interactive commands get the quit key (q by
default) and Ctrl-C after the window. Output goes to --out (or stdout), and
--stats reports exit_status. Use ansi_screen.py to turn the capture into a
readable screen grid.
"""

from __future__ import annotations

import argparse
import contextlib
import fcntl
import os
import pty
import resource
import select
import struct
import subprocess  # nosec B404
import sys
import termios
import time
from pathlib import Path
from typing import TYPE_CHECKING, Final

if TYPE_CHECKING:
    from collections.abc import Sequence

DEFAULT_COLS: Final = 80
DEFAULT_ROWS: Final = 24
DEFAULT_SECONDS: Final = 10.0
READ_SIZE: Final = 65536
POLL_SECONDS: Final = 0.05
QUIT_WAIT: Final = 0.4
DRAIN_POLL: Final = 0.1
KILL_WAIT: Final = 2.0
WINSIZE_FORMAT: Final = "HHHH"
CTRL_C: Final = b"\x03"
MIN_WINSIZE: Final = 1
VM_HWM_FIELDS: Final = 2


def _require_positive(name: str, value: object) -> int:
    """Validate a positive integer pty dimension."""
    if isinstance(value, bool) or not isinstance(value, int):
        msg = f"{name} must be an integer"
        raise TypeError(msg)
    if value < MIN_WINSIZE:
        msg = f"{name} must be >= {MIN_WINSIZE}, got {value}"
        raise ValueError(msg)
    return value


def winsize_bytes(cols: int, rows: int) -> bytes:
    """Encode validated pty dimensions as a TIOCSWINSZ struct."""
    safe_cols = _require_positive("cols", cols)
    safe_rows = _require_positive("rows", rows)
    return struct.pack(WINSIZE_FORMAT, safe_rows, safe_cols, 0, 0)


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
    """Read the child's Linux VmHWM peak in KiB, returning zero if absent."""
    try:
        text = Path(f"/proc/{pid}/status").read_text(encoding="ascii", errors="replace")
    except OSError:
        return 0
    return parse_vm_hwm_kb(text)


def _read_chunk(master: int) -> bytes:
    """Read one available chunk from the pty master, or empty on EOF/error."""
    try:
        return os.read(master, READ_SIZE)
    except OSError:
        return b""


def _drain_master(master: int, out: bytearray) -> None:
    """Drain all currently buffered pty output into out."""
    while True:
        ready, _, _ = select.select([master], [], [], 0.0)
        if not ready:
            break
        chunk = _read_chunk(master)
        if not chunk:
            break
        out += chunk


def _nudge_exit(
    proc: subprocess.Popen[bytes],
    master: int,
    out: bytearray,
    quit_key: bytes,
    peak_kb: int,
) -> int:
    """Send quit keys to an interactive child and return the updated peak."""
    for key in (quit_key, CTRL_C):
        try:
            os.write(master, key)
        except OSError:
            break
        time.sleep(QUIT_WAIT)
        peak_kb = max(peak_kb, read_vm_hwm_kb(proc.pid))
        ready, _, _ = select.select([master], [], [], DRAIN_POLL)
        if not ready:
            continue
        chunk = _read_chunk(master)
        if not chunk:
            break
        out += chunk
    return peak_kb


def _finish_child(proc: subprocess.Popen[bytes]) -> int | None:
    """Kill a surviving child and return its wait status."""
    with contextlib.suppress(OSError):
        if proc.poll() is None:
            proc.kill()
    try:
        return proc.wait(timeout=KILL_WAIT)
    except subprocess.TimeoutExpired:
        return proc.poll()


def capture(
    command: list[str],
    cols: int,
    rows: int,
    seconds: float,
    quit_key: bytes = b"q",
) -> tuple[bytes, int, int | None]:
    """Run command on a fresh pty and return (output, peak_kb, exit_code)."""
    winsize = winsize_bytes(cols, rows)
    master, slave = pty.openpty()
    proc: subprocess.Popen[bytes] | None = None
    try:
        fcntl.ioctl(slave, termios.TIOCSWINSZ, winsize)
        fcntl.ioctl(master, termios.TIOCSWINSZ, winsize)
        env = os.environ.copy()
        env.setdefault("TERM", "xterm-256color")
        proc = subprocess.Popen(  # nosec B603
            command,
            stdin=slave,
            stdout=slave,
            stderr=slave,
            env=env,
            start_new_session=True,
            close_fds=True,
        )
        os.close(slave)
        slave = -1
        out = bytearray()
        peak_kb = 0
        deadline = time.monotonic() + max(0.0, seconds)
        while time.monotonic() < deadline:
            peak_kb = max(peak_kb, read_vm_hwm_kb(proc.pid))
            ready, _, _ = select.select([master], [], [], POLL_SECONDS)
            if ready:
                chunk = _read_chunk(master)
                if not chunk:
                    break
                out += chunk
            if proc.poll() is not None:
                # One-shot commands may exit while output is still buffered.
                _drain_master(master, out)
                break
        peak_kb = max(peak_kb, read_vm_hwm_kb(proc.pid))
        if proc.poll() is None:
            peak_kb = _nudge_exit(proc, master, out, quit_key, peak_kb)
        exit_code = _finish_child(proc)
        return bytes(out), peak_kb, exit_code
    finally:
        if slave >= 0:
            with contextlib.suppress(OSError):
                os.close(slave)
        if proc is not None and proc.poll() is None:
            _finish_child(proc)
        with contextlib.suppress(OSError):
            os.close(master)


def main(argv: Sequence[str] | None = None) -> int:
    """Run the pty_capture command line."""
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--cols", type=int, default=DEFAULT_COLS)
    parser.add_argument("--rows", type=int, default=DEFAULT_ROWS)
    parser.add_argument("--seconds", type=float, default=DEFAULT_SECONDS)
    parser.add_argument("--out", default="-", help="raw output file, - for stdout")
    parser.add_argument("--quit-key", default="q")
    parser.add_argument(
        "--stats",
        action="store_true",
        help="print elapsed_ms, child peak RSS (maxrss_bytes) and exit_status to stderr",
    )
    parser.add_argument(
        "command",
        nargs=argparse.REMAINDER,
        help="command to run (prefix with --)",
    )
    args = parser.parse_args(argv)
    command: list[str] = args.command
    if command and command[0] == "--":
        command = command[1:]
    if not command:
        parser.error("command required, e.g. -- bin/tui_du .")
    started = time.monotonic()
    raw, peak_kb, exit_code = capture(
        command, args.cols, args.rows, args.seconds, args.quit_key.encode()
    )
    elapsed_ms = int((time.monotonic() - started) * 1000)
    if args.out == "-":
        sys.stdout.buffer.write(raw)
    else:
        Path(args.out).write_bytes(raw)
    if args.stats:
        # Linux ru_maxrss through RUSAGE_CHILDREN includes the parent Python
        # RSS at fork time, so use the child's /proc VmHWM peak instead.
        # macOS ru_maxrss is bytes and is not polluted.
        if sys.platform == "darwin":
            maxrss = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
        else:
            maxrss = peak_kb * 1024
        print(
            f"capture_bytes={len(raw)} elapsed_ms={elapsed_ms} "
            f"maxrss_bytes={maxrss} exit_status={exit_code}",
            file=sys.stderr,
        )
    else:
        print(
            f"captured {len(raw)} bytes at {args.cols}x{args.rows} (exit {exit_code})",
            file=sys.stderr,
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
