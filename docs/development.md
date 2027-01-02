# Ada development environment

How the tui library and its sibling apps (tui-ping, tui-du and tui-top) are developed on NixOS
(primary) and macOS. The same tools work on any Linux with Alire, GNAT and GPRbuild installed.

## Toolchain (already on our machines)

nixos-config home/dev.nix installs on workstations (Linux and macOS):

- `alire` (alr 2.1), a wrapped `gprbuild`, and `gnat` 16.2 (Ada 2022)
- `just` for task recipes (each repo has a `justfile`: build, validate, test, run, clean, packages)
- `ada-language-server` from izaac/nix-packages (prebuilt GPL-3.0 binary, Linux and macOS);
  `alr toolchain` shows the nix toolchain as external
- `gdb` on Linux; macOS uses `lldb` (gdb needs codesigning there)

Alire is the Cargo of Ada: `alr build`, `alr test`, `alr with`. GPRbuild is the Make of Ada: the
`.gpr` files define projects, sources and switches, and Alire generates the small
`config/*_config.gpr` projects for each crate.

The sibling apps tui-ping, tui-du and tui-top pin the library relative (`../tui`), and all four
repositories consume shared tooling through relative symlinks into `../../tui-support/tools/` (plus,
for tui/ping/du, the S3a shared pty bridge/capture filter and fuzz helpers from the next signed
support tag `v0.1.1`). Check the repositories out next to each other and pin `tui-support` at signed
tag `v0.1.1` (`38cf060b48e501497f4b889c5f3d83d329574e34`) for the S3a shared assets:

    git clone https://github.com/izaac/tui
    git clone https://github.com/izaac/tui-ping
    git clone https://github.com/izaac/tui-du
    git clone https://github.com/izaac/tui-top
    git clone https://github.com/izaac/tui-support
    git -C tui-support checkout v0.1.1

## Daily commands

Inside either repo:

    just build       # alr build
    just validate    # -gnatwe, -gnato, -gnatVa, -gnata, -gnaty style checks (warnings are errors)
    just test        # AUnit plus pty integration (and orphan regression)
    just c-audit     # C shim security audit gate (analyzers, sanitizers, Valgrind, formal)
    just clean

tui only: `just hello` runs the example. tui-ping: `just run example.com`, `just nix-build`,
`just packages 0.1.0 amd64`; tui-du and tui-top carry their own build/test recipes for their CLI
apps.

Without just: `alr build`, `alr test`, `alr run -- <target>`, `alr -C examples/hello run`.

The validation profile is the formatting and hardening gate: it adds `-gnato` (overflow checks),
`-gnatVa` (all validity checks), `-gnata` (assertions and contracts) and `-fstack-protector-strong`
for C sources, on top of `-gnatwa -gnatwe -gnaty`. GNAT style checks flag tabs, length, casing and
spacing. nixpkgs GNAT does not ship gnatpp, so the style check is the formatter contract. Release
builds keep `-gnatwa` without `-gnatwe`.

## Editors

Helix: Ada is built in (tree-sitter grammar, `ada-language-server`). With `ada_language_server` on
PATH, open any `.ads` or `.adb` file in the repo and the language server starts; `alire.toml` /
`*.gpr` mark the project root.

Neovim (LazyVim): nixos-config adds `nvim/lua/plugins/ada.lua`, enabling the `ada_ls` server from
nvim-lspconfig and the `ada` treesitter parser. Mason is disabled; the server comes from the user
profile PATH installed by nixos-config. Go to definition, hover and diagnostics work once the
project builds (`alr build` generates the config projects ALS reads).

## Debugging

- Linux: `gdb bin/tui_ping` (Ada-aware; set breakpoints on Ada subprograms).
- macOS: `lldb bin/tui_ping` (the Nix toolchain uses DWARF symbols).
- For release investigations use the validation build first; the pty harness in tests/interactive is
  the quickest way to reproduce terminal behavior.

## Tests and CI

- Pure logic: headless AUnit in tests/.
- Runtime checks: the test GPRs (`tests/tui_tests.gpr` and `tests/interactive/tui_interactive.gpr`)
  compile test code with `-gnata`, `-gnato` and `-gnatVa`, so contracts, assertions, overflow checks
  and validity checks execute during the suite. The tests link `../tui.gpr`, whose objects would
  otherwise follow Alire's configured build profile (release for `alr test`); `tests/run_all.sh`
  exports `TUI_PROFILE=validation` and `tui.gpr` honors that external to build the library from
  `obj/validation` with the validation switches (`-gnata`, `-gnato`, `-gnatVa`, `-gnatwe` and
  `-gnaty` checks). `just test` runs `alr test` and `alr test` runs `tests/run_all.sh`, so both
  local and CI Test runs execute library and test contract checks. Set `TUI_PROFILE=validation` when
  invoking `gprbuild` directly if you need the same library checks outside the script; verbose
  builds print the chosen object directory.
- Terminal lifecycle: tests/interactive pty bridge plus driver, asserting header, braille output,
  exit status, alt-screen/cursor restore, and orphan teardown with red-green evidence in
  docs/redgreen/.
