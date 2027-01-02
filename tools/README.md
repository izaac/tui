# TUI capture and screen comparison tools

Dependency-free Python tools shared by the `tui` apps (`tui-ping`, `tui-du`, `tui-top`) to capture
and inspect terminal UIs. All scripts are stdlib-only and checked by the strict Python gate
(`just py-check`, see `docs/development.md` "Python security audit").

- `pty_capture.py`: runs a command on a fresh pty with a fixed window size and records the raw ANSI
  stream. Interactive commands are stopped after `--seconds` with `q` (or `--quit-key`) and Ctrl-C.
  One-shot commands exit on their own, the capture drains buffered output and finishes immediately
  without sending exit keys.
- `ansi_screen.py`: replays a raw capture (CUP/CHA/VPA, relative moves, ED/EL, ICH/DCH, save/restore
  cursor, SGR ignored) into the final text grid. Glyphs are single cells; colors are not shown.
- `test_ansi_screen.py`: deterministic parser checks (`python3 tools/test_ansi_screen.py`).
- `test_tools_properties.py`: Hypothesis property tests for the shared tool helpers.
- `py_check.sh`: shared strict Python gate (`ruff`, `mypy`, `bandit`, unit and property tests) using
  tools pinned by nixpkgs revision.
- `c_audit.sh`: C shim security audit gate.

## Usage

Interactive capture (send the quit key after the window):

```text
python3 tools/pty_capture.py --cols 80 --rows 24 --seconds 2 --stats \
  --out /tmp/cap.raw -- bin/tui_ping 127.0.0.1
```

One-shot capture (the command exits by itself; the window is an upper bound):

```text
python3 tools/pty_capture.py --cols 80 --rows 24 --seconds 2 --stats \
  --out /tmp/cap.raw -- bin/tui_du -c -s -w 80 tests/fixtures/tree
```

Use `--out -` (the default) to write raw bytes to stdout. Replay a capture with:

```text
python3 tools/ansi_screen.py --cols 80 --rows 24 /tmp/cap.raw
```

## Stats

With `--stats`, `pty_capture.py` prints to stderr:

- `capture_bytes`: raw bytes captured.
- `elapsed_ms`: wall time of the capture.
- `maxrss_bytes`: child peak RSS. On Linux this is sampled from the child's `/proc/<pid>/status`
  `VmHWM` field because `ru_maxrss` through `RUSAGE_CHILDREN` includes the parent Python RSS at fork
  time; on macOS it is `ru_maxrss` in bytes.
- `exit_status`: the child process exit status (`0` for success).

## Tests

From the repository root:

```text
python3 tools/test_ansi_screen.py
```

The script prints one `PASS`/`FAIL` line per check and ends with `RESULT: PASS` or `RESULT: FAIL`.

## Shared copies in app repositories

This directory is canonical. The `tui-ping`, `tui-du` and `tui-top` repositories keep
`ansi_screen.py`, `pty_capture.py`, `test_ansi_screen.py` and `py_check.sh` as relative symlinks
into `../../tui/tools/`. Running those tools from an app repository therefore requires the sibling
`tui` checkout at `../tui`, which all three apps already use for their Alire path pin and flake
input.

## Python checks

From the repository root:

```text
just py-check
just py-fmt
just py-test
```

`py-check` runs ruff check, ruff format --check, mypy strict, bandit and all unit and Hypothesis
property tests using pinned tools (Python 3.14.11, ruff 0.17.6, mypy 2.4.1, bandit 1.9.4, Hypothesis
6.168.1). Tests set `sys.dont_write_bytecode`; `__pycache__/` and `*.pyc` are ignored.
