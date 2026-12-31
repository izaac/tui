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

| Benchmark                          | Measures                                                     |
| ---------------------------------- | ------------------------------------------------------------ |
| `Buffer.Diff 80x24 (10 changed)`   | Cell-grid diff scanning a full screen with ten changed cells |
| `Buffer.Set_String row (78 cells)` | ASCII row write through `Set_String`                         |
| `Buffer.Set_Span UTF-8 row`        | UTF-8 decoding and cell writes through `Set_Span`            |
| `Canvas.Draw_Line diagonal`        | Bresenham line raster across a 78x21 braille canvas          |
| `Canvas.To_Cell full grid`         | Braille glyph lookup for every cell of the canvas            |
| `ANSI.Style_To_SGR (fg/bg/mods)`   | SGR escape formatting with foreground, background, modifiers |
| `Testing.Render 80x24 box+text`    | Headless render of a bordered box with a label               |
| `Testing.To_Text 80x24`            | Plain text snapshot generation                               |
| `Testing.To_SVG 80x24`             | SVG snapshot generation                                      |

The harness warms up each case, then takes the best of three timed runs with fixed iteration counts.
Warmup fills caches and pulls in code paths before timing; the best of three minimum discards
scheduler noise and allocation hiccups, which matters on shared CI runners. A global checksum sink
consumes the result of every case so an optimizing compiler cannot elide the work.

## Report rows

`run.py` appends two rows to the benchmark table:

- `Process peak RSS` is the child process peak resident set size from
  `resource.getrusage(RUSAGE_CHILDREN).ru_maxrss`, normalized to bytes (macOS reports bytes, Linux
  reports KiB) and printed as MB (MiB, 1024 * 1024 bytes).
- `Process wall time` is the elapsed wall time of the whole child process.

## CI

The `Benchmarks` workflow runs on `v*` tags and `workflow_dispatch`. It writes the report to the job
summary, uploads it as the `bench-report` artifact, and attaches it to the matching GitHub release
for tags. Shared CI runners are noisy, so compare runs on the same runner and treat large relative
jumps as signals to investigate, not absolute guarantees.