- Untrusted input: tests/fuzz/ holds seven AFL++ harnesses covering the input decoder, Unicode/Text,
  wrapping, widgets (including List, Table, Scrollbar, Chart, Block border kinds/custom sets and
  Buffer.Diff), Buffer operations (including Clear_Area diff and Swap), Canvas markers/shapes, and
  pure ANSI/SGR serialization. `just fuzz` builds the validation harnesses and runs the seed smoke
  on macOS and Linux through the wrapper that sources shared AFL++ helpers from
  `../tui-support/fuzz/` (the harness list, library-specific `fuzz_support`, seeds and dictionaries
  stay in `tui`); on Linux run
  `nix shell nixpkgs#aflplusplus -c sh tests/fuzz/run_fuzz.sh --seconds 30` for coverage-guided
  AFL++ QEMU mode. See tests/fuzz/README.md for options, seeds and dictionaries.
- Builds are reproducible with `nix build .` (tui-ping flake) and `alr build` (with the sibling tui
  checkout).

## Proofs

SPARK proofs cover the pure cores listed in `prove.gpr`: `Tui.Geometry` (spec and body),
`Tui.Style`, `Tui.Layout`, `Tui.Unicode`, the shared saturating/clamping arithmetic `Tui.Math`, the
canonical marker table `Tui.Marker_Math` and the pure drawing arithmetic helpers
`Tui.Scrollbar_Math`, `Tui.Canvas_Math`, `Tui.Chart_Math`, `Tui.Gauge_Math` and
`Tui.Sparkline_Math`. All eleven packages carry package-level `pragma SPARK_Mode (On)` in spec and
body. Geometry carries arithmetic preconditions for overflow freedom (`Right`, `Bottom`, `Area`,
`Bounds_Fit`, `Contains`, `Inner`, `Outer`) and proves `Intersect` over overlap, disjoint, touching,
empty and near-maximum rects (15 checks plus 2 for `Bounds_Fit`). Style proves `Patch` plus the
modifier `"or"` postcondition with a loop invariant in the body. Layout proves the solver core
`Split_Impl` (211 checks), `Mul_Div_Clamped` (5 checks), `Round_Div_Clamped` (11 checks),
`Group_Weight` (1 check), `Effective_Weight` (1 check) and `Tier` (1 check): all 64-bit
intermediates are bounded, priority passes stay within usable space, fill distribution stays within
remaining usable space, segment sizes and starts stay inside `Area`, and the flex placement loops
carry loop invariants. `Tui.Unicode` proves UTF-8 decode range safety, width table postconditions,
and `Display_Width` with loop invariants and a decreases variant; its public length precondition
`S'Length <= Natural'Last / 2` keeps the Natural width sum overflow-free.

The shared arithmetic and drawing math helpers are proved and called by the widgets with identical
behavior: `Tui.Math` proves saturating `Add_Sat`/`Sub_Sat`/`Mul_Sat` and upper/coordinate clamps (19
proof checks). `Tui.Marker_Math` proves the single canonical marker table, resolutions, cell limits,
`From_Position` and `Clamp_Cells` (10 proof checks). `Tui.Scrollbar_Math` proves saturating
`Mul_Div`, `Thumb_Length` clamped to `1 .. Track` and `Thumb_Bounds` (thumb length, start and
trailing track; 17 proof checks). `Tui.Canvas_Math` proves marker resolutions, grid bounds, cell/bit
mapping, point and rectangle clipping, and Bresenham `Line_State`/`Advance` overflow freedom (46
proof checks). `Tui.Chart_Math` delegates marker resolutions and limits to the shared table and
proves cell clamps, `Grid_Dots` and coordinate clamping (12 proof checks). `Tui.Gauge_Math` proves
eighth-cell totals, full/partial split, cell clamp and centered label width/offset (16 proof
checks). `Tui.Sparkline_Math` proves floor level scaling clamped to `1 .. 8`, visible count and
direction index mapping (8 proof checks). Geometry adds `Intersect`/`Bounds_Fit` to reach 51 checks.
The arithmetic helper packages total 128 proof checks (99 drawing math plus `Tui.Math` 19 and
`Tui.Marker_Math` 10); the widget wrappers keep their non-SPARK heap, string and float handling.

The current `gnatprove -P prove.gpr --level=2 -j8 --timeout=5` run reports 591 total rows (62 new
over 529: 467 prover results: 318 run-time checks, 86 assertions, 62 functional contracts and 1
termination check proved; plus 124 flow results: 47 initialization and 77 termination flow), all
proved, 0 unproved, 0 justified and no `pragma Assume`. Layout keeps 230 checks (Split_Impl 211,
Mul_Div_Clamped 5, Round_Div_Clamped 11, Group_Weight 1, Effective_Weight 1, Tier 1), Unicode 51,
Style 7 and Geometry 51 (Intersect 15, Bounds_Fit 2).

