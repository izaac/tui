# Ratatui feature parity tracker

Purpose: track how the Ada `tui` crate covers the feature surface of Rust's
ratatui, area by area, with the status of each feature in this repository and
the evidence behind it. This document is descriptive, not a design spec; see
`docs/design.md` for architecture and milestone definitions.

Baseline: ratatui 0.30.2 (latest stable on crates.io at time of writing;
verified via crates.io on 2026-12-30).
Sources: ratatui.rs, docs.rs/ratatui 0.30.2 (Terminal, Backend, Buffer, Cell,
Style, Color, Modifier, Text, Line, Span, Layout, Constraint, Flex, Margin,
Rect, Widget, StatefulWidget, Block, Paragraph, List, Table, Tabs, Gauge,
LineGauge, Sparkline, Chart, Canvas, Clear, Scrollbar, Wrap, symbols modules),
and the ratatui-org/ratatui README. Where a behavior could not be confirmed
from those sources it is marked "unverified" instead of guessed.

Note on input: ratatui does not include input handling. Event reading and key
decoding belong to the backend library (crossterm by default); ratatui only
draws and manages terminal state. Our built-in `Tui.Input` decoder is an
addition beyond ratatui, listed in its own section.

## Status legend

- Done: implemented in this repository and covered by tests at the stated
  milestone.
- Partial: implemented with a documented limitation relative to ratatui; the
  limitation is stated in the row and lifted once test evidence covers it.
- In progress: currently being implemented for the stated milestone.
- Planned: scheduled for a named milestone, not started.
- Deferred: recognized ratatui feature, intentionally postponed beyond v1 or
  to be evaluated later.
- Non-goal: explicitly out of scope for v1.

## Geometry

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Rect coordinates and bounds | Top-left origin, x right, y down, measurements in cells; right and bottom bounds are exclusive; area is width times height; empty when width or height is zero | Done | M1a | [test_geometry.adb](../tests/src/test_geometry.adb) (Test_Right_Bottom, Test_Contains_Edges, Test_Empty_Area) |
| Rect inner/outer with Margin | Rect::inner and Rect::outer apply horizontal and vertical Margin around an area | Planned | M2 | Layout work; tests to add with Layout |

## Style, Color, Modifier

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Optional colors (unset vs Reset) | Style fields are Option<Color>; unset inherits, Color::Reset is an explicit reset value | Done | M1a | [test_style.adb](../tests/src/test_style.adb) (Test_Patch_Unset_Inherits, Test_Patch_Explicit_Reset) |
| Color variants | Reset, 16 named colors (Black through White including Gray, DarkGray, Light variants), Indexed(u8), Rgb(u8, u8, u8) | Done | M1a | [tui-style.ads](../src/tui-style.ads); [test_style.adb](../tests/src/test_style.adb) (Named, Indexed and Rgb assertions) |
| Modifier flags | Bitflags: BOLD, DIM, ITALIC, UNDERLINED, SLOW_BLINK, RAPID_BLINK, REVERSED, HIDDEN, CROSSED_OUT | Partial | M1a | [tui-style.ads](../src/tui-style.ads); [test_style.adb](../tests/src/test_style.adb) (Test_Patch_Modifiers_Or). Limitation: single Modifier set only; no sub_modifier field |
| Patch semantics | Style::patch combines styles incrementally: set colors overwrite, unset colors inherit, modifiers combine | Done | M1a | [test_style.adb](../tests/src/test_style.adb) (all four patch tests) |
| Underline color | Separate underline_color field (underline-color feature, enabled by default) | Done | M1a | [tui-style.ads](../src/tui-style.ads); [test_style.adb](../tests/src/test_style.adb) (Test_Patch_Unset_Inherits, Test_Patch_Set_Overwrites) |
| Modifier removal | Style::remove_modifier and sub_modifier field can turn modifiers off | Deferred | later | design.md notes single modifier set; documented later extension |
| Style::reset and Stylize shorthand | Style::reset resets all properties; Stylize adds chainable shorthand methods | Deferred | later | Ergonomics only; not in v1 milestones |
| Serde serialization | Optional serde feature serializes Style, Color, Buffer, Cell | Deferred | later | Out of v1 scope |

