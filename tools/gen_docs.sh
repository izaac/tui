#!/bin/sh
# Generate the Tui API reference with GNATdoc into docs/api.
# Usage: tools/gen_docs.sh [--no-build]

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

BUILD=1
while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-build)
      BUILD=0
      ;;
    -h|--help)
      echo "usage: $0 [--no-build]"
      exit 0
      ;;
    *)
      echo "gen_docs: unknown option: $1" >&2
      echo "usage: $0 [--no-build]" >&2
      exit 2
      ;;
  esac
  shift
done

if ! command -v gnatdoc >/dev/null 2>&1; then
  echo "gen_docs: gnatdoc not found in PATH" >&2
  echo "install it with: alr -n install gnatdoc_bin" >&2
  echo "then add \$HOME/.alire/bin to PATH" >&2
  exit 1
fi

if [ "$BUILD" -eq 1 ]; then
  if ! command -v alr >/dev/null 2>&1; then
    echo "gen_docs: alr not found in PATH" >&2
    echo "install Alire or run with --no-build after a manual build" >&2
    exit 1
  fi
  alr -n build
fi

rm -rf docs/api
mkdir -p docs/api

gnatdoc -P tui.gpr -O docs/api --backend html --generate public \
  --style leading --warnings

if [ ! -f docs/api/index.html ]; then
  echo "gen_docs: docs/api/index.html was not generated" >&2
  exit 1
fi

files=$(find docs/api -type f | wc -l | tr -d ' ')
echo "gen_docs: generated $files files in docs/api"
echo "gen_docs: open docs/api/index.html"