Layout contracts added for proof and overflow freedom: `Split` requires `Area.X + Area.Width` and
`Area.Y + Area.Height` to fit in `Coordinate`, and `Constraints` bounds to lie in `Positive`.
Split's documented `Constraint_Error` when `Constraints'Length > Max_Constraints` stays in the
public `Split` wrapper, which is `SPARK_Mode => Off` because GNAT 15 does not allow
`Exceptional_Cases` on functions and explicit raises in SPARK functions become unproved "unexpected
exception" obligations. The wrapper checks the count and calls the proved `Split_Impl`, whose
additional precondition bounds `Constraints'Length` by `Max_Constraints`. Public `Spacers` and
`Split_With_Spacers` wrappers plus the `Spacers_For` gap derivation over segment rects stay
`SPARK_Mode => Off` for the same guards and saturating spacer bounds. `Mul_Div_Clamped` and
`Round_Div_Clamped` use the fact that their operands are bounded by `Natural'Last` (product below
`2**62`) to compute floor and half-up division directly; `Round_Div_Clamped` doubles the remainder
instead of adding half to the product so no extra overflow proof is needed.

`Tui.Buffer`, the `Tui.Canvas` owner, `Tui.Canvas_Clip`, `Tui.Text`, `Tui.Wrap`,
`Tui.Widgets.Render_Support`, `Tui.Widgets.List`, `Tui.Widgets.Table` and the remaining widget
float/string rendering were evaluated and remain non-SPARK:

- Buffer: `Buffer` derives from `Ada.Finalization.Controlled` and owns a `Cell_Array_Access` heap
  array allocated in `Create`/`Resize` and deeply copied in `Adjust`; `Finalize` calls
  `Ada.Unchecked_Deallocation`. SPARK rejects unproved access/ownership and unchecked deallocation,
  and `Diff` returns `Change_Vectors.Vector` from `Ada.Containers.Vectors`, outside the SPARK
  library. `Cell.Symbol` is an `Ada.Strings.Bounded` string with no SPARK model, and
  `Set_Span`/`Set_Line` take `Tui.Text.Span` with `Unbounded_String`. Body contracts also lack the
  `Cells /= null` and bounds invariants needed for direct array access.
- Canvas owner: the arithmetic is proved in `Tui.Canvas_Math`, but the `Cell_Array_Access` ownership
  plus `Controlled` `Adjust`/`Finalize` and `Unchecked_Deallocation` control flow still blocks
  `Create`, `Clear`, `Set_Dot`, `Is_Set` and `To_Cell`; `Index` also needs bounds preconditions for
  `Row`/`Col` and an overflow-free product. The floating-point Liang-Barsky parameters, floor and
  round helpers and normalized grid map are shared with Chart as non-SPARK `Tui.Canvas_Clip`; the
  circle `sqrt` raster and `Glyph_For` string encoder stay in the non-SPARK Canvas wrapper.
- Chart widget wrapper: the proved `Tui.Chart_Math` delegates marker resolutions/limits to
  `Tui.Marker_Math` and proves cell clamps, grid dots and coordinate clamping. Float bounds
  `Expand`, `Resolve_Bounds`, `Map_Bounded`, `Clip_Segment`, non-finite filtering and string
  labels/titles stay in the non-SPARK wrapper; reusable floor/round, Liang-Barsky clip parameters
  and normalized grid mapping live in non-SPARK `Tui.Canvas_Clip`, and Bresenham stepping reuses
  proved `Tui.Canvas_Math`.
- Gauge and Sparkline wrappers: the proved helper packages cover integer fill, label offset, scaling
  and direction arithmetic. Float ratio clamp, percentage text, glyph drawing and alignment helpers
  live in non-SPARK `Tui.Widgets.Render_Support`; `Unbounded_String` labels, glyphs and Unicode
  display width stay in the non-SPARK wrappers.
- Scrollbar wrapper: the proved `Tui.Scrollbar_Math` covers thumb and track arithmetic; symbol
  strings, styles and buffer drawing remain in the non-SPARK wrapper.
- Text, Wrap, List and Table: `Span.Content` is `Ada.Strings.Unbounded.Unbounded_String`, and
  `Line`/`Text` hold `Ada.Containers.Vectors` (`Span_Vectors`, `Line_Vectors`), both heap-backed
  standard containers without SPARK support. `To_Span`/`To_Text`, wrapping, list/table row
  containers and rendering append and split through them. Fuzzing covers the remaining input and
  rendering edges.

Later proof path: keep the heap owners as thin `SPARK_Mode => Off` shells over proved pure helpers,
for example a `Glyph (Mask : Natural) return String` helper in Canvas and `UTF8_Sequence_Length` in
Buffer; for full Buffer/Canvas proofs move grid storage to bounded or formal-modeled arrays with
explicit `Cells` bounds invariants, replace `Unchecked_Deallocation` with scoped/ownership types and
use formal vectors or bounded strings for Text/Span. No large refactor is attempted in E2.

Run from the repository root on Linux x86_64 (the nixpkgs gnatprove toolchain is not available for
aarch64-darwin; use a Linux CI runner or plex over ssh):

    just prove

or directly:

    nix shell nixpkgs#gnat15Packages.gnatprove nixpkgs#gnat15Packages.gnat \
      nixpkgs#gnat15Packages.gprbuild nixpkgs#z3 nixpkgs#cvc5 \
      -c gnatprove -P prove.gpr --level=2 -j8 --timeout=5