## Text

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Span | Styled contiguous text unit with content and style | Done | M1a | [tui-text.ads](../src/tui-text.ads); [test_text.adb](../tests/src/test_text.adb) |
| Line | List of Spans with alignment | Done | M1a | [tui-text.ads](../src/tui-text.ads); [test_text.adb](../tests/src/test_text.adb) (Test_Width) |
| Text | One or more Lines with alignment | Done | M1a | [test_text.adb](../tests/src/test_text.adb) (Test_Lf_Split, Test_Trailing_Lf) |
| LF splitting rule | Text::from splits on newlines; trailing newline does not add an extra empty line | Done | M1a | [test_text.adb](../tests/src/test_text.adb) (Test_Lf_Split, Test_Trailing_Lf) |
| Alignment type | Left, Center, Right | Done | M1a | [tui-text.ads](../src/tui-text.ads) |
| Width measurement | ratatui measures Unicode display width | Partial | M1a, upgraded M4 | [test_text.adb](../tests/src/test_text.adb) (Test_Width). Limitation: char count only at M1; Unicode display width planned M4 |
| Line and Text style fields and helpers | Line and Text carry style; patch_style, reset_style, push_line, push_span, width, height | Planned | M2 | Needed by Paragraph and widgets |
| Unicode display width | unicode-width compatible table for wide and combining characters | Planned | M4 | design.md section 7; Fenestra approach |
| Wrap modes | Wrap { trim: bool } word wrapping, with trimming of leading whitespace when enabled | Planned | M2 | Paragraph work; golden tests |
| Scroll offset | Paragraph::scroll offsets rendered text vertically and horizontally | Planned | M2 | Paragraph work; golden tests |
| Styled graphemes iterator | Line::styled_graphemes and Span::styled_graphemes | Deferred | after M4 | Depends on Unicode width work |

