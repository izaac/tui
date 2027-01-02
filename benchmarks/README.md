# Benchmarks

Performance and memory benchmarks for the tui library. `benchmarks/` is a nested Alire crate
(`tui_bench`) pinned to the root library with `../..`, so it may only be built after the root crate
has generated its config projects.

## Running locally

From the repository root, build the library once, build the benchmarks in release mode, and run the
report wrapper:

```text
alr -n build
alr -n -C benchmarks build --release
python3 benchmarks/run.py
```

`just bench` runs the same three steps. `run.py` takes an optional binary path (default
`benchmarks/bin/tui_bench`) and `--out FILE` to also write the report to a file. A shell redirect
works as well. `run.py` exits nonzero if the benchmark binary fails.

## What is measured

| Benchmark                            | Measures                                                     |
| ------------------------------------ | ------------------------------------------------------------ |
| `Buffer.Diff 80x24 (10 changed)`     | Cell-grid diff scanning a full screen with ten changed cells |
| `Buffer.Set_String row (78 cells)`   | ASCII row write through `Set_String`                         |
| `Buffer.Set_Span UTF-8 row`          | UTF-8 decoding and cell writes through `Set_Span`            |
| `Canvas.Draw_Line diagonal`          | Bresenham line raster across a 78x21 braille canvas          |
| `Canvas.To_Cell full grid`           | Braille glyph lookup for every cell of the canvas            |
| `ANSI.Style_To_SGR (fg/bg/mods)`     | SGR escape formatting with foreground, background, modifiers |
| `Wrap.Wrap_Line 200 chars width 20`  | Word wrapping a styled 200-char line at width 20             |
| `Terminal.Draw 80x24 frame (memory)` | Full frame fill, render, diff and buffer swap over memory    |
| `Paragraph wrapped render 60x8`      | Wrapped paragraph rendering through `Tui.Testing.Render`     |
| `Testing.Render 80x24 box+text`      | Headless render of a bordered box with a label               |
| `Testing.To_Text 80x24`              | Plain text snapshot generation                               |
| `Testing.To_SVG 80x24`               | SVG snapshot generation                                      |

The harness warms up each case, then takes the best of three timed runs with fixed iteration counts.
Warmup fills caches and pulls in code paths before timing; the best of three minimum discards
scheduler noise and allocation hiccups, which matters on shared CI runners. A global checksum sink
consumes the result of every case so an optimizing compiler cannot elide the work.

## Report rows

`run.py` appends two rows to the benchmark table:

- `Process peak RSS` is the child process peak resident set size, printed as MB (MiB, 1024 * 1024
  bytes). On macOS it comes from `resource.getrusage(RUSAGE_CHILDREN).ru_maxrss` (bytes). On Linux
  `ru_maxrss` through `RUSAGE_CHILDREN` inherits the Python parent's RSS at fork time and reports
  the interpreter, not the benchmark, so `run.py` samples the child's monotonic `VmHWM` high-water
  mark from `/proc/<pid>/status` instead.
- `Process wall time` is the elapsed wall time of the whole child process.

Expected numbers with the extended harness: local macOS arm64 reports about 4.9 MB peak RSS and
roughly 4.0 s wall time; the earlier rows alone were about 3.2 MB peak RSS and 2.2 s wall time on
Linux and about 3 MB and 1.1 s on macOS. The Linux RSS is almost entirely executable text pages
(about 1.0 MB of `.text`), shared libc mappings, and a small heap; it is not driven by allocation
churn.

### Linux memory tuning notes

These were tried and deliberately not wired into `run.py`:

- `MALLOC_MMAP_THRESHOLD_=131072` and `MALLOC_TRIM_THRESHOLD_=131072` (and the equivalent
  `GLIBC_TUNABLES=glibc.malloc.trim_threshold=131072:glibc.malloc.mmap_threshold=131072`) keep peak
  RSS at 3.2 MB and slow the run to about 2.8 s.
- `-Wl,--gc-sections` in `tui_bench.gpr` produces an identical binary size, `.text` size, and RSS on
  Linux, so it was not added.
- `strip` shrinks the binary on disk from about 3.7 MB to 1.1 MB by removing debug info, with no
  change in RSS, so stripping is not part of the bench build.

Massif on Linux (`valgrind --tool=massif --time-unit=B`) shows a peak heap of 625,784 bytes (about
0.6 MiB), dominated by two 80x24 `Tui.Buffer.Create` buffers in `Buffer.Diff` (414,752 bytes, 66%).
Steady heap during `Testing.Render` is 418,400 bytes (render buffer plus assignment copy); `To_Text`
and `To_SVG` do not raise the heap peak. That matches the small process RSS above: the RSS row is
dominated by code and library pages, not heap growth.

## Experiments

Reusable investigation tooling lives in `benchmarks/experiments/`: `linux_rss.sh` (baseline,
malloc-env, stripped-copy and optional Massif variants as a Markdown table), `massif_summary.py`
(peak heap and top allocation chains), `test_massif_summary.py`, and the recorded
`RESULTS-linux-rss.md`. See `benchmarks/experiments/README.md`.

## CI

The `Benchmarks` workflow runs on `v*` tags and `workflow_dispatch`. It writes the report to the job
summary, uploads it as the `bench-report` artifact, and attaches it to the matching GitHub release
for tags. Shared CI runners are noisy, so compare runs on the same runner and treat large relative
jumps as signals to investigate, not absolute guarantees.