The `Prove` workflow (`.github/workflows/prove.yml`) runs the same command on `ubuntu-latest` for
pushes to `main`, pull requests and manual dispatch. It installs a flakes-enabled Nix with
SHA-pinned `DeterminateSystems/nix-installer-action` v23, writes the SPARK summary to the job
summary, and uploads the full `prove.log` as the `gnatprove-log` artifact (always, including
failures). macOS developers rely on this CI job because the nixpkgs gnatprove toolchain is not
available for aarch64-darwin; `just prove` is the local route on x86_64-linux (or plex).

`prove.gpr` lists only the proven sources (`tui.ads`, `tui-geometry.ads`, `tui-geometry.adb`,
`tui-math.ads`, `tui-math.adb`, `tui-marker_math.ads`, `tui-marker_math.adb`, `tui-style.ads`,
`tui-style.adb`, `tui-layout.ads`, `tui-layout.adb`, `tui-unicode.ads`, `tui-unicode.adb`,
`tui-scrollbar_math.ads`, `tui-scrollbar_math.adb`, `tui-canvas_math.ads`, `tui-canvas_math.adb`,
`tui-chart_math.ads`, `tui-chart_math.adb`, `tui-gauge_math.ads`, `tui-gauge_math.adb`,
`tui-sparkline_math.ads`, `tui-sparkline_math.adb`), uses `obj/prove`, and needs no Alire `config/`
project. `gnatprove` is pinned to the `gnat15Packages` set because the default nixpkgs gnat16 set
has `gnatprove = null`; z3 and cvc5 supply the provers (alt-ergo is unfree in nixpkgs and omitted).

## C shim security audit

The only C in the family is small fixed-argument POSIX glue imported from Ada:
`src/posix/tui_ioctl.c` in tui, `src/du_posix_c.c` in tui-du, `src/tui_top_platform_c.c` in tui-top
and the test-only `tests/interactive/src/pty_bridge.c` shared by tui, tui-ping and tui-du (canonical
copy in `tui-support/tests/interactive/src/`, symlinked into each repo). `just c-audit` runs
`tools/c_audit.sh`, a symlink to the canonical runner in the sibling `../tui-support` checkout
pinned at signed tag `v0.1.1`; the same workflow runs it in `.github/workflows/c-audit.yml` after
checking out `izaac/tui-support` at the pinned commit SHA as a sibling of `tui`. Product shims,
`tests/c/` harnesses and formal files stay in this repository.

Gate steps:

- Strict compile with `clang` and `gcc` in C11 and `-Werror`, with
  `-fstack-protector-strong -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion`, plus
  `-Wshadow -Wcast-qual -Wstrict-prototypes -Wmissing-prototypes -Wformat=2`. Linux adds
  `-O2 -D_FORTIFY_SOURCE=2`. On macOS the tui-top shim is compiled both for the Apple branch and
  with `-U__APPLE__` for the Linux stub branch. Linux runs cover the stub branch with glibc headers
  on plex and CI.
- `clang --analyze`, `clang-tidy` (`security-*`, `cert-*`, `bugprone-*`, `clang-analyzer-*`),
  `cppcheck --enable=warning,style,performance,portability --inconclusive --std=c11`,
  `flawfinder --minlevel=3 --error-level=3`, and `gcc -fanalyzer`.
- ASan+UBSan C harnesses under `tests/c/`: `test_tui_ioctl.c`, `test_du_posix_c.c`,
  `test_tui_top_platform_c.c`, and `test_pty_bridge.py` driving a sanitized `pty_bridge` through
  exit status, missing program, SIGTERM teardown and stdin EOF teardown.
- Valgrind memcheck and leak-check over the same harnesses and pty bridge driver on Linux (skipped
  on macOS where Valgrind is unavailable).
- CBMC bounded checks in `tests/c/formal/cbmc_*.c` (bounded inputs and steps listed below) and
  Frama-C WP/RTE on the tui-top timebase arithmetic (`tui_top_ticks_to_ns` 7/7 goals, `sat_add_u64`
  2/2 goals) when Frama-C is on PATH.

Tool versions used for the audit (2027-01-01):

- macOS aarch64-darwin: Apple clang 21.0.0, clang-tidy 21.1.8, cppcheck 2.23.0, flawfinder 2.0.20,
  gcc 16.2.0, CBMC 6.11.0, Python 3.15.3.
- Linux x86_64 NixOS (plex): clang and clang-tidy 21.1.8, cppcheck 2.22.0, flawfinder 2.0.20, gcc
  16.2.0, CBMC 6.11.0, Valgrind 3.27.1, Frama-C 33.0, Python 3.14.10.
- CI Ubuntu uses the apt packages (`clang`, `clang-tidy`, `cppcheck`, `flawfinder`, `gcc`, `cbmc`,
  `valgrind`, `python3`, plus `frama-c` for the tui-top workflow); the script prints the exact
  versions at the top of every run.

Findings fixed:

