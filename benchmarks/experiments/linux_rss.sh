#!/bin/sh
# Linux peak-RSS experiments for the tui_bench harness.
# Runs the baseline, glibc malloc tuning envs and a stripped copy, reporting
# binary size, peak RSS and wall time as a markdown table. Linux only: uses
# /proc/<pid>/status VmHWM sampling inside benchmarks/run.py.
# Usage: benchmarks/experiments/linux_rss.sh [--bin PATH] [--out FILE] [--massif]
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(CDPATH= cd -- "$HERE/../.." && pwd)
BIN="$REPO/benchmarks/bin/tui_bench"
OUT=""
MASSIF=0

while [ $# -gt 0 ]; do
   case "$1" in
      --bin) BIN=$2; shift 2 ;;
      --out) OUT=$2; shift 2 ;;
      --massif) MASSIF=1; shift ;;
      -h|--help)
         echo "usage: $0 [--bin PATH] [--out FILE] [--massif]"
         exit 0 ;;
      *) echo "unknown option: $1" >&2; exit 2 ;;
   esac
done

[ "$(uname -s)" = "Linux" ] || {
   echo "linux_rss.sh needs Linux (/proc VmHWM); run on a Linux host such as plex" >&2
   exit 2
}
[ -x "$BIN" ] || {
   echo "missing binary $BIN; build with: alr build && alr -n -C benchmarks build --release" >&2
   exit 1
}

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
REPORT="$WORK/report.md"
TMP_BIN="$WORK/tui_bench"

row() {
   # variant binary_bytes rss_mb wall_ms note
   printf '| %s | %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4" "$5" >> "$REPORT"
}

extract() {
   # extract Peak RSS / wall values from run.py output on stdin
   awk -F'|' '/Process peak RSS/ {gsub(/ /,"",$4); rss=$4}
                /Process wall time/ {gsub(/ /,"",$4); wall=$4}
                END {print rss, wall}'
}

run_variant() {
   # label binary env_note
   label=$1; binary=$2; note=$3
   res=$(python3 "$REPO/benchmarks/run.py" "$binary" | extract)
   rss=$(echo "$res" | awk '{print $1}')
   wall=$(echo "$res" | awk '{print $2}')
   size=$(wc -c < "$binary" | tr -d ' ')
   row "$label" "$size" "$rss" "$wall" "$note"
}

{
   echo "# Linux tui_bench RSS experiments"
   echo
   echo "- host: $(uname -srm)"
   echo "- binary: $BIN"
   echo
   echo "| Variant | Binary bytes | Peak RSS | Wall | Note |"
   echo "| --- | ---: | ---: | ---: | --- |"
} > "$REPORT"

run_variant "Baseline" "$BIN" "run.py samples child VmHWM"

MALLOC_MMAP_THRESHOLD_=131072 MALLOC_TRIM_THRESHOLD_=131072 \
   run_variant "malloc env" "$BIN" "MALLOC_MMAP/TRIM_THRESHOLD_=131072"

cp "$BIN" "$TMP_BIN"
if strip "$TMP_BIN" 2>/dev/null; then
   run_variant "stripped copy" "$TMP_BIN" "on-disk debug symbols removed"
   rm -f "$TMP_BIN"
else
   echo "| stripped copy | - | - | - | strip not available or failed |" >> "$REPORT"
fi

if [ "$MASSIF" -eq 1 ] && command -v valgrind >/dev/null 2>&1; then
   MASSIF_OUT="$WORK/massif.out"
   valgrind --tool=massif --time-unit=B --massif-out-file="$MASSIF_OUT" \
      "$BIN" >/dev/null 2>&1 || true
   echo >> "$REPORT"
   echo "## Massif heap summary" >> "$REPORT"
   echo '```text' >> "$REPORT"
   python3 "$HERE/massif_summary.py" "$MASSIF_OUT" >> "$REPORT"
   echo '```' >> "$REPORT"
fi

if [ -n "$OUT" ]; then
   cp "$REPORT" "$OUT"
   echo "wrote $OUT"
else
   cat "$REPORT"
fi
