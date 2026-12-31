# TUI: an Ada terminal UI library inspired by ratatui

Status: draft v2 (post-review). Crate `tui`, Alire library, macOS + Linux.

## 1. Goal and non-goals

Goal: an idiomatic Ada 2022 library with ratatui's core model: immediate-mode rendering into a cell
buffer, diff-based terminal updates, composable widgets, and a constraint-based layout engine. Pure
Ada with a thin POSIX binding; no ncurses, no Rust, no runtime downloads.

Non-goals for the initial release (M0-M3): Windows support, mouse input, full Unicode grapheme/width
handling (ASCII plus single-codepoint UTF-8 first, documented), async runtime. M4 adds display-width
support (unicode-width compatible table); grapheme segmentation stays out of scope unless noted.

## 2. Prior art (verified)

Fenestra (github.com/Encephalon-Systems/fenestra, MIT, verified by direct repo fetch): pure Ada 2022
ratatui-style library. SPARK-proved Geometry, Width, UTF8, Input. Display-width table generated from
the unicode-width crate (0.2.3), cell-for-cell compatible with ratatui. Linux-only termios. Study
its structure and reuse ideas with attribution; our crate adds macOS support and a fuller
widget/layout set. ncursesada remains the low-level ncurses option we deliberately do not use.

## 3. Architecture (package tree)

- `TUI` (root): `Preelaborate` (constants only). Preelaborate children require a Preelaborate
  parent; a Pure root would instead forbid the impure children we need. Impure children (Text,
  Buffer, Terminal, Posix) stay plain. Actual Ada casing is `Tui` (Mixed_Case pin treats the acronym
  as a word); child units are Tui.Style, Tui.Buffer, and so on.
- `TUI.Style`: `Color` (Reset, named 16, Indexed 256, RGB). Style fields are optional, modeled as
  discriminated records (`Optional_Color`, etc.) so "unset/inherit" is distinct from an explicit
  `Reset`, matching ratatui's Option<Color> semantics. `Modifier` flags with explicit set bits.
  `Underline_Color` included. `Patch` is field-wise: set fields overwrite, unset fields inherit,
  modifiers OR together. `With_Modifier` and `Remove_Modifier` add or clear a flag on a modifier set
  or a style; `Reset_Style` returns `Default_Style` (clears everything, distinct from an explicit
  Reset color). Rules documented and tested.
- `TUI.Text`: `Span` (styled string, unbounded), `Line` (spans + alignment), `Text` (lines).
  User-facing strings are unbounded; only cells are bounded.