- High: `tui_du_lstat` wrote `*kind`, `*size` and `*blocks` before checking them; a null output
  pointer caused a NULL write and SEGV (UBSan and ASan reproduced on the original source, CWE-476).
  It now returns -1 without writing when any output pointer is null. `tests/c/test_du_posix_c.c`
  covers null outputs, regular/directory/symlink/FIFO/missing entries and `isatty`; CBMC proves the
  109 bounded properties including null rejection and output zeroing.
- Medium (pty_bridge, now one canonical support copy symlinked by the three repos): `write_all` spun
  forever when `write` returned 0 (CWE-835) and accepted `n > len`; both now return -1. `now_ms`
  zero-initializes `timespec`, checks `clock_gettime`, saturates `tv_sec * 1000` and the drain
  deadline to avoid signed overflow (CWE-457/CWE-190). `child_pid` is `volatile sig_atomic_t`, the
  signal handler preserves `errno`, and non-restarting `sigaction` handlers replace `signal()`.
  Early `grantpt`/`unlockpt`/`ptsname`/`fork` error paths close `master`; the child checks `setsid`,
  `TIOCSCTTY` and `dup2` failures; the dead `child_done` store and `fprintf` usage string were
  removed. ASan, UBSan, Valgrind and CBMC cover the helper bounds.
- Medium (tui-top HEAD f8f7ae6): `tui_top_net_sample` deduplicated interfaces with `strncmp` over
  stored truncated names, so distinct interface names sharing a prefix or long names clipped to the
  same prefix merged byte counters (CWE-20/CWE-682). The patch adds `tui_top_net_slot` with
  caller-kept full-name pointers, bounded slots and tests; CBMC proves bounded slot and count
  indices. The same fix is already present in the Stage 5b working copy.
- Low (tui-top HEAD): `tui_top_uid_name` used unbounded `strlen` on the passwd name (now `strnlen`),
  `tui_top_sys_boot` used a `time_t` cast comparison that can misfire on narrow `time_t` (replaced
  by `time_t_to_ll` clamping through `uintmax_t`), and the KERN_PROCARGS2 offset loop was extracted
  to pure `tui_top_format_procargs2` with explicit capacity and termination checks so the same code
  is unit and formally checked; behavior is unchanged and tests cover malformed argc, missing NULs,
  clipping and control-byte sanitization. `tui_top_platform_c.h` adds prototypes for
  `-Wmissing-prototypes`; feature-test macros make strict C11 Linux builds clean.
- Low (tui): `tui_ioctl.c` had no prototype or header and no strict warning gate; `tui_ioctl.h` was
  added and the wrapper compiles clean with `-Werror`.

Suppressions and limitations (documented, reviewed):

- `clang-tidy`: `-bugprone-easily-swappable-parameters` (fixed POSIX and Ada shim parameter order),
  `-cert-err33-c` (best-effort POSIX cleanup calls), and
  `-clang-analyzer-security.insecureAPI.DeprecatedOrUnsafeBufferHandling` (C11 Annex K `*_s`
  functions are unavailable on macOS and glibc; every buffer uses explicit bounds and static sizes).
  Feature-test macros `_XOPEN_SOURCE`, `_DARWIN_C_SOURCE` and `_DEFAULT_SOURCE` carry inline
  `NOLINT` with the reason.
- `gcc -fanalyzer`: `-Wno-analyzer-fd-leak` on `pty_bridge` only; the child `dup2` descriptors 0, 1
  and 2 are intentionally inherited across `execvp` (or closed by `_exit`), which GCC reports as
  leaks on this path.
- `flawfinder`: the gate fails on level 3 and above. Level 1 and 2 hits are static stack arrays,
  bounded `read`/`memcpy` and NUL-terminated OS strings; reviewed and documented. Inline
  `flawfinder: ignore` markers carry the justification for the two intentional cases: `execvp` in
  `pty_bridge` (test subject argv, no shell) and `readlink` in `tui_top_readlink` (read-only procfs
  path, output bounded and sanitized).
- CBMC harnesses are bounded: parser buffer 9 bytes and unwind 20 (representative of the 8192-byte
  runtime buffer), `numer` and `denom` at most 4 for timebase checks, slot arrays of 4, and modeled
  `lstat`, `ioctl`, `readlink`, `write` and `clock_gettime` with explicit assumptions. `sat_mul_u64`
  is not BMC-proved because symbolic 64-bit division in its overflow guard times out the solver; its
  guard is simple and exercised through runtime harnesses.
- Frama-C: `tui_top_ticks_to_ns` (7/7 RTE goals) and `sat_add_u64` (2/2) are proved by WP in the
  gate. An attempt on `tui_top_format_procargs2` proved 18/48 goals; the remaining loop invariants,
  termination and `memcpy` separation obligations are unproved in Frama-C and are covered instead by
  the bounded CBMC proof and C harness. `tui_du_lstat` has an ACSL contract; WP proved 32/37 goals,
  with the remaining `lstat` libc pointer-validity and spec goals unproved, so it stays gated by
  CBMC and ASan/UBSan.
