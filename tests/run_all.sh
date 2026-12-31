#!/bin/sh
# Root test action: pure AUnit suite, then build the hello example and drive
# it through a pty to prove the interactive path still works.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

# Compile the library with its validation profile so -gnata/-gnato/-gnatVa
# checks and contracts run in the library code exercised by these tests.
TUI_PROFILE=validation
export TUI_PROFILE

echo "== AUnit suite (tests) =="
alr -n -C "$ROOT/tests" run

echo "== Build subject (examples/hello) =="
alr -n -C "$ROOT/examples/hello" build

echo "== Build pty driver (tests/interactive) =="
alr -n -C "$ROOT/tests/interactive" build

echo "== Pty integration (hello) =="
"$ROOT/tests/interactive/bin/pty_driver" "$ROOT/examples/hello/bin/hello"
