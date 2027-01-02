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
for tui/ping/du, the S3a shared pty bridge/capture filter and fuzz helpers shipped in signed tag
`v0.1.1`; S3b shared tools and composite actions shipped in signed tag `v0.1.2`; S3c shipped in
signed tag `v0.1.3` with Nix-pinned C audit tools, hermetic smoke containers and native packaging
(no Ruby/fpm)). Check the repositories out next to each other and pin `tui-support` at signed tag
`v0.1.3` (`f1471131e8109ce74d516ffb589932c2bc0b499e`):

    git clone https://github.com/izaac/tui
    git clone https://github.com/izaac/tui-ping
    git clone https://github.com/izaac/tui-du
    git clone https://github.com/izaac/tui-top
    git clone https://github.com/izaac/tui-support
    git -C tui-support checkout v0.1.3

## Daily commands

Inside either repo:

    just build       # alr build
    just validate    # -gnatwe, -gnato, -gnatVa, -gnata, -gnaty style checks (warnings are errors)
    just test        # AUnit plus pty integration (and orphan regression)
    just c-audit     # C shim security audit gate (analyzers, sanitizers, Valgrind, formal)
    just clean

tui only: `just hello` runs the example. tui-ping: `just run example.com`, `just nix-build`,
`just packages <version> amd64`; tui-du and tui-top carry their own build/test recipes for their CLI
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
  `sh tools/nix_pinned.sh aflplusplus -- sh tests/fuzz/run_fuzz.sh --seconds 30` for coverage-guided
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

or directly (the helper resolves the pinned nixpkgs revision from `tools/pins.sh`):

    sh tools/nix_pinned.sh gnat15Packages.gnatprove gnat15Packages.gnat \
      gnat15Packages.gprbuild z3 cvc5 -- \
      gnatprove -P prove.gpr --level=2 -j8 --timeout=5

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

The only C in tui is the fixed-argument POSIX shim `src/posix/tui_ioctl.c` and the test-only
`tests/interactive/src/pty_bridge.c` shared with tui-ping and tui-du (canonical copy in
`../tui-support/tests/interactive/src/`, symlinked here). `just c-audit` runs `tools/c_audit.sh`, a
symlink to the canonical runner in the sibling `../tui-support` checkout; CI calls the shared
`.github/actions/c-audit` composite action after checking out support and `tui` as siblings. The
action installs pinned Nix and provisions every audit tool from the pinned nixpkgs revision (no apt
packages). Gate steps, family findings (including the `tui_ioctl.h` fix and pty bridge fixes),
suppressions, tool versions and limits are canonical in
`../tui-support/docs/development.md#c-shim-security-audit`.

Repo-specific harnesses live here: `tests/c/test_tui_ioctl.c`, `tests/c/test_pty_bridge.py`,
`tests/c/formal/cbmc_tui_ioctl.c`, and `tests/c/formal/cbmc_pty_bridge.c`; Valgrind runs on Linux.
`examples/hello` and the README demo use an `aliased` stack `ANSI_Backend` with `'Unchecked_Access`
to avoid the 16-byte caller-owned allocation leak noted in the family limits.

## Documentation

The public API reference is generated with GNATdoc and published to <https://izaac.github.io/tui/>
by the Docs workflow (`.github/workflows/docs.yml`). The workflow checks out `izaac/tui-support` at
signed tag `v0.1.3` (`f1471131e8109ce74d516ffb589932c2bc0b499e`) as a sibling `tui-support`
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

`just py-check`, `just py-fmt` and `just py-test` invoke the shared `tools/py_check.sh` symlink into
`../tui-support`. The shared gate, strict config rules, pinned nixpkgs toolchain, security controls,
property-test conventions and workflow are canonical in
`../tui-support/docs/development.md#strict-python-gate`. `pyproject.toml` here keeps the same strict
config, per-file overrides and extended shared-tool file list; coverage includes this repository's
benchmarks (massif parser, bench properties, timeout test) and `tests/c/` pty bridge tests plus the
shared tools through the symlinks. `.github/workflows/python-audit.yml` checks out pinned support
and `tui` siblings and calls the shared `python-audit` composite action on `ubuntu-latest` with
`permissions: contents: read`, `persist-credentials: false`, and no secrets. The pty integration
drivers also run inside `alr test` on Darwin and Linux.

## Supply chain and workflow hardening

Canonical rules for SHA-pinned Actions, composite actions, least-privilege permissions,
credential-free checkouts, dependency review/Dependency Graph, pinned nixpkgs
(`tools/pins.sh`/`tools/nix_pinned.sh`), Markdown checks/downloads, container digest policy and
remaining limits live in
`../tui-support/docs/development.md#ci-composite-actions-and-container-pins`. Repo-specific deltas:

- Workflows: `ci.yml`, `python-audit.yml`, `c-audit.yml`, `prove.yml`, `fuzz.yml`, `benchmarks.yml`,
  `docs.yml`, and `dependency-review.yml`. All keep top-level `permissions: contents: read`;
  `benchmarks.yml` has job-level `contents: write` only on tag pushes or manual dispatch to attach
  `bench-report.md`, and `docs.yml` grants `pages: write` to the build job and `pages: write` plus
  `id-token: write` to the deploy job. All checkouts set `persist-credentials: false`; no workflow
  pushes persisted checkout credentials, and no `pull_request` workflow references secrets. tui has
  no APT or packaging workflows and no container images. Dependabot (`github-actions`, weekly
  grouped) and `dependency-review.yml` run without secrets; Dependency Graph and Dependabot security
  updates are enabled on all five repositories (including support), and `flake.lock` nixpkgs is
  unified to `cdaea047...` in `tui-ping`, `tui-du` and `tui-top` (tui and support have no flake; the
  tool pin lives in `tools/pins.sh`).
- The docs workflow pins `gnatdoc_bin=26.0.0` in the Alire install step. Markdown lint uses the
  shared `markdown-lint` composite action; local `just lint-md`/`just fmt-md` use the same
  `md_check.sh` with pinned nixpkgs packages when available. `just prove`, `just c-audit`, the
  shared `c-audit` action, and the Prove/Fuzz workflows use the pinned nixpkgs revision
  `cdaea047fcab9e534ffff5011e32872ec500665d` through `tools/nix_pinned.sh`, `tools/c_audit_nix.sh`
  or explicit pinned refs (same `-j8 --timeout=5` flags), never a floating registry ref; C audit CI
  tools are Nix-provisioned instead of apt packages.
- Version single source: `alire.toml` holds the library release version (`0.4.0`), mirrored in
  `src/tui.ads` and generated config. `test_tui.adb` checks the public `Tui.Version` constant
  against the expected release string. Downstream apps depend on `tui ~0.4.0` and pin the `v0.4.0`
  tag by commit SHA in workflows and flake lock.
