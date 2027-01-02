# tui

<p align="center"><img src="docs/icon.png?v=2" alt="tui icon" width="128"></p>

An Ada 2022 terminal user interface library inspired by Rust's ratatui.

Immediate mode rendering into a double-buffered cell grid that diffs each frame, so the terminal
only redraws what changed. Pure Ada with a thin POSIX binding: no ncurses, no Rust, no runtime
downloads. macOS and Linux. Composable widgets and a constraint-based layout solver are implemented;
see the status and parity tracker below.

## Status

Early development. The core is in place and tested: geometry, styles, text with Unicode display
width, wrapping and style helpers, buffers with frame diffing and wide-glyph cells, an ANSI backend,
raw terminal mode, and a controlled Terminal type that restores your shell even when exceptions fly.
The widget interface (Clear, Block, Paragraph, Tabs, Gauge, LineGauge, Sparkline, List, Table,
Chart, Scrollbar), the stateful widget and state types (`Widget_State`, `StatefulWidget`,
`List_State`, `Table_State`, `Scrollbar_State`), Canvas markers and shapes, the constraint layout
solver with Flex modes, and SPARK proofs for the Geometry, Style, Layout, Unicode and drawing
arithmetic cores have landed. See [docs/design.md](docs/design.md) for the architecture and
[docs/parity.md](docs/parity.md) for a feature-by-feature tracker against ratatui. The generated API
reference is at <https://izaac.github.io/tui/>.

## Quick start

Install Alire from <https://alire.ada.dev> (or a package manager, for example brew install alire).
Alire can fetch a GNAT toolchain for you.

This crate is not in the Alire index yet. Clone it, then:

```text
alr build
alr test
```

Use it from your own crate with a local pin:

```text
alr with tui --use /path/to/tui
```

Once published to the index, that becomes plain alr with tui.

Run the hello example:

```text
cd examples/hello
alr run
```

