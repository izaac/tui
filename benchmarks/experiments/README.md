# Benchmark experiments and RSS tooling

Reusable tools for analyzing performance and memory of the tui library and of the benchmark harness
itself. Results from the 2026-12-31 Linux investigation on plex are recorded in
`RESULTS-linux-rss.md`.

## Scripts

- `linux_rss.sh`: runs the benchmark binary in Linux peak-RSS variants and prints a Markdown table
  (variant, binary bytes, peak RSS, wall ms, note): baseline, glibc
  `MALLOC_MMAP_THRESHOLD_`/`MALLOC_TRIM_THRESHOLD_` tuning, and a stripped copy. `--massif` also
  runs Valgrind Massif and appends the heap summary. Uses `benchmarks/run.py`, which on Linux
  samples the child `VmHWM` from `/proc/<pid>/status` (true child peak, independent of the Python
  parent).
- `massif_summary.py`: summarizes a raw `massif.out` (peak heap bytes/MiB and top allocation chains
  by bytes).
- `test_massif_summary.py`: deterministic parser check with a synthetic sample; run it in CI or
  locally.

## Running on Linux (plex or any x86_64 Linux with Nix)

From the repo root:

    alr build
    alr -n -C benchmarks build --release
    sh benchmarks/experiments/linux_rss.sh --massif

Without Nix, use your distro GNAT/gprbuild, or get the pinned toolchain with
`sh tools/nix_pinned.sh alire gnat gprbuild valgrind binutils -- sh`.

From a macOS workstation (plex is the tailnet hostname; use your tailnet name resolution for the
Linux host):

    rsync -a --exclude .git --exclude obj/ --exclude lib/ --exclude bin/ \
      --exclude alire/ --exclude config/ ./ plex:/tmp/tui-rss/
    ssh plex "cd /tmp/tui-rss && nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#alire \
      github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#gnat github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#gprbuild github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#valgrind github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#binutils -c sh -c \
      'alr -n build && alr -n -C benchmarks build --release && \
       sh benchmarks/experiments/linux_rss.sh --massif'"

## What we learned (summary)

- The old 15-18 MB Linux number was a measurement bug: Linux `getrusage(RUSAGE_CHILDREN).ru_maxrss`
  includes the parent Python RSS at fork time. Sampling the child `VmHWM` reports the real peak:
  about 3.2 MB on Linux, 3.0-3.7 MB on macOS.
- Peak heap under Massif is ~0.6 MiB, dominated by the two 80x24 buffers created in `Buffer.Diff`
  (about 207 KiB each); `To_Text`/`To_SVG` do not raise the peak. Most of the 3.2 MB is executable
  text (~1.0 MB) plus libc/loader pages.
- `MALLOC_MMAP_THRESHOLD_`/`MALLOC_TRIM_THRESHOLD_` gave no RSS win and ran ~25% slower;
  `-Wl,--gc-sections` changed nothing (sections were already collected); `strip` only removed
  on-disk debug info. None were wired.
- Keep Linux and macOS numbers separate: Linux uses `VmHWM`, macOS uses `ru_maxrss` bytes, and their
  accounting differs.

## Extending

Add new variants in `linux_rss.sh` with `run_variant LABEL BINARY NOTE`. For heap attribution use
`valgrind --tool=massif --time-unit=B --massif-out-file=out ./bin/tui_bench` then
`python3 benchmarks/experiments/massif_summary.py out`.
