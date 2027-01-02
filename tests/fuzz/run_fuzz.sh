#!/bin/sh
# Build and run the tui AFL++ harnesses.
# Linux: coverage-guided AFL++ QEMU mode on the uninstrumented Ada binaries
# by default; --dumb selects AFL++ dumb mode (-n) without QEMU.
# macOS: AFL++ QEMU is Linux-only, so the seed smoke runs instead.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
SUPPORT=${TUI_SUPPORT_DIR:-$ROOT/../tui-support}
[ -f "$SUPPORT/fuzz/fuzz_common.sh" ] || {
   echo "missing tui-support fuzz helpers under $SUPPORT" >&2
   exit 1
}
# shellcheck disable=SC1091
. "$SUPPORT/fuzz/fuzz_common.sh"
HARNESSES="input unicode wrap render buffer canvas ansi"
SECONDS_PER_HARNESS=30
OUT=/tmp/tui-fuzz-out
OUT_SET=0
SMOKE=0
DUMB=0
BUILD=1
SELECTED=""

usage() {
   cat <<'EOF'
Usage: tests/fuzz/run_fuzz.sh [options]

  --seconds N       AFL++ seconds per harness (default 30)
  --harness NAME    Run one harness: input, unicode, wrap, render, buffer,
                    canvas, ansi (accepts fuzz_input style too; repeatable;
                    default all)
  --afl-out DIR     AFL++ output root (default /tmp/tui-fuzz-out)
  --smoke           Run every seed through the harnesses, no AFL needed
  --dumb            Use AFL++ dumb mode (afl-fuzz -n, no QEMU or
                    afl-qemu-trace); default is QEMU mode (-Q) on Linux
  --build           Build library and harnesses (default)
  --no-build        Skip the build
  -h, --help        Show this help

On Linux, put afl-fuzz (and afl-qemu-trace for QEMU mode) from
the pinned nixpkgs revision on PATH (see tools/pins.sh), for example:
  nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus -c sh tests/fuzz/run_fuzz.sh --seconds 20
  nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus -c sh tests/fuzz/run_fuzz.sh --dumb --seconds 20
On macOS the seed smoke runs instead, with a note.
EOF
}

while [ $# -gt 0 ]; do
   case "$1" in
      --seconds)
         [ $# -ge 2 ] || { echo "--seconds needs a value" >&2; exit 2; }
         SECONDS_PER_HARNESS=$2
         shift 2
         ;;
      --harness)
         [ $# -ge 2 ] || { echo "--harness needs a name" >&2; exit 2; }
         HNAME=${2#fuzz_}
         SELECTED="$SELECTED $HNAME"
         shift 2
         ;;
      --afl-out)
         [ $# -ge 2 ] || { echo "--afl-out needs a directory" >&2; exit 2; }
         OUT=$2
         OUT_SET=1
         shift 2
         ;;
      --smoke)
         SMOKE=1
         shift
         ;;
      --dumb)
         DUMB=1
         shift
         ;;
      --build)
         BUILD=1
         shift
         ;;
      --no-build)
         BUILD=0
         shift
         ;;
      -h|--help)
         usage
         exit 0
         ;;
      *)
         echo "unknown option: $1" >&2
         usage >&2
         exit 2
         ;;
   esac
done

case "$SECONDS_PER_HARNESS" in
   ''|*[!0-9]*)
      echo "--seconds must be a non-negative integer" >&2
      exit 2
      ;;
esac

if [ -z "$SELECTED" ]; then
   SELECTED="$HARNESSES"
else
   for H in $SELECTED; do
      case " $HARNESSES " in
         *" $H "*) ;;
         *) echo "unknown harness: $H" >&2; exit 2 ;;
      esac
   done
fi

if [ "$BUILD" = 1 ]; then
   echo "== Build tui validation library =="
   (cd "$ROOT" && TUI_PROFILE=validation alr -n build)
   echo "== Build fuzz harnesses =="
   if command -v gprbuild >/dev/null 2>&1; then
      (cd "$ROOT" && TUI_PROFILE=validation \
         gprbuild -p -P tests/fuzz/tui_fuzz.gpr)
   else
      (cd "$ROOT" && TUI_PROFILE=validation \
         alr exec -- gprbuild -p -P tests/fuzz/tui_fuzz.gpr)
   fi
fi

for H in $SELECTED; do
   if [ ! -x "$ROOT/tests/fuzz/bin/fuzz_$H" ]; then
      echo "missing harness binary: tests/fuzz/bin/fuzz_$H (build first)" >&2
      exit 1
   fi
done

