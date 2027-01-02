# Fuzzing

AFL++ harnesses for the untrusted input paths. Each harness is a small Ada executable that reads at
most 64 KiB of raw bytes from stdin, ignores EOF and exercises library code compiled with the
validation profile (`-gnata`, `-gnato`, `-gnatVa`, style checks), so contracts, assertions and
bounds checks run on every fuzz input.

## Harnesses

| Harness        | Target                                                                                                                                                             |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `fuzz_input`   | `Tui.Input.Decoder` `Feed`/`Flush`/`Reset`, 1/3/7-byte flush cadences, presses only, idle after reset                                                              |
| `fuzz_unicode` | `Tui.Unicode.UTF8_Length`/`Decode_At`/`Display_Width`/`Glyph_Width`, `Tui.Text` widths and style patch                                                             |
| `fuzz_wrap`    | `Tui.Wrap.Wrap_Line`/`Wrap_Text` with styled spans, all modes, width sweep 1..20, line width bounds                                                                |
| `fuzz_render`  | `Paragraph`, `Tabs`, `Gauge`, `LineGauge`, `Sparkline`, `Block` (all border kinds and custom sets), `List`, `Table`, `Scrollbar`, `Chart` and `Buffer.Diff` bounds |
| `fuzz_buffer`  | `Buffer` set/span/line/clip/style/clear/fill/resize/swap/get and `Diff` coordinates, including diff after `Clear_Area`                                             |
| `fuzz_canvas`  | `Tui.Canvas` all markers, point/line/rectangle/circle shapes, clear, marker switch and cell glyph bounds                                                           |
| `fuzz_ansi`    | Pure `Style_To_SGR` (all modifier bit patterns plus named/indexed/RGB colors), `CUP`, `Move_To` and `Clear_Region_Sequence` framing and bounds                     |

Sources live in `src/`, the GPR is `tui_fuzz.gpr`; there are seven harnesses. Seeds live in
`seeds/<harness>/` and AFL dictionaries in `dicts/input.dict` and `dicts/utf8.dict` (ESC sequences,
UTF-8 wide/combining/emoji/malformed bytes); the `ansi` harness uses `input.dict`.

Assertions are invariants that cannot false-positive on valid behavior: decoder emits `Press` only,
wrap lines stay within `Max_Width` except a single wide glyph at width 1 (and `Wrap_Mode.None` is
unchanged), line style/alignment are preserved, `Diff` coordinates stay inside the buffer area,
canvas glyphs stay within four bytes and out-of-grid probes stay empty, and encoded ANSI sequences
keep ESC framing, `m`/`H`/`J`/`K` terminators and stay within the fixed serialization buffer.
Harness coordinates are guarded with `Contains` before calling operations with `Pre` contracts.

## Running

```sh
# Deterministic seed smoke, no AFL needed (works on macOS and Linux).
sh tests/fuzz/run_fuzz.sh --smoke

# Coverage-guided AFL++ QEMU mode on Linux (AFL++ from pinned nixpkgs).
nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus -c sh tests/fuzz/run_fuzz.sh --seconds 30

# AFL++ dumb mode (-n, no QEMU) where QEMU mode is unavailable.
nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus -c sh tests/fuzz/run_fuzz.sh --dumb --seconds 20
```

Options: `--seconds N` (default 30 per harness), `--harness NAME` (repeatable; one of `input`,
`unicode`, `wrap`, `render`, `buffer`, `canvas`, `ansi`; also accepts `fuzz_input` style; default
all), `--afl-out DIR` (default `/tmp/tui-fuzz-out`, per-harness output is cleaned before each run),
`--smoke`, `--dumb` (AFL++ dumb mode `-n`, needs only `afl-fuzz`), `--build` (default),
`--no-build`. The script builds the library with `TUI_PROFILE=validation alr -n build` and
`TUI_PROFILE=validation gprbuild -p -P tests/fuzz/tui_fuzz.gpr`. The harness list, library-specific
`src/fuzz_support.*`, seeds and dictionaries stay in `tui`; the statistics, smoke and AFL++
invocation helpers are sourced from `../tui-support/fuzz/fuzz_common.sh` (S3a, signed support tag
`v0.1.1`; current support pin is signed `v0.1.2`, `0e7fe68e5d89ed3e2c2c1b0986a1f9851926c94d`).

On Linux the default requires `afl-fuzz` and `afl-qemu-trace` on `PATH` and runs
`afl-fuzz -Q -m none -V <seconds> -i seeds/<h> -o <out>/<h> [-x dict] -- bin/fuzz_<h>` with the
environment below. QEMU mode is needed because the Ada harnesses are built with GNAT/GPRbuild, not
an AFL compiler wrapper. `--dumb` runs the same command with `-n` instead of `-Q` and does not
require `afl-qemu-trace`; dumb mode has no coverage bitmap guidance, so it mainly exercises crash
and hang detection. The harness binaries are deterministic, bounded and make no heap growth loops.

```text
AFL_SKIP_CPUFREQ=1
AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1
AFL_NO_UI=1
```

Per-harness `edges_found`, `bitmap_cvg`, `saved_crashes` and `saved_hangs` are read from
`fuzzer_stats`. The script exits nonzero if AFL fails or any crash or hang is saved. On macOS AFL++
QEMU is Linux-only: `--smoke` runs directly, and the default invocation prints a note and falls back
to the seed smoke. `just fuzz` runs the smoke. The Fuzz workflow checks out `tui-support` as a
sibling at the pinned support ref (signed `v0.1.2`, `0e7fe68e5d89ed3e2c2c1b0986a1f9851926c94d`).

## CI

`.github/workflows/fuzz.yml` runs on pushes to `main`, pull requests, manual dispatch and a weekly
schedule on `ubuntu-latest` (timeout 20 minutes). It installs Alire, builds the harnesses with the
validation profile, runs `tests/fuzz/run_fuzz.sh --dumb --seconds 20` inside
`nix shell github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d#aflplusplus` (QEMU mode
crashes its fork server on the GitHub runner), and on failure tars `/tmp/tui-fuzz-out` to
`/tmp/tui-fuzz-artifacts.tgz` before uploading it, avoiding AFL queue filenames containing colons.
The workflow builds and runs all seven harnesses in dumb mode; QEMU coverage runs are local on Linux
(`run_fuzz.sh --seconds N`).