## Buffer and Cell

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Cell fields | Symbol (grapheme), fg, bg, underline_color, modifier, diff option; Skip is CellDiffOption::Skip (skip field deprecated in 0.30.1) | Partial | M1a | [tui-buffer.ads](../src/tui-buffer.ads); [test_buffer.adb](../tests/src/test_buffer.adb) (Test_Diff_Skip). Limitation: Skip is a boolean, not full CellDiffOption |
| Whole-cell equality and diff | Diff emits cells that differ in symbol or style; Skip cells are never emitted | Done | M1a | [test_buffer.adb](../tests/src/test_buffer.adb) (Test_Diff_Changed_Only, Test_Diff_Identical_Empty, Test_Diff_Style_Only, Test_Diff_Skip, Test_Diff_Empty_Area) |
| Buffer area and cell access | Buffer has area and content; empty buffer, cell get/set | Done | M1a | [test_buffer.adb](../tests/src/test_buffer.adb) (all diff and resize tests) |
| Set_String clipping | set_string writes at (x, y), clipping at the right edge | Partial | M1a | [test_buffer.adb](../tests/src/test_buffer.adb) (Test_Set_String_Clip, Test_Set_String_Right_Edge). Limitation: ASCII, one char per cell |
| Resize overlap | Resize keeps overlapping cells by global coordinates and clears new cells | Done | M1a | [test_buffer.adb](../tests/src/test_buffer.adb) (Test_Resize_Overlap, Test_Resize_Shrink, Test_Resize_Shifted_Origin) |
| Fill | Buffer::filled initializes every cell from a Cell | Done | M1a | [tui-buffer.ads](../src/tui-buffer.ads) (Fill); [test_buffer.adb](../tests/src/test_buffer.adb) (new-cell clearing in resize tests) |
| Buffer reset | Buffer::reset returns all cells to the empty cell | Done | M1b | [tui-buffer.ads](../src/tui-buffer.ads) (Reset); [tui-terminal.adb](../src/tui-terminal.adb) (double-buffer swap) |
| Set_Stringn, set_line, set_span | Width-bounded string write and styled Line/Span writes | Planned | M2 | Needed by Paragraph and widgets |
| Set_style over an area | Buffer::set_style patches the style of every cell in a Rect | Planned | M2 | Needed by Block and Paragraph |
| Buffer merge | Buffer::merge copies another buffer into this one | Deferred | later | Not needed for fullscreen v1 |
| Richer diff options | CellDiffOption::AlwaysUpdate and ForcedWidth; multi-column symbol diff guard (ratatui #2685) | Deferred | M4 evaluation | design.md section 3; lands with display width |

## Terminal

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Controlled lifecycle | ratatui init/restore (and run) enter raw mode and alternate screen and restore on exit and panic; Terminal itself does not change modes | Done | M1b | [tui-terminal.ads](../src/tui-terminal.ads), [tui-terminal.adb](../src/tui-terminal.adb); [examples/hello/](../examples/hello/); pty harness [tests/interactive/src/pty_driver.adb](../tests/interactive/src/pty_driver.adb) (alt screen enter/leave, cursor hide/show, exit 0) and [docs/redgreen/](redgreen/README.md) (red/green library logs) |
| Double-buffered render pipeline | Current and previous buffers; flush diffs, swaps buffers, resets next buffer, flushes backend | Done | M1b | [tui-terminal.adb](../src/tui-terminal.adb); [tui-backends-ansi.adb](../src/tui-backends-ansi.adb) |
| Draw and Frame | Terminal::draw takes a closure receiving Frame with area and render_widget | Done | M1b | [tui-terminal.ads](../src/tui-terminal.ads); [examples/hello/](../examples/hello/) |
| Cursor show/hide | Backend cursor hide/show applied after flush | Done | M1b | [tui-backends-ansi.adb](../src/tui-backends-ansi.adb); [test_ansi.adb](../tests/src/test_ansi.adb); pty harness [tests/interactive/src/pty_driver.adb](../tests/interactive/src/pty_driver.adb) captures ESC[?25l and ESC[?25h, with red/green logs in [docs/redgreen/](redgreen/README.md) |
| Cursor get/set position | Backend cursor move and query; Frame cursor request applied after flush | Planned | M2 | ANSI Move_To exists; get/set position ops to add |
| Resize and autoresize | draw checks backend size and clears or resets buffers on change | Planned | M2 | Follows Layout |
| clear | Terminal::clear clears the screen and resets buffers | Planned | M3 | Widgets popup support |
| Viewport modes | Viewport::Fullscreen, Inline, Fixed with TerminalOptions; inline and fixed may have non-zero origin | Deferred | later | Fullscreen only in v1; evaluate later |
| insert_before | Prints lines above an inline viewport | Deferred | later | Depends on inline viewport evaluation |
| try_draw, CompletedFrame, manual get_frame/flush/swap path | Lower-level rendering and test hooks | Deferred | later | Not required for v1 |
| init/restore/run helper functions | Top-level convenience functions with panic hook | Deferred | later | Controlled Terminal Finalize covers restore in v1 |

## Backend

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Backend trait operations | draw cells, hide/show cursor, get/set cursor position, clear, clear_region, size, window_size, flush, scroll regions, append_lines | Partial | M1b | [tui-backends.ads](../src/tui-backends.ads), [tui-backends-ansi.adb](../src/tui-backends-ansi.adb). Implemented: Size, Draw, Flush, Clear, alt screen enter/leave, cursor hide/show. Missing: get/set cursor position, clear_region, window_size, scroll regions, append_lines |
| Cursor position get/set | Backend cursor position query and absolute move | Planned | M2 | Missing from Backend trait; CUP formatting already tested |
| ANSI escape encoding | SGR for colors and modifiers, CUP cursor moves, alternate screen, cursor show/hide | Done | M1b | [tui-backends-ansi.adb](../src/tui-backends-ansi.adb); [test_ansi.adb](../tests/src/test_ansi.adb) (Default_Style_SGR, Named_Colors_SGR, Indexed_Colors_SGR, Rgb_Colors_SGR, Modifiers_SGR, Unset_Vs_Reset_SGR, Underline_Color_SGR, CUP_Format, Move_To) |
| Pure Ada POSIX layer | ratatui delegates to crossterm or other backend crates | Done | M1b | [tui-posix.ads](../src/tui-posix.ads); [src/posix/linux/](../src/posix/linux/), [src/posix/macos/](../src/posix/macos/) (termios, winsize, byte read); design.md section 3 |
| clear_region and ClearType | ClearType variants (All and partial region clears) | Planned | M3 | Follows Terminal::clear; missing from Backend trait |
| Window size in pixels | Backend::window_size returns cells and pixel size | Deferred | later | Not needed for cell layout |
| Scroll regions and append_lines | Backend scroll_region_up/down and append_lines behind scrolling-regions feature | Deferred | later | Tied to inline viewport evaluation |
| Other backends | crossterm, termion, termwiz, termina, test backend | Non-goal | v1 | Our ANSI backend plus pure Ada POSIX instead; headless tests use buffers |

## Layout

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Direction | Vertical and horizontal splitting | Planned | M2 | Golden tests |
| Constraint variants | Length, Percentage, Min, Max, Ratio, Fill; priority order Min, Max, Length, Percentage, Ratio, Fill | Planned | M2 | Golden tests |
| Flex modes | Legacy, Start, End, Center, SpaceBetween, SpaceAround, SpaceEvenly distribute excess space | Planned | M2 | Golden tests |
| Margin and spacing | Margin (horizontal and vertical) around the area; spacing gap between segments | Planned | M2 | Golden tests |
| Split operations | split, areas, split_with_spacers, spacers | Planned | M2 | Golden tests |
| Solver semantics | Constraint-based solver (kasuari) with deterministic tie-breaking | Planned | M2 | Golden tests first per design.md section 8 |
| Layout caching | Thread-local LRU cache behind layout-cache feature (default on) | Deferred | later | Cache is an optimization only |

## Widgets

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Block borders and border types | Optional borders; BorderType Plain, Rounded, Double, Thick, dashed variants, QuadrantInside, QuadrantOutside; custom border set | Planned | M2 | Golden render tests |
| Block titles | title, title_top, title_bottom with position and alignment | Planned | M2 | Golden render tests |
| Block padding and inner area | Padding left/right/top/bottom; inner area excludes borders and padding | Planned | M2 | Golden render tests |
| Block styles | style, border_style, title_style; nested blocks | Planned | M2 | Golden render tests |
| Block border merging | merge_borders with MergeStrategy for collapsing adjacent borders | Deferred | later | Optional beyond v1 |
| Paragraph basics | Text content, style, block, alignment (left, center, right) | Planned | M2 | Golden render tests |
| Paragraph wrap | Wrap { trim } word wrapping | Planned | M2 | Golden render tests |
| Paragraph scroll | Scroll offset in rows and columns | Planned | M2 | Golden render tests |
| Paragraph line info | line_count and line_width behind unstable-rendered-line-info | Deferred | later | Unstable in ratatui |
| List | ListItem collection, highlight symbol and style, repeat highlight symbol, direction including bottom-to-top | Planned | M3 | Golden render tests |
| List state | Caller-owned ListState with selected index and scroll offset | Planned | M3 | Stateful render tests |
| Table | Rows and cells, column widths, header, footer, column spacing, row/column/cell highlight order | Planned | M3 | Golden render tests |
| Table state | Caller-owned TableState with offset, selected row, selected column and cell | Planned | M3 | Stateful render tests |
| Tabs | Titles as Lines, selected index, highlight style, divider, padding | Planned | M3 | Golden render tests |
| Gauge | percent or ratio, centered label, use_unicode, gauge style, block | Planned | M3 | Golden render tests |
| LineGauge | Single-line ratio bar, left label, line set, filled and unfilled symbols and styles | Planned | M3 | Golden render tests |
| Sparkline | Data values including absent values, max, bar set, direction, block, style | Planned | M2 | Golden render tests |
| Chart | Datasets, x and y axes with bounds and labels, GraphType Scatter/Line/Bar/Area, legend positions, markers | Partial | M2 | Braille line plotting through Tui.Canvas (tests/src/test_canvas.adb); datasets, axes, labels, legend Planned |
| Canvas | Shape drawing with Braille, Block, Dot, Bar and pixel markers | Partial | M2 | Braille marker raster and Bresenham lines (src/tui-canvas.ads/.adb, tests/src/test_canvas.adb); Block/Dot/Bar/pixel markers and shapes Planned |
| Clear | Resets an area so overlays can draw over existing content | Planned | M3 | Golden render tests |
| Scrollbar | Stateful orientation, symbols, thumb and track, ScrollbarState content_length and position | Deferred | later | Evaluate later after state pattern lands |

## Stateful widgets

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Widget trait | Widget::render(self, area, buffer) draws into a buffer area | Planned | M2 | Base trait per design.md section 3 |
| StatefulWidget trait | StatefulWidget::render(self, area, buffer, state); state lives with the caller and is passed in out | Planned | M3 | List and Table state tests |
| State types | ListState, TableState, ScrollbarState | Planned | M3 | List and Table at M3; Scrollbar deferred with Scrollbar row |
| WidgetRef and StatefulWidgetRef | Unstable reference and boxed widget rendering | Deferred | later | Unstable in ratatui |

## Symbols

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Border sets | PLAIN, ROUNDED, DOUBLE, THICK, quadrant and proportional variants, dashed variants, EMPTY, FULL | Planned | M3 | Golden render tests |
| Line sets | NORMAL, ROUNDED, THICK, DOUBLE plus individual segment constants | Planned | M3 | Golden render tests |
| Block and bar sets | FULL, EMPTY, HALF, NINE_LEVELS, THREE_LEVELS and eighth-level bars | Planned | M3 | Golden render tests |
| Braille and markers | Braille constants and Marker Dot, Block, Bar, Braille, plus pixel markers | Partial | M3, braille raster M2 | Braille glyph encoding in src/tui-canvas.adb and tests/src/test_canvas.adb; other marker sets Planned |
| Scrollbar symbol sets | VERTICAL, HORIZONTAL, DOUBLE_VERTICAL, DOUBLE_HORIZONTAL | Planned | M4 | Tied to deferred Scrollbar |
| Symbol merging | MergeStrategy for combining box drawing symbols in a cell | Deferred | later | Tied to border merging |

## Input and events (not part of ratatui)

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Key events | Not provided by ratatui; apps use crossterm event::read and KeyCode/KeyEventKind | Planned (our addition) | M3 | Tui.Input pure decoder with headless golden tests |
| Resize events | Delivered by backend library; ratatui does not redraw automatically and expects app to redraw | Deferred | later | Resize check at draw is the planned path |
| Mouse events | Provided by crossterm, not ratatui | Non-goal | v1 | design.md section 1 |
| Async runtime and event loop | Not provided by ratatui; application owns the loop | Non-goal | v1 | design.md section 1 |

## Platform and cross-cutting

| Feature | ratatui behavior | tui status | milestone | evidence/test |
| --- | --- | --- | --- | --- |
| Windows support | Supported through crossterm and backends | Non-goal | v1 | design.md section 1 (macOS and Linux only) |
| SPARK-provable cores | Not applicable in Rust | Planned (our addition) | M4 | gnatprove on Buffer diff and Layout solver |
| Built-in key input decoder | Not in ratatui | Planned (our addition) | M3 | Headless golden tests |
| Pure Ada per-OS POSIX | Uses crossterm or other Rust backend crates | Done (our addition) | M1b | [tui-posix.ads](../src/tui-posix.ads); [src/posix/linux/](../src/posix/linux/), [src/posix/macos/](../src/posix/macos/) |
| No ncurses, no Rust, no downloaded toolchains | n/a | Non-goal | v1 | Hard rule in AGENTS.md |

## Additions beyond ratatui

- SPARK-provable cores for Buffer diff and the Layout solver, with contracts on
  pure logic packages.
- Built-in `Tui.Input` key decoder instead of delegating input to crossterm.
- Pure Ada per-OS POSIX layer (termios raw mode, winsize, byte read) with no
  ncurses and no Rust.
- Controlled `Tui.Terminal` type whose Finalize restores the terminal even
  during exception unwinding.

## Update rule

Refresh this tracker at the end of every milestone (or whenever a feature
changes status). Every row marked Done must link the test file or test case
that proves it, and any new ratatui behavior adopted or deliberately skipped
must be added to the relevant table. A Partial row is promoted to Done only
when tests cover the full ratatui behavior and the stated limitation is
removed from the row (or the row is split and the remainder tracked
separately). When a Deferred item is evaluated, change its status to Planned,
Done, or Non-goal with a short reason. Baseline version is reviewed when
ratatui publishes a new stable release.