dict_for() {
   case "$1" in
      input|ansi) echo "$ROOT/tests/fuzz/dicts/input.dict" ;;
      *) echo "$ROOT/tests/fuzz/dicts/utf8.dict" ;;
   esac
}

run_smoke_one() {
   H=$1
   fuzz_smoke_one "$ROOT/tests/fuzz/bin/fuzz_$H" \
      "$ROOT/tests/fuzz/seeds/$H" "$H" tui
}

run_smoke() {
   STATUS=0
   for H in $SELECTED; do
      if ! run_smoke_one "$H"; then
         STATUS=1
      fi
   done
   if [ "$STATUS" != 0 ]; then
      echo "fuzz smoke: FAILED" >&2
   else
      echo "fuzz smoke: ok"
   fi
   return "$STATUS"
}

run_afl_one() {
   H=$1
   BIN="$ROOT/tests/fuzz/bin/fuzz_$H"
   SEEDS="$ROOT/tests/fuzz/seeds/$H"
   DICT=$(dict_for "$H")
   HOUT="$OUT/$H"
   LOG="$OUT/afl-$H.log"
   rm -rf "$HOUT"
   mkdir -p "$OUT"
   if [ "$DUMB" = 1 ]; then
      echo "== AFL++ dumb $H (${SECONDS_PER_HARNESS}s) =="
      MODE_FLAG=-n
   else
      echo "== AFL++ QEMU $H (${SECONDS_PER_HARNESS}s) =="
      MODE_FLAG=-Q
   fi
   if ! fuzz_afl_invoke "$BIN" "$SEEDS" "$DICT" "$HOUT" "$LOG" \
      "$SECONDS_PER_HARNESS" "$MODE_FLAG" "-m none" 1; then
      echo "AFL failed for $H (log: $LOG)" >&2
      tail -40 "$LOG" >&2 || true
      return 1
   fi
   ART_DIR="$HOUT/default"
   [ -d "$ART_DIR" ] || ART_DIR="$HOUT"
   if ! fuzz_collect_stats "$HOUT"; then
      echo "AFL produced no fuzzer_stats for $H (log: $LOG)" >&2
      tail -40 "$LOG" >&2 || true
      return 1
   fi
   EDGES=$FUZZ_EDGES
   CVG=$FUZZ_CVG
   CRASHES=$FUZZ_CRASHES
   HANGS=$FUZZ_HANGS
   DIR_CRASHES=$(fuzz_count_artifacts "$ART_DIR/crashes")
   DIR_HANGS=$(fuzz_count_artifacts "$ART_DIR/hangs")
   [ -n "$EDGES" ] || EDGES=n/a
   [ -n "$CVG" ] || CVG=n/a
   [ -n "$CRASHES" ] || CRASHES="$DIR_CRASHES"
   [ -n "$HANGS" ] || HANGS="$DIR_HANGS"
   if [ "$DIR_CRASHES" -gt "$CRASHES" ] 2>/dev/null; then
      CRASHES=$DIR_CRASHES
   fi
   if [ "$DIR_HANGS" -gt "$HANGS" ] 2>/dev/null; then
      HANGS=$DIR_HANGS
   fi
   echo "stats $H: edges_found=$EDGES bitmap_cvg=$CVG crashes=$CRASHES hangs=$HANGS"
   case "$CRASHES:$HANGS" in
      0:0) return 0 ;;
      *)
         echo "AFL found crashes/hangs for $H under $ART_DIR/" >&2
         return 3
         ;;
   esac
}

if [ "$SMOKE" = 1 ]; then
   run_smoke
   exit $?
fi

OS=$(uname -s)
if [ "$OS" != "Linux" ]; then
   cat >&2 <<EOF
NOTE: AFL++ QEMU mode is Linux-only (running on $OS).
NOTE: Running the seed smoke instead; use Linux or CI for AFL++ coverage.
EOF
   run_smoke
   exit $?
fi

if ! command -v afl-fuzz >/dev/null 2>&1; then
   echo "ERROR: afl-fuzz not found on PATH; run under" >&2
   echo "  nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus -c sh tests/fuzz/run_fuzz.sh ..." >&2
   exit 1
fi
if [ "$DUMB" = 0 ] \
   && ! command -v afl-qemu-trace >/dev/null 2>&1; then
   echo "ERROR: afl-qemu-trace not found; AFL++ QEMU mode unavailable" >&2
   echo "Hint: pass --dumb to use AFL++ dumb mode without QEMU" >&2
   exit 1
fi

if [ "$OUT_SET" = 0 ]; then
   rm -rf "$OUT"
fi
mkdir -p "$OUT"

STATUS=0
for H in $SELECTED; do
   if ! run_afl_one "$H"; then
      STATUS=1
   fi
done
exit "$STATUS"