- Valgrind on plex also ran app-level smokes: `tui_du` fixture scan was clean; `tui_top --snapshot`
  fixture was clean with `--max-stackframe=16777216` because the one-shot snapshot is a ~2.7 MiB
  stack object above Valgrind's default 2 MiB stack-frame switch, which otherwise reports false
  invalid-stack reads in the GNAT runtime; `tui_ping` on a loopback pty and `examples/hello` showed
  no C errors but 16-byte definite leaks from the Ada `new ANSI_Backend` allocation in the caller.
  Cause: `Terminal` borrows `Backend_Access` for the lifetime of the terminal and does not free it,
  so a caller that allocates `new Tui.Backends.ANSI.ANSI_Backend` must release it after the Terminal
  leaves scope. `examples/hello` and the README demo now use an `aliased` stack backend with
  `Backend'Unchecked_Access` (no heap allocation, leak removed); sibling apps `tui-ping` and
  `tui-top` now use the same stack pattern. Any similar caller should do the same or add an
  `Ada.Unchecked_Deallocation` call after the Terminal scope.
- tui-top HEAD f8f7ae6 was audited from a copy under `/tmp` because Stage 5b has uncommitted edits
  in the real tree; findings, the fixed copy, patch and report live in the C audit log bundle. Apply
  the patch after Stage 5b to bring the same header, prototypes, net slot fix, parser helper, strict
  C11 macros, tests, just recipe, workflow and docs into tui-top.

## Documentation

The public API reference is generated with GNATdoc and published to <https://izaac.github.io/tui/>
by the Docs workflow (`.github/workflows/docs.yml`). The workflow checks out `izaac/tui-support` at
signed tag `v0.1.1` (`38cf060b48e501497f4b889c5f3d83d329574e34`) as a sibling `tui-support`
directory before invoking the symlinked tools and theme assets. Every push to `main` and manual
dispatch on `main` rebuilds and deploys the HTML to GitHub Pages; pull requests build the same
output without deploying. The repository's Pages setting must use `build_type=workflow`.

Locally, install GNATdoc from the Alire index into `~/.alire/bin` and run the recipe:

    alr -n install gnatdoc_bin
    export PATH="$HOME/.alire/bin:$PATH"
    just docs

`just docs` runs `tools/gen_docs.sh`, which builds the crate with `alr -n build`, clears `docs/api`,
and runs:

    gnatdoc -P tui.gpr -O docs/api --backend html --generate public \
      --style leading --warnings

Use `sh tools/gen_docs.sh --no-build` after a manual build. GNATdoc also reads the `Documentation`
package in `tui.gpr` (`Output_Dir` `docs/api`, `Excluded_Project_Files` `config/tui_config.gpr`).
The generated HTML in `docs/api` is ignored by git; do not commit it.

GNATdoc 26 emits index links for nested entities (for example `Tui.Terminal.Frame`) as
`<64-hex>.html` pages that do not exist; the entity is an anchor `id=<64-hex>` inside its parent
unit page. After generation, `tools/gen_docs.sh` runs `python3 tools/fix_gnatdoc_links.py docs/api`,
which rewrites those links to `<parent-page>.html#<64-hex>` (preserving quoted or unquoted attribute
style), then fails if any internal link still points at a missing HTML file.

The same script run also invokes `python3 tools/apply_gnatdoc_theme.py docs/api`, which copies the
canonical `gnatdoc-theme.css` and `gnatdoc-theme.js` assets from `../tui-support/docs/` (resolved
from the real script path) into `docs/api` and injects a relative stylesheet link, deferred script,
and fixed top-right toggle button into every generated page. The picker follows
`prefers-color-scheme` by default and persists a manual light or dark choice in `localStorage` under
`gnatdoc-theme` (assets are linked with a `?v=2` query so CDN caches refresh on theme changes); the
CSS media query keeps pages readable without JavaScript. Unit pages load in the GNATdoc content
iframe, so the script also mirrors the parent page's `data-theme` and broadcasts theme changes with
`postMessage`; `body.content` carries the theme colours explicitly. Both post-processors are
idempotent and require `python3`. Their deterministic tests run with
`python3 tools/test_fix_gnatdoc_links.py` and `python3 tools/test_gnatdoc_theme.py` (also in the
Docs workflow).

Annotations are leading Markdown comments in the public `src/*.ads` specs: a short summary before
the declaration, `@param Name Description` for every parameter, `@return Description` for function
results, plus `@field` for record components and discriminants and `@enum` for enumeration literals.
Keep lines within the 79-column style limit and leave contracts and behaviour untouched.

## Benchmarks

`just bench` builds the library and the nested `benchmarks/` crate in release mode, then runs
`benchmarks/run.py`. The Ada harness in `benchmarks/src/tui_bench.adb` warms up each case and
reports the best of three runs for buffer diff and fills, string and span writes, canvas line and
glyph paths, ANSI SGR formatting, `Wrap.Wrap_Line`, `Terminal.Draw` over a memory backend, wrapped
`Paragraph` rendering, and the `Tui.Testing` render, text and SVG pipelines. `run.py` appends the
child process peak RSS and wall time rows to the report, normalized to MiB. On macOS `ru_maxrss` is
used directly (bytes); on Linux `RUSAGE_CHILDREN` `ru_maxrss` inherits the Python parent's RSS at
fork time, so `run.py` samples the child's `VmHWM` high-water mark from `/proc/<pid>/status`
instead. That makes the RSS row comparable across CI runners and reflects the benchmark process. It
also supports `--out FILE`.

