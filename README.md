# tui

An Ada 2022 terminal user interface library inspired by Rust's ratatui.

Immediate mode rendering into a double-buffered cell grid that diffs each frame, so the terminal
only redraws what changed. Pure Ada with a thin POSIX binding: no ncurses, no Rust, no runtime
downloads. macOS and Linux. Composable widgets and constraint-based layout are being built toward
that model; see the roadmap below.

## Status

Early development. The core is in place and tested: geometry, styles, text, buffers with frame
diffing, an ANSI backend, raw terminal mode, and a controlled Terminal type that restores your shell
even when exceptions fly. Widgets and the layout solver are next. See
[docs/design.md](docs/design.md) for the architecture and [docs/parity.md](docs/parity.md) for a
feature-by-feature tracker against ratatui.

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
with Tui.Backends;
with Tui.Backends.ANSI;
with Tui.Buffer;
with Tui.Terminal;

procedure Demo is
   Backend : constant Tui.Backends.Backend_Access :=
     new Tui.Backends.ANSI.ANSI_Backend;
   Term    : Tui.Terminal.Terminal := Tui.Terminal.Create (Backend);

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

## What works today

- Cell buffers with whole-cell diffing and skip flags
- Styles: 16 named colors, 256 indexed, truecolor, modifiers, field-wise patch
- Spans, lines, and text with alignment
- ANSI backend, per-OS POSIX termios with layouts verified against glibc and the macOS SDK
- SPARK-proved Geometry and Style cores (61 checks, 0 unproved; run `just prove` on Linux)
- 30 headless tests, green on macOS and Linux; CI configured for both

## What is coming

- Layout solver: length, percentage, min, max, ratio, fill, flex modes
- Widgets: block, paragraph, list, table, tabs, gauge, sparkline, chart
- Key input decoding and symbol sets
- SPARK proofs for Layout, Buffer and Canvas cores, Unicode display width

## Requirements

- GNAT with Ada 2022 support (Alire can provide it)
- macOS or Linux

## License

MIT OR Apache-2.0. Pick whichever suits your project. See LICENSE-MIT and LICENSE-APACHE.
