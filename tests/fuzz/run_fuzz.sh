#!/bin/sh
# Build and run the tui AFL++ harnesses.
# Linux: coverage-guided AFL++ QEMU mode on the uninstrumented Ada binaries.
# macOS: AFL++ QEMU is Linux-only, so the seed smoke runs instead.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
HARNESSES="input unicode wrap render buffer"
SECONDS_PER_HARNESS=30
OUT=/tmp/tui-fuzz-out
OUT_SET=0
SMOKE=0
BUILD=1
SELECTED=""

usage() {
   cat <<'EOF'
Usage: tests/fuzz/run_fuzz.sh [options]

  --seconds N       AFL++ seconds per harness (default 30)
  --harness NAME    Run one harness: input, unicode, wrap, render, buffer
                    (repeatable; default all)
  --afl-out DIR     AFL++ output root (default /tmp/tui-fuzz-out)
  --smoke           Run every seed through the harnesses, no AFL needed
  --build           Build library and harnesses (default)
  --no-build        Skip the build
  -h, --help        Show this help

On Linux, put afl-fuzz and afl-qemu-trace from nixpkgs#aflplusplus on
PATH, for example:
  nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh --seconds 20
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
         SELECTED="$SELECTED $2"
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
      input) echo "$ROOT/tests/fuzz/dicts/input.dict" ;;
      *) echo "$ROOT/tests/fuzz/dicts/utf8.dict" ;;
   esac
}

run_smoke_one() {
   H=$1
   BIN="$ROOT/tests/fuzz/bin/fuzz_$H"
   TOTAL=0
   FAIL=0
   for SEED in "$ROOT/tests/fuzz/seeds/$H"/*; do
      TOTAL=$((TOTAL + 1))
      if ! ERR=$("$BIN" < "$SEED" 2>&1 >/dev/null); then
         echo "FAIL smoke $H $(basename "$SEED"): $ERR" >&2
         FAIL=1
      fi
   done
   if ! ERR=$("$BIN" </dev/null 2>&1 >/dev/null); then
      echo "FAIL smoke $H empty stdin: $ERR" >&2
      FAIL=1
   fi
   echo "smoke $H: $TOTAL seeds + empty stdin $(if [ "$FAIL" = 0 ]; then echo ok; else echo FAILED; fi)"
   return "$FAIL"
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

stat_val() {
   # $1 file, $2 key
   awk -F: -v k="$2" '
      $1 ~ "^[[:space:]]*" k "[[:space:]]*$" {
         v = $2
         gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
         gsub(/\r/, "", v)
         print v
         exit
      }' "$1"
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
   echo "== AFL++ QEMU $H (${SECONDS_PER_HARNESS}s) =="
   set -- afl-fuzz -Q -m none -V "$SECONDS_PER_HARNESS" \
      -i "$SEEDS" -o "$HOUT"
   if [ -f "$DICT" ]; then
      set -- "$@" -x "$DICT"
   fi
   set -- "$@" -- "$BIN"
   if ! AFL_SKIP_CPUFREQ=1 \
        AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1 \
        AFL_NO_UI=1 AFL_QUIET=1 "$@" >"$LOG" 2>&1; then
      echo "AFL failed for $H (log: $LOG)" >&2
      tail -40 "$LOG" >&2 || true
      return 1
   fi
   STATS="$HOUT/default/fuzzer_stats"
   if [ ! -f "$STATS" ]; then
      echo "AFL produced no fuzzer_stats for $H (log: $LOG)" >&2
      tail -40 "$LOG" >&2 || true
      return 1
   fi
   EDGES=$(stat_val "$STATS" edges_found || true)
   [ -n "$EDGES" ] || EDGES=n/a
   CVG=$(stat_val "$STATS" bitmap_cvg || true)
   CRASHES=$(stat_val "$STATS" saved_crashes || true)
   HANGS=$(stat_val "$STATS" saved_hangs || true)
   EXECS=$(stat_val "$STATS" execs_done || true)
   CORPUS=$(stat_val "$STATS" corpus_count || true)
   [ -n "$CVG" ] || CVG=n/a
   [ -n "$CRASHES" ] || CRASHES=0
   [ -n "$HANGS" ] || HANGS=0
   [ -n "$EXECS" ] || EXECS=n/a
   [ -n "$CORPUS" ] || CORPUS=n/a
   echo "stats $H: edges_found=$EDGES bitmap_cvg=$CVG crashes=$CRASHES hangs=$HANGS corpus=$CORPUS execs=$EXECS"
   case "$CRASHES:$HANGS" in
      0:0) return 0 ;;
      *)
         echo "AFL found crashes/hangs for $H under $HOUT/default/" >&2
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
   echo "  nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh ..." >&2
   exit 1
fi
if ! command -v afl-qemu-trace >/dev/null 2>&1; then
   echo "ERROR: afl-qemu-trace not found; AFL++ QEMU mode unavailable" >&2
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
