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

The sibling apps tui-ping, tui-du and tui-top pin the library relative (`../tui`), so check their
repositories out next to this one:

    git clone https://github.com/izaac/tui
    git clone https://github.com/izaac/tui-ping
    git clone https://github.com/izaac/tui-du
    git clone https://github.com/izaac/tui-top

## Daily commands

Inside either repo:

    just build       # alr build
    just validate    # -gnatwe, -gnato, -gnatVa, -gnata, -gnaty style checks (warnings are errors)
    just test        # AUnit plus pty integration (and orphan regression)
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
- Untrusted input: tests/fuzz/ holds AFL++ harnesses for the input decoder, Unicode/Text, wrapping,
  widgets rendering and Buffer operations. `just fuzz` builds the validation harnesses and runs the
  seed smoke on macOS and Linux; on Linux run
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

The current `gnatprove -P prove.gpr --level=2` run reports 591 total rows (62 new over 529: 467
prover results: 318 run-time checks, 86 assertions, 62 functional contracts and 1 termination check
proved; plus 124 flow results: 47 initialization and 77 termination flow), all proved, 0 unproved, 0
justified and no `pragma Assume`. Layout keeps 230 checks (Split_Impl 211, Mul_Div_Clamped 5,
Round_Div_Clamped 11, Group_Weight 1, Effective_Weight 1, Tier 1), Unicode 51, Style 7 and Geometry
51 (Intersect 15, Bounds_Fit 2).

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
`DeterminateSystems/nix-installer-action@v23`, writes the SPARK summary to the job summary, and
uploads the full `prove.log` as the `gnatprove-log` artifact (always, including failures). macOS
developers rely on this CI job because the nixpkgs gnatprove toolchain is not available for
aarch64-darwin; `just prove` is the local route on x86_64-linux (or plex).

`prove.gpr` lists only the proven sources (`tui.ads`, `tui-geometry.ads`, `tui-geometry.adb`,
`tui-math.ads`, `tui-math.adb`, `tui-marker_math.ads`, `tui-marker_math.adb`, `tui-style.ads`,
`tui-style.adb`, `tui-layout.ads`, `tui-layout.adb`, `tui-unicode.ads`, `tui-unicode.adb`,
`tui-scrollbar_math.ads`, `tui-scrollbar_math.adb`, `tui-canvas_math.ads`, `tui-canvas_math.adb`,
`tui-chart_math.ads`, `tui-chart_math.adb`, `tui-gauge_math.ads`, `tui-gauge_math.adb`,
`tui-sparkline_math.ads`, `tui-sparkline_math.adb`), uses `obj/prove`, and needs no Alire `config/`
project. `gnatprove` is pinned to the `gnat15Packages` set because the default nixpkgs gnat16 set
has `gnatprove = null`; z3 and cvc5 supply the provers (alt-ergo is unfree in nixpkgs and omitted).

## Documentation

The public API reference is generated with GNATdoc and published to <https://izaac.github.io/tui/>
by the Docs workflow (`.github/workflows/docs.yml`). Every push to `main` and manual dispatch on
`main` rebuilds and deploys the HTML to GitHub Pages; pull requests build the same output without
deploying. The repository's Pages setting must use `build_type=workflow`.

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

The same script run also invokes `python3 tools/apply_gnatdoc_theme.py docs/api`, which copies
`docs/gnatdoc-theme.css` and `docs/gnatdoc-theme.js` into `docs/api` and injects a relative
stylesheet link, deferred script, and fixed top-right toggle button into every generated page. The
picker follows `prefers-color-scheme` by default and persists a manual light or dark choice in
`localStorage` under `gnatdoc-theme` (assets are linked with a `?v=2` query so CDN caches refresh on
theme changes); the CSS media query keeps pages readable without JavaScript. Unit pages load in the
GNATdoc content iframe, so the script also mirrors the parent page's `data-theme` and broadcasts
theme changes with `postMessage`; `body.content` carries the theme colours explicitly. Both
post-processors are idempotent and require `python3`. Their deterministic tests run with
`python3 tools/test_fix_gnatdoc_links.py` and `python3 tools/test_gnatdoc_theme.py` (also in the
Docs workflow).

Annotations are leading Markdown comments in the public `src/*.ads` specs: a short summary before
the declaration, `@param Name Description` for every parameter, `@return Description` for function
results, plus `@field` for record components and discriminants and `@enum` for enumeration literals.
Keep lines within the 79-column style limit and leave contracts and behaviour untouched.

## Benchmarks

`just bench` builds the library and the nested `benchmarks/` crate in release mode, then runs
`benchmarks/run.py`. The Ada harness in `benchmarks/src/tui_bench.adb` warms up each case and
reports the best of three runs for buffer diff, string and span writes, canvas line and glyph paths,
ANSI SGR formatting, and the `Tui.Testing` render, text and SVG pipelines. `run.py` appends the
child process peak RSS and wall time rows to the report, normalized to MiB. On macOS `ru_maxrss` is
used directly (bytes); on Linux `RUSAGE_CHILDREN` `ru_maxrss` inherits the Python parent's RSS at
fork time, so `run.py` samples the child's `VmHWM` high-water mark from `/proc/<pid>/status`
instead. That makes the RSS row comparable across CI runners and reflects the benchmark process. It
also supports `--out FILE`.

Expected Linux output is about 3.2 MB peak RSS and 2.2 s wall time; macOS is about 3 MB and 1.1 s.
Massif shows the heap peaks at 625,784 bytes in `Buffer.Diff`'s two 80x24 buffers (66% of the peak);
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