Benchmarks and memory use: run `just bench` from the repository root (see
[docs/development.md](docs/development.md#benchmarks)).

## A taste of the API

```ada
with Tui.Backends.ANSI;
with Tui.Buffer;
with Tui.Terminal;

procedure Demo is
   Backend : aliased Tui.Backends.ANSI.ANSI_Backend;
   Term    : Tui.Terminal.Terminal :=
     Tui.Terminal.Create (Backend'Unchecked_Access);

   procedure Render (F : in out Tui.Terminal.Frame) is
   begin
      Tui.Buffer.Set_String (F.B.all, 2, 1, "Hello from Ada");
   end Render;
begin
   Term.Draw (Render'Access);
   delay 2.0;
end Demo;
```

Create takes care of raw mode, the alternate screen, and the cursor. When Term goes out of scope,
Finalize puts everything back. The hello example shows the full loop with size guards and a quit
key.

## CLI tools using tui

The library is developed against real command-line tools, each in its own repository:

- [tui-ping](https://github.com/izaac/tui-ping): live ping monitor with a braille line graph and
  running statistics, full-screen terminal lifecycle built on `Tui.Terminal`.
- [tui-du](https://github.com/izaac/tui-du): dust-style disk usage viewer that renders a sorted size
  tree with percent bars, built on `Tui.Buffer`, `Tui.Style` and the ANSI backend.
- [tui-top](https://github.com/izaac/tui-top): interactive process and system monitor built on
  `Tui.Buffer`, `Tui.Widgets`, `Tui.Input` and the ANSI backend.
- `examples/hello` in this repository: minimal full-screen demo of the Terminal loop.

Each tool pins the library at a tagged release and carries its own tests, parity tracker and visual
validation captures. Tell us about yours and we will list it here.

Shared terminal capture, GNATdoc, gate and test-only pty/fuzz support lives in the sibling
`tui-support` repository (pinned at signed tag `v0.1.3`, commit
`f1471131e8109ce74d516ffb589932c2bc0b499e`). This repository and the app repositories keep relative
symlinks under `tools/` into `../../tui-support/tools/` and symlink the shared test-only
`tests/interactive/src/` pty bridge/capture filter from `../../../../tui-support/`; the fuzz script
sources shared helpers from `../tui-support/fuzz/`. S3a shared files shipped in signed tag `v0.1.1`;
S3b shared tools and composite actions shipped in signed tag `v0.1.2`; S3c shipped in signed tag
`v0.1.3` with Nix-pinned C audit tools, hermetic smoke containers and native packaging (no
Ruby/fpm). Local development needs a `tui-support` checkout next to `tui`:

```text
git clone https://github.com/izaac/tui
git clone https://github.com/izaac/tui-support
git -C tui-support checkout v0.1.3
```

All Python helpers are stdlib-only and checked by `just py-check` (ruff, format, mypy strict,
bandit, unit and Hypothesis property tests). See `../tui-support/tools/README.md` for usage and
stats fields.

## What works today

- Cell buffers with whole-cell diffing, skip flags and wide-glyph/combining cell handling
- Styles: 16 named colors, 256 indexed, truecolor, modifiers, field-wise patch
- Spans, lines, and text with alignment, style fields/helpers and Unicode display width
- Word wrapping (`None`, `Trim`, `No_Trim`) and a `Paragraph` widget (block, alignment, wrap,
  scroll)
- Constraint layout solver (`Tui.Layout.Split`) with Length, Percentage, Min, Max, Ratio, Fill and
  all seven Flex modes
- Widget interface with `Clear`, `Block` (plain/rounded/double/thick/dashed/quadrant/custom borders,
  styled top/bottom titles with per-side alignment, padding, styles) and `Paragraph`
- Non-stateful widgets: `Tabs`, `Gauge`, `LineGauge`, `Sparkline` and `Chart` (Scatter/Line/Bar/
  Area datasets, axes, labels, titles, legends, blocks, markers and styles), each with a block,
  styles and display-width clipping
- Stateful widget support: `StatefulWidget` trait, caller-owned state types (`List_State` and
  `Table_State` for selection and scrolling, `Scrollbar_State` for scrollbars), the `List` widget
  with multi-line items, highlight symbols, repeat and direction, block, styles and scroll offset,
  the `Table` widget with cells, column spans, column constraints through Layout, header, footer,
  row height and margins, row/column/cell highlights, highlight symbols and scroll offset, and the
  `Scrollbar` widget with four orientations, symbol sets, optional arrows/track, styles and
  content-proportional thumb math that fills the track when all content is visible
- `Tui.Canvas` marker rasters (Braille, Block, Bar, Dot, HalfBlock, Quadrant) with clipped line,
  rectangle and circle shapes; `Tui.Symbols` border/line/bar/block/scrollbar symbol sets
- ANSI backend with SGR colors, CUP moves, clear/clear-region sequences and tracked cursor position;
  fixed-buffer SGR/CUP encoding and coalesced same-style cursor runs in `Draw`; per-OS POSIX termios
  with layouts verified against glibc and the macOS SDK
- Zero-copy double-buffered `Terminal` (`Buffer.Swap`), cursor visibility tracking with restore on
  Finalize, cursor position (persistent and per-frame, clamped), screen clear, automatic and
  explicit resize with zero-size safety
- Key input (`Tui.Input`): key event types and an allocation-free incremental UTF-8/escape decoder
  with headless tests
- SPARK-proved Geometry, Style, Layout, Unicode, shared saturating/marker math and drawing
  arithmetic cores (591 total rows: 467 proved checks plus 124 flow rows, 0 unproved, 0 justified,
  no pragma Assume; proved in CI by the Prove workflow and locally with `just prove` on Linux)
- Headless AUnit tests plus the pty integration harness, green on macOS and Linux

## Verification

CI runs on every push to `main` and pull request: AUnit and pty tests plus build and validation on
Linux and macOS, the Markdown format and lint gate, the SPARK proof job (`prove.yml`), and the C
shim security audit job (`c-audit.yml`). `just c-audit` runs the same shared C audit script
symlinked from `tui-support` locally (strict C11 compile, clang analyzer and clang-tidy, cppcheck,
flawfinder, GCC `-fanalyzer`, ASan+UBSan harnesses, Valgrind on Linux and CBMC bounded checks); CI
provisions the audit tools from the pinned nixpkgs revision. The Fuzz workflow runs all seven AFL++
harnesses in dumb mode on `main` pushes, pull requests, manual dispatch and weekly (`fuzz.yml`);
local Linux runs use coverage-guided QEMU mode, and `just fuzz` runs the seed smoke locally. The
Benchmarks workflow runs on `v*` tags and manual dispatch. See
[docs/development.md](docs/development.md#proofs) for the proof details and local commands,
[docs/development.md](docs/development.md#c-shim-security-audit) for the C audit scope, tool
versions, findings and limitations, and [tests/fuzz/README.md](tests/fuzz/README.md) for fuzzing.

## What is coming

- Remaining canvas markers (Sextant/Octant/Custom)
- SPARK proofs for Buffer and the Canvas owner
- Full Unicode width data table and grapheme segmentation beyond the compact range table

## Requirements

- GNAT with Ada 2022 support (Alire can provide it)
- macOS or Linux

## License

MIT OR Apache-2.0. Pick whichever suits your project. See LICENSE-MIT and LICENSE-APACHE.
