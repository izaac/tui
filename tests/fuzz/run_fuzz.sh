#!/bin/sh
# Build and run the tui AFL++ harnesses.
# Linux: coverage-guided AFL++ QEMU mode on the uninstrumented Ada binaries
# by default; --dumb selects AFL++ dumb mode (-n) without QEMU.
# macOS: AFL++ QEMU is Linux-only, so the seed smoke runs instead.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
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
nixpkgs#aflplusplus on PATH, for example:
  nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh --seconds 20
  nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh --dumb --seconds 20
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

plot_val() {
   # $1 plot_data file, $2 column name; reads the last data row.
   awk -F, -v k="$2" '
      NR == 1 {
         for (i = 1; i <= NF; i++) {
            name = $i
            gsub(/^#[[:space:]]*/, "", name)
            gsub(/^[[:space:]]+/, "", name)
            gsub(/[[:space:]]+$/, "", name)
            if (name == k) {
               col = i
            }
         }
         next
      }
      /^#/ { next }
      NF > 0 { last = $0 }
      END {
         if (col && last != "") {
            n = split(last, a, ",")
            if (col <= n) {
               v = a[col]
               gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
               print v
            }
         }
      }' "$1"
}

count_artifacts() {
   if [ -d "$1" ]; then
      find "$1" -type f ! -name README.txt | wc -l | tr -d ' '
   else
      echo 0
   fi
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
      set -- afl-fuzz -n -m none -V "$SECONDS_PER_HARNESS" \
         -i "$SEEDS" -o "$HOUT"
   else
      echo "== AFL++ QEMU $H (${SECONDS_PER_HARNESS}s) =="
      set -- afl-fuzz -Q -m none -V "$SECONDS_PER_HARNESS" \
         -i "$SEEDS" -o "$HOUT"
   fi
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
   ART_DIR="$HOUT/default"
   [ -d "$ART_DIR" ] || ART_DIR="$HOUT"
   STATS="$ART_DIR/fuzzer_stats"
   PLOT="$ART_DIR/plot_data"
   EDGES=""
   CVG=""
   CRASHES=""
   HANGS=""
   EXECS=""
   CORPUS=""
   if [ -f "$STATS" ]; then
      EDGES=$(stat_val "$STATS" edges_found || true)
      CVG=$(stat_val "$STATS" bitmap_cvg || true)
      CRASHES=$(stat_val "$STATS" saved_crashes || true)
      HANGS=$(stat_val "$STATS" saved_hangs || true)
      EXECS=$(stat_val "$STATS" execs_done || true)
      CORPUS=$(stat_val "$STATS" corpus_count || true)
   elif [ "$DUMB" = 1 ] && [ -f "$PLOT" ]; then
      #  AFL++ dumb mode writes plot_data but no fuzzer_stats.
      EDGES=$(plot_val "$PLOT" edges_found || true)
      CVG=$(plot_val "$PLOT" map_size || true)
      CRASHES=$(plot_val "$PLOT" saved_crashes || true)
      HANGS=$(plot_val "$PLOT" saved_hangs || true)
      EXECS=$(plot_val "$PLOT" total_execs || true)
      CORPUS=$(plot_val "$PLOT" corpus_count || true)
   else
      echo "AFL produced no fuzzer_stats for $H (log: $LOG)" >&2
      tail -40 "$LOG" >&2 || true
      return 1
   fi
   DIR_CRASHES=$(count_artifacts "$ART_DIR/crashes")
   DIR_HANGS=$(count_artifacts "$ART_DIR/hangs")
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
   [ -n "$EXECS" ] || EXECS=n/a
   [ -n "$CORPUS" ] || CORPUS=n/a
   echo "stats $H: edges_found=$EDGES bitmap_cvg=$CVG crashes=$CRASHES hangs=$HANGS corpus=$CORPUS execs=$EXECS"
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
   echo "  nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh ..." >&2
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