Same-runner local macOS arm64 comparison for the hot path and wrap changes (best of three, ns/op):

| Benchmark                          | Before |  After |   Change |
| ---------------------------------- | -----: | -----: | -------: |
| Buffer.Diff 80x24 (10 changed)     |  77031 |  59836 |     -22% |
| ANSI.Style_To_SGR (fg/bg/mods)     |    243 |     97 |     -60% |
| Wrap.Wrap_Line 200 chars width 20  |  44888 |  19269 | 57% less |
| Terminal.Draw 80x24 frame (memory) | 170703 | 144344 |     -15% |
| Paragraph wrapped render 60x8      | 135086 |  80974 |     -40% |

The other rows stayed within noise. The extended benchmark suite measured 4.9 MB peak RSS and 4.0 s
wall time after the change (4.5 MB and 5.2 s before the same suite run).

Expected Linux output was about 3.2 MB peak RSS and 2.2 s wall time with the original rows; the
macOS figures are about 3 MB and 1.1 s before the added wrap, terminal and paragraph rows. Massif
shows the heap peaks at 625,784 bytes in `Buffer.Diff`'s two 80x24 buffers (66% of the peak);
`To_Text` and `To_SVG` do not grow the heap beyond the steady render buffers. The rest of RSS is
mostly executable text (about 1.0 MB `.text`) and shared libc pages. Tuning was tested and rejected:
`MALLOC_MMAP_THRESHOLD_=131072`/`MALLOC_TRIM_THRESHOLD_=131072` and `GLIBC_TUNABLES` leave RSS at
3.2 MB and slow the run to about 2.8 s; `-Wl,--gc-sections` changes neither binary size nor RSS;
`strip` cuts the on-disk binary from about 3.7 MB to 1.1 MB but does not change RSS. See
`benchmarks/README.md` for the details.

The `Benchmarks` GitHub workflow runs on `v*` tags and manual dispatch. It writes the report to the
job summary, uploads it as the `bench-report` artifact, and attaches it to the matching GitHub
release for tags. Treat wall time numbers as budgets and deltas on the same runner rather than
absolute guarantees: shared CI runners are noisy, so compare same-runner runs. For RSS on tui-ping
live runs, use `pty_capture --stats`.

## Snapshots

`Tui.Testing` renders a `Draw` callback into an in-memory `Tui.Buffer` with no terminal, raw mode,
ANSI escapes, or POSIX calls. `To_Text` produces a deterministic UTF-8 line grid and `To_SVG` a
standalone dark-theme SVG, so the plain text and SVG goldens are readable by agents and diff
cleanly. `Check_Snapshot` compares actual output with the golden file byte for byte and prints a
line diff on mismatch. Regenerate the goldens with:

    UPDATE_SNAPSHOTS=1 alr test

tui-ping keeps its goldens under `tests/snapshots/tui-ping/` (for example `ping_fixture.txt` and
`ping_fixture.svg`) and renders the same `Ping_Render` package that the live app uses; tui-du and
tui-top keep their own snapshot directories and share the same capture helpers.

## Troubleshooting ALS diagnostics

If an editor shows "cannot find name" for everything (even Ada, GNAT, Tui), ALS failed to load the
project, usually because its embedded GPR2 cannot see the nixpkgs GNAT toolchain. nixos-config fixes
this by generating a toolchain configuration project with gprconfig and writing
`~/.config/als/config.json` with `gprConfigurationFile` pointing at it.

Check:

- `cat ~/.config/als/config.json` exists and its file path is readable.
- `alr build` has run once in the repo (generates `config/*_config.gpr`).
- Restart the editor or LSP after rebuilding the profile.

ALS logs land in `~/.als/ada_ls_log.*.log`; "libraries are not supported on this platform" or
stalled project loading point at this toolchain config.

## Linux notes

The toolchain lives in the home profile (home/dev.nix) on NixOS desktops; servers like plex do not
get it by design. On non-Nix Linux use your distro packages or Alire's toolchain
(`alr toolchain --select gnat_native gprbuild`), which needs no nix gprconfig wrapper. On a fresh
non-Nix machine ALS can be taken from the AdaCore release tarballs; our nix-packages derivation
shows the layout.

## Python security audit

All Python scripts, shared tools, benchmark helpers and pty drivers are checked by `just py-check`,
`just py-fmt` and `just py-test`. The gate is shared through `tools/py_check.sh`, a symlink to the
canonical script in the sibling `../tui-support` checkout pinned at signed tag `v0.1.1`
(`38cf060b48e501497f4b889c5f3d83d329574e34`); `tui-support` owns the canonical tool sources, tests
and strict config. The script uses the pinned nixpkgs revision from the nixos-config `flake.lock`
(`cdaea047fcab9e534ffff5011e32872ec500665d`): Python 3.14.11, ruff 0.17.6, mypy 2.4.1, bandit 1.9.4
and Hypothesis 6.168.1. No runtime third-party Python packages are required; the scripts use only
the standard library.

