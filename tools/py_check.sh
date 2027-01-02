#!/bin/sh
# Strict Python gate shared by tui, tui-ping, tui-du and tui-top.
# Tools are pinned via the nixos-config nixpkgs flake.lock revision:
# ruff 0.17.6, mypy 2.4.1, bandit 1.9.4, Hypothesis 6.168.1, Python 3.14.11.
# Usage: sh tools/py_check.sh check|fmt|test|lint
set -eu

NIXPKGS_REV=cdaea047fcab9e534ffff5011e32872ec500665d

mode=${1:-check}
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

if [ "${TUI_PY_TOOLS_READY:-0}" != "1" ]; then
  expr='let p = import (builtins.getFlake "github:NixOS/nixpkgs/'"$NIXPKGS_REV"'") { system = builtins.currentSystem; }; in p.symlinkJoin { name = "tui-py-tools"; paths = [ p.ruff (p.python3.withPackages (ps: with ps; [ ps.bandit ps.hypothesis ps.mypy ])) ]; }'
  exec nix shell --impure --expr "$expr" -c env \
    TUI_PY_TOOLS_READY=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    TUI_REPO_ROOT="$root" \
    sh "$root/tools/py_check.sh" "$mode"
fi

cd "$TUI_REPO_ROOT"
scan_paths="tools tests"
if [ -d benchmarks ]; then
  scan_paths="$scan_paths benchmarks"
fi

run_lint() {
  ruff check --no-cache .
  ruff format --check --no-cache .
  python3 -m mypy --no-incremental --cache-dir /dev/null --config-file pyproject.toml
  bandit -q -r $scan_paths -c pyproject.toml -f txt
}

run_file() {
  if [ -f "$1" ]; then
    echo "py-test: $1"
    python3 "$1"
  fi
}

run_tests() {
  run_file tools/test_ansi_screen.py
  run_file tools/test_fix_gnatdoc_links.py
  run_file tools/test_gnatdoc_theme.py
  run_file tools/test_tools_properties.py
  run_file tools/test_compare_dust_properties.py
  run_file benchmarks/experiments/test_massif_summary.py
  run_file benchmarks/test_bench_properties.py
  run_file benchmarks/test_run_timeout.py
  run_file tests/c/test_pty_bridge_properties.py
  run_file tests/interactive/test_pty_driver_properties.py
}

case "$mode" in
  check)
    run_lint
    run_tests
    ;;
  lint)
    run_lint
    ;;
  test)
    run_tests
    ;;
  fmt)
    ruff format --no-cache .
    ;;
  *)
    echo "usage: py_check.sh check|fmt|test|lint" >&2
    exit 2
    ;;
esac