- `TUI.Buffer`: `Cell` (symbol as small bounded string, style, Skip flag), `Buffer` (rect + cells),
  `Diff` returning changed cells. Whole-cell equality (symbol + all style fields). `Set_String`
  stays ASCII byte-per-cell; `Set_Span` and `Set_Line` decode UTF-8 one codepoint per cell and clip
  at the right edge. `Set_Style` patches an intersection area; `Clear_Area` resets one. M1 keeps a
  boolean Skip; a richer Diff_Option (always-update, forced width) is a documented later extension.
  Guard against the multi-column-symbol diff skip bug (ratatui #2685) when width lands. SPARK
  candidate.
- `TUI.Backends`: abstract tagged `Backend` interface: `Size`, `Draw`, `Flush`, `Clear`, cursor ops.
  `TUI.Backends.ANSI`: pure-Ada escape-sequence backend over stdout.
- `TUI.Posix`: thin `Interfaces.C` binding (Interfaces.C is not generic; it declares C types
  directly). Per-OS source dirs contain BOTH spec and body of `TUI.Posix.Termios`, selected by GPR
  via Alire host OS. The exposed API is OS-neutral (opaque saved-state type). The OS delta is record
  layout, not just constants: Linux termios uses 32-bit tcflag_t and c_cc[32]; macOS uses 64-bit
  tcflag_t and c_cc[20]; winsize layouts differ too. Window_Size is a function of
  `Tui.Posix.Termios`, not a separate unit; its winsize record layout lives in the same per-OS
  spec+body. Raw mode sets flags explicitly (no reliance on cfmakeraw availability).
- `TUI.Terminal`: tagged `Terminal`, `Ada.Finalization.Limited_Controlled`. Initialize enters raw
  mode + alternate screen; Finalize restores and MUST NOT propagate exceptions (catch-all inside).
  Backend held via access-to- class-wide (or a generic Terminal over Backend_Type; decide at M1).
  Normal scope exit and exception unwinding both restore the terminal; abnormal termination (kill
  -9) cannot be covered, document that.
  `Draw (T : in out Terminal; Render : access procedure (F : in out Frame))` mirrors ratatui's
  `terminal.draw(|frame| ...)`.
- `TUI.Layout`: solver (`Tui.Layout`, Preelaborate pure, no heap; SPARK candidate): `Direction`
  (Horizontal, Vertical), `Flex` (Legacy, Start, End_Align, Center, Space_Between, Space_Around,
  Space_Evenly; maps to ratatui Flex, `End_Align` is ratatui `End` since `End` is an Ada reserved
  word), `Constraint_Kind` (Length, Percentage, Min, Max, Ratio, Fill), public `Constraint` record
  with constructors `Length`, `Percentage` (0..100 precondition), `Min`, `Max`, `Ratio`, `Fill`,
  `Constraint_Array`, `Rect_Array`, `Max_Constraints = 16`, and
  `Split (Area, Constraints, Direction := Vertical, Spacing := 0, Flex_Mode := Legacy)`. Result
  index `I` matches constraint `I` (bounds `1 .. N`); `N = 0` returns an empty array; `N > 16`
  raises `Constraint_Error`. Main-axis total `L` is width for Horizontal and height for Vertical;
  the perpendicular origin and extent stay full. `usable = max (0, L - Spacing*(N - 1))`. Initial
  sizes from usable: Length = cells, Percentage = floor (usable*percent / 100), Ratio = floor
  (usable*numerator / denominator), Min = cells, Max = cells, Fill = 0. A left-to-right pass
  allocates min (desired, remaining usable), so later constraints get zero once exhausted. If
  remaining > 0 and Fill constraints exist, each Fill gets floor (remaining*weight / total_weight),
  then leftover cells go one each to the earliest Fill constraints in declaration order, leaving
  zero leftover. Without Fill the unallocated remaining is the leftover. Flex places leftover:
  `Legacy` (default, exact B1) appends it to the last segment; `Start` keeps it empty after the last
  segment with the first segment at the origin; `End_Align` shifts all starts right/down by
  leftover; `Center` shifts starts by floor (leftover / 2); `Space_Between` spreads leftover over
  `N - 1` extra gaps (base = leftover div (N - 1), earliest leftover mod (N - 1) gaps get +1;
  `N <= 1` acts like Start); `Space_Around` models 2N half-units (unit = leftover div 2N, rem =
  leftover mod 2N, half-gap `i` = unit + (i < rem); leading = half-gap 0, between segment `i` and
  `i + 1` = half-gaps `2i + 1` and `2i + 2` plus Spacing, trailing = half-gap `2N - 1`);
  `Space_Evenly` spreads leftover over `N + 1` gaps (base = leftover div (N + 1), earliest leftover
  mod (N + 1) gaps get +1; segment 1 starts after gap 0, later segments after size + Spacing + next
  gap). With leftover zero every Flex mode equals Start. Extra gaps add to Spacing; base starts
  begin at Area.X/Area.Y and advance by size + Spacing for every segment except the last, even when
  size is zero. Zero area or exhausted usable space yields zero-size rects with starts clamped to
  the main-axis end (nonnegative coordinates, inside Area). Min and Max are still base size kinds,
  not bounds on other constraints; bounds interpolation, priorities, Ratio edge-case parity with
  kasuari, Margin helpers, and `areas`/`split_with_spacers` remain planned. Pure logic, SPARK
  candidate.
- `TUI.Widgets`: `Widget` interface, `Render (Self; Area; B : in out Buffer)` plus a class-wide
  `Draw` helper; widgets draw into a buffer area and perform no terminal IO. `Stateful_Widget`
  interface, `Render (W; Area; B : in out Buffer; State : in out Widget_State'Class)`: state is
  owned by the caller, passed in out, never stored in the widget (ratatui semantics; no generics
  needed, class-wide state dispatches fine). Landed children: `Tui.Widgets.Clear` (resets the buffer
  intersection) and `Tui.Widgets.Block` (private record with `Make`/`Set_*` builders,
  Plain/Rounded/Double/Thick borders, sides, top/bottom titles, padding, styles, `Inner`, `Render`).
  Remaining children: `Paragraph`, `List`, `Table`, `Gauge`, `Sparkline`, `Tabs`.
- `TUI.Symbols`: Preelaborate pure constants: `UTF8` helper, fixed 3-byte `Glyph` (`Glyph_Of`,
  `Img`), border sets (plain, rounded, double, thick), line sets (normal, rounded, double, thick),
  and bar sets (full, half, empty, eight-level, nine-level, three-level). Braille lives in
  `Tui.Canvas`.
- `TUI.Input` (M3): key events from stdin escape sequences; pure decoder, headless-testable
  (Fenestra proves this shape works).

## 4. Key idioms

- Tagged types + class-wide dispatch for Backend and Widget; no globals.
- Controlled types for RAII terminal restore; exceptions for IO errors, contracts
  (Pre/Post/Predicate) for logic errors.
- Cells use small bounded strings (grapheme-sized bound, e.g. 32 bytes); Text/Span use unbounded
  strings. No heap per cell.
- SPARK subset on Buffer diff and Layout solver, proved with gnatprove where practical (Fenestra's
  prove.gpr is the template); rest plain Ada 2022.
- Warnings clean: -gnatwa, GNAT style checks in validation profile.

## 5. Portability and toolchain

- Only OS surface: termios raw mode, winsize ioctl, stdout writes. Per-OS source dirs; everything
  else pure Ada. One documented C exception: src/posix/tui_ioctl.c, a non-variadic ioctl wrapper,
  because Ada imports cannot express variadic C and arm64 passes variadic args on the stack (binding
  ioctl directly smashed the caller frame on macOS arm64).
- Alire manifest: `[available.'case(os)']` linux + macos; no system externals (libc via
  Interfaces.C). Optional future dep: termicap.
- Toolchain (verified locally): nixpkgs alire 2.1.1, GNAT 16.2.0, gprbuild 25.0.0. Quirks: nix
  gprbuild banner reports "Pro 18.0w" so alr shows gprbuild 18.0.0 (harmless); nixpkgs gprconfig KB
  resolves the Ada runtime via `${PATH}/../nix-support/gprconfig-gnat-unwrapped`, which fails when
  gnatmake is found through the home-manager symlink farm. Fixed in nixos-config home/dev.nix:
  gprbuild is installed as a symlinkJoin wrapper that prepends the GNAT wrapper store bin to PATH
  inside the gpr tools. CI uses setup-alire with a pinned toolchain instead.
- CI: GitHub Actions matrix ubuntu-latest + macos-latest, alire-project/setup-alire, build + tests,
  optional gnatprove job.

## 6. Tests and licensing

- Library crate ships MIT OR Apache-2.0 with ZERO GPL dependencies.
- AUnit (GPL-3.0-or-later WITH GCC-exception-3.1) lives only in a nested `tests/` crate (standard
  Alire pattern), so the published root manifest never lists it. Exact `alr test` wiring for the
  nested crate verified at M0; CI runs root `alr build` then the tests crate explicitly.
- Unit tests: style patch rules, buffer diff goldens, layout solver goldens, paragraph wrap, ANSI
  encoding, key decoder. Pure logic, headless CI.
- Manual smoke examples: hello box, layout demo, list demo.

## 7. Milestones

- M0: scaffold (done), fix manifest placeholders, nested tests crate, CI green, README, AGENTS.md +
  Ada skill.
- M1: Style/Text/Cell/Buffer + diff, ANSI backend, Posix raw mode (both OS), Terminal controlled
  lifecycle. Examples: hello box, then the ping monitor (chosen test vehicle: spawn system ping,
  parse latency, live chart + stats table; quit key arrives with Input at M3).
- M2: Layout solver (semantics pinned + golden tests), Block, Paragraph.
- M3: List/Table + caller-owned state, Input keys, Symbols.
- M4: SPARK proofs, display-width support (unicode-width-compatible table, Fenestra approach), docs
  polish.

## 8. Risks

- GNAT 16 is new; pin toolchain in CI. We control our own crate.
- termios layout delta handled by per-OS spec+body; CI on both OSes.
- Layout tie-break semantics are the classic bug source; golden tests first.
- Unicode width deferred to M4; documented limitation until then.