- `pyproject.toml` enables ruff `select = ["ALL"]` with `target-version = "py311"` and line length
  100, ruff format, and mypy strict mode with `warn_unreachable`, redundant-expression, truthy-bool,
  possibly-undefined and unused-awaitable checks, plus `disallow_any_generics` and
  `no_implicit_optional`. Per-file ignores cover only test-style rules, standalone test scripts and
  the fixed-argv `subprocess` calls in the pty capture and comparison tools.
- All functions, methods and globals carry type hints and docstrings. Untrusted input is handled
  totally: ANSI parsing clamps cursor and edit parameters, malformed VmHWM and massif lines are
  ignored safely, and runtime contracts raise `ValueError` or `TypeError` with messages instead of
  using `assert`.
- Security controls: subprocess calls use list arguments with `shell=False` and explicit timeouts,
  pty children use `start_new_session=True`, temporary files use `TemporaryDirectory` or
  `TemporaryFile`, files specify `encoding="utf-8"`, and no `eval`, `pickle` or shell interpolation
  is used. Bandit runs over all scripts with inline `# nosec B404/B603` justifications only for the
  fixed-argv subprocess and pty tools.
- Hypothesis property tests cover the ANSI screen parser, CSI parameter parsing, winsize encoding,
  VmHWM parsing, GNATdoc link and theme helpers, massif parsing, report formatting, compare_dust
  case construction and pty bridge argument parsing, and pty driver pure helpers. Properties use
  fixed seeds (`derandomize=True`), bounded example counts and a 1 s deadline.
- `.github/workflows/python-audit.yml` checks out `izaac/tui-support` at signed tag `v0.1.1` (commit
  `38cf060b48e501497f4b889c5f3d83d329574e34`) and `tui` as sibling directories, then runs
  `sh tools/py_check.sh check` from `tui` on `ubuntu-latest` with `permissions: contents: read`,
  SHA-pinned checkout and nix-installer actions, `persist-credentials: false`, and no secrets. The
  gate covers this repository's benchmarks and pty bridge tests plus the shared tools through the
  symlinks. The pty integration drivers still run inside the Ada test suite on both Darwin and
  Linux; the Python gate runs portable unit and property checks, including the ANSI screen parser.
- Bytecode is disabled for tests (`PYTHONDONTWRITEBYTECODE=1` and `sys.dont_write_bytecode`);
  `__pycache__/` and `*.pyc` are ignored in every repository.

## Supply chain and workflow hardening

- Actions: every `uses:` entry is pinned to a full commit SHA with a trailing `# vX` tag comment.
  Current pins are checkout v5.1.0, setup-alire v6, nix-installer-action v23, upload-artifact v7,
  download-artifact v8, action-gh-release v3, configure-pages v5.0.0, upload-pages-artifact v3.0.1,
  deploy-pages v4.0.5 and dependency-review v5.0.1 (where used). `.github/dependabot.yml` opens
  weekly `github-actions` update PRs; review the new SHA and tag comment before merging. No mutable
  branch or floating major refs are allowed. No repository has a Dockerfile or compose file, so
  Dependabot covers `github-actions` only; container image digests are refreshed manually.
- Permissions: top-level `permissions: contents: read` on every workflow. Write scopes exist only at
  job level where required: `benchmarks.yml` has job-level `contents: write` only on tag pushes or
  manual dispatch to attach the benchmark report, and `docs.yml` grants `pages: write` to the build
  job and `pages: write` plus `id-token: write` to the deploy job. No workflow that runs on
  `pull_request` references secrets.
- Checkouts: every `actions/checkout` sets `persist-credentials: false`. No workflow pushes with
  persisted checkout credentials; the APT job builds its push URL from an explicit `github.token` in
  the job environment.
- Dependency review: `.github/workflows/dependency-review.yml` runs
  `actions/dependency-review-action` v5.0.1 on pull requests with `contents: read` and no secrets.
  It covers supported lockfile ecosystems only, so Alire and Nix flake inputs are reviewed through
  manual bumps; Python tooling is standard-library only, so `pip-audit` and dependency review have
  no Python packages to scan.
- Downloads and tools: CI downloads `rumdl` 0.4.4 with a per-platform SHA-256 pinned in `ci.yml`
  before extraction, and runs `prettier` 3.9.10 via `npx` at a pinned version. The docs workflow
  pins `gnatdoc_bin=26.0.0` in the Alire install step. `just prove` and the Prove workflow resolve
  `nixpkgs#...` through the runner's Nix registry (same `-j8 --timeout=5` flags); moving those to an
  explicit pinned nixpkgs revision remains a follow-up.
- Version single source: `alire.toml` holds the library release version (`0.4.0`), mirrored in
  `src/tui.ads` and generated config. `test_tui.adb` checks the public `Tui.Version` constant
  against the expected release string. Downstream apps depend on `tui ~0.4.0` and pin the `v0.4.0`
  tag by commit SHA in workflows and flake lock.
