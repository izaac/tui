# Linux tui_bench peak-RSS investigation (plex)

Host kernel: `Linux-6.18.66-x86_64-with-glibc2.44`. Built with nixpkgs alire/gnat/gprbuild.

## Key finding

`run.py` used `resource.getrusage(RUSAGE_CHILDREN).ru_maxrss` on Linux. Linux `ru_maxrss` for a
child includes the parent Python interpreter's RSS at fork time, so the old 18.1 MB row was the
Python parent's footprint, not the benchmark's. Confirmed by allocating 40 MB in the parent before
spawning: `ru_maxrss` rose to ~53.9 MB while the child's own `/proc/<pid>/status` peak stayed
3.16-3.17 MB. `posix_spawn` had the same `ru_maxrss` pollution; sampling the child's monotonic
`VmHWM` from `/proc/<pid>/status` after Popen returns gives the true child peak independent of
parent RSS. macOS `posix_spawn` + `ru_maxrss` (bytes) does not have this pollution and was left
as-is.

## Experiment table (Linux)

| Variant                                                           | Binary bytes | Old run.py RSS MB (polluted) | True peak RSS MB (VmHWM) |   Wall ms | Notes                                                                                 |
| ----------------------------------------------------------------- | -----------: | ---------------------------: | -----------------------: | --------: | ------------------------------------------------------------------------------------- |
| Baseline as-is                                                    |    3,748,904 |                         18.1 |                3.16-3.18 | 2203-2222 | `size`: text 1,022,754, data 37,486, bss 50,088; old RSS = parent Python              |
| `MALLOC_MMAP_THRESHOLD_=131072` + `MALLOC_TRIM_THRESHOLD_=131072` |    3,748,904 |                    18.1-18.2 |                3.18-3.24 | 2773-2840 | No RSS win, ~25% slower; GLIBC_TUNABLES equivalent same (18.0-18.1 old, 2779-2803 ms) |
| Linker `-Wl,--gc-sections`                                        |    3,748,904 |                    18.0-18.1 |                      3.2 | 2206-2296 | Identical binary size and `size` text/data/bss; no effect, not wired                  |
| Strip (`strip` on baseline)                                       |    1,069,384 |                    18.0-18.2 |                      3.2 | 2198-2220 | On-disk debug info removed only; `size` identical; no RSS change, not wired           |
| Fixed `run.py` (Linux VmHWM sampling)                             |    3,748,904 |                            - |                      3.2 | 2203-2209 | Wired; independent of Python parent RSS                                               |
| Fixed `run.py` + malloc env                                       |    3,748,904 |                            - |                      3.2 | 2795-2810 | Rejected env tweak                                                                    |

macOS local baseline (new run.py): ~3.0-3.4 MB peak RSS, ~1.1-1.2 s wall time; binary 1,994,296
bytes (`size`: __TEXT 950,272, __DATA 65,536).

## Massif heap analysis

`valgrind --tool=massif --time-unit=B` on the full bench (14 s under valgrind):

- Peak heap: 625,784 B (~0.6 MiB), snapshot 1, from `__gnat_malloc`:
  - 66.28% (414,752 B) `tui.buffer.create` from `tui_bench.bench_diff`: two 80x24 buffers, 207,376 B
    each.
  - Remaining ~33% (207,376 B) is the other Diff buffer allocation path (same create/adjust).
- Steady heap during `Testing.Render`: 418,400 B (render buffer 207,376 B plus assignment copy
  207,376 B).
- `To_Text` and `To_SVG` do not raise the heap peak.
- RSS ~3.2 MB = ~1.0 MB `.text` (binary) + ~0.1 MB data/bss + shared libc/loader mappings (~2 MB) +
  ~0.6 MB heap. The bulk is code/shared pages, not heap growth.

## What was wired

- `benchmarks/run.py`: on Linux, spawn with Popen to temp files, sample child `VmHWM` from
  `/proc/<pid>/status` every 2 ms until exit, and report that peak (fallback to `ru_maxrss` only if
  the child exits before the first sample). macOS keeps `ru_maxrss` bytes. Report format unchanged;
  no env vars set or env row added.
- `benchmarks/tui_bench.gpr`: unchanged; `--gc-sections` showed no benefit and was not added.
- `benchmarks/README.md` and `docs/development.md`: documented Linux/macOS RSS measurement
  difference, expected numbers (~3.2 MB Linux, ~3 MB macOS), rejected tuning experiments, and Massif
  heap findings.

## Verification

- Linux: new `run.py` baseline full report shows `Process peak RSS | - | 3.2 MB | -`, wall ~2209 ms;
  repeated runs stable at 3.2 MB.
- Local macOS: `alr -n -C benchmarks build --release` +
  `python3 benchmarks/run.py benchmarks/bin/tui_bench` shows 3.0 MB RSS, ~1212 ms.
- `just validate`, `just build`, `just test`: pass.
- `just lint-md`: pass (prettier + rumdl clean).
