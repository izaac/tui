# TUI: an Ada terminal UI library inspired by ratatui

Status: draft v2 (post-review). Crate `tui`, Alire library, macOS + Linux.

## 1. Goal and non-goals

Goal: an idiomatic Ada 2022 library with ratatui's core model: immediate-mode rendering into a cell
buffer, diff-based terminal updates, composable widgets, and a constraint-based layout engine. Pure
Ada with a thin POSIX binding; no ncurses, no Rust, no runtime downloads.

Non-goals for the initial release (M0-M3): Windows support, mouse input, full Unicode grapheme
handling, async runtime. M4 adds display-width support: a compact pure range table in `Tui.Unicode`
covers combining marks, zero-width controls, East Asian wide/fullwidth and common emoji blocks, with
malformed bytes counted as width 1. Full grapheme segmentation and the complete unicode-width data
table stay out of scope unless noted.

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
- `TUI.Geometry`: Preelaborate, SPARK-proved `Coordinate`, `Rect`, `Margin`, `Right`, `Bottom`,
  `Area`, `Is_Empty`, `Bounds_Fit`, `Contains`, `Intersect`, `Inner` and `Outer`. `Intersect`
  returns a zero rect for disjoint, touching or empty inputs and is shared by `Buffer.Set_Style`,
  `Buffer.Clear_Area`, `Block.Inner` padding reuse and Table clipping.
- `TUI.Text`: `Span` (styled string, unbounded), `Line` (spans + alignment + style), `Text` (lines +
  alignment + style). User-facing strings are unbounded; only cells are bounded. Width uses
  `Tui.Unicode` display width for Spans, Lines (sum) and Text (max line); `Height` counts lines.
  `Patch_Style` and `Reset_Style` update the own style field of a Span, Line or Text, with style
  layering Text, Line, then Span at render time. `Push_Span` and `Push_Line` append, and
  `Empty_Text` is the zero-line constant. `Display_Width` aliases of `Width` are retained public
  compatibility helpers and covered by `Test_Text`.
- `TUI.Unicode`: Preelaborate, SPARK-proved pure package: `UTF8_Length`, `Decode_At`,
  `Code_Point_Width`, `Display_Width` and `Glyph_Width`. Valid UTF-8 decodes by range rules;
  malformed leads, truncated sequences, overlongs and surrogates count one width per byte. Width 0
  for combining marks, zero-width joiners/spaces, variation selectors and BOM; width 2 for CJK,
  Hangul, kana, fullwidth forms and common emoji blocks; width 1 otherwise. `Display_Width` has the
  length precondition `S'Length <= Natural'Last / 2` so the Natural sum is overflow-free for SPARK.
- `TUI.Wrap`: pure-function package over Text. `Wrap_Mode` is `None`, `Trim` or `No_Trim`.
  `Wrap_Line (Line, Max_Width, Mode)` and `Wrap_Text (Text, Max_Width, Mode)` wrap by display width
  while keeping base/combining clusters and wide glyphs whole. Tokens group consecutive spaces and
  words. Trim drops leading whitespace at every output line start and trailing whitespace at line
  ends, dropping a space run at a wrap point as one break; No_Trim preserves every space, filling
  the line and carrying an overflowing space run to the next line (a short word after wrapped spaces
  fills the remaining cells). Long words split at display-width boundaries; a glyph wider than
  Max_Width sits alone on its line rather than splitting. Empty lines yield one empty line,
  Max_Width 0 yields one empty line, None returns the line unchanged, and line style/alignment and
  span styles are preserved. The implementation flattens the line once, keeps units as byte slices
  into that buffer instead of per-glyph `Unbounded_String` records, and appends output span runs
  incrementally while preserving the same span boundaries and style merging. `Paragraph` still wraps
  its content per render and copies each rendered line to patch the base style; caching wrapped
  lines in widget state remains a later extension.
- `TUI.Buffer`: `Cell` (symbol as small bounded string, style, Skip flag), `Buffer` (rect + cells),
  `Diff` returning changed cells. Whole-cell equality (symbol + all style fields). `Set_String`
  stays ASCII byte-per-cell. `Set_Span` and `Set_Line` use Unicode display width: a wide glyph
  writes its symbol in the first cell and a blank `Skip=True` continuation in the second; a wide
  glyph that does not fit at the clip edge is not written. Combining marks attach to the previous
  written cell's symbol when they fit in 32 bytes, otherwise they are ignored; leading combining
  marks are ignored. `Set` repairs a wide glyph's partner cell on overwrite, including wide-to-wide
  shifts and direct overwrites. `Set_Line_Clipped` clips to a Rect and can skip leading display
  cells for horizontal scroll. `Diff` skips Skip cells in Current and forces emission of the cell
  after a Previous wide glyph so clearing cannot leave a ghost terminal column (ratatui #2685
  guard). `Resize` copies overlapping cells by global coordinates and then normalizes wide edges: a
  wide base at the new rightmost column is cleared, an orphan Skip cell (including a leftmost
  continuation with no base) becomes a blank cell, any remaining wide base inside has a Skip
  continuation, and new cells stay cleared. `Swap` exchanges two buffers' areas and owned cell
  arrays without copying, and `Terminal.Draw` uses it to retain the previous frame at zero cell-copy
  cost. `Create` and `Resize` leave new cells as the default empty-symbol cell
  (`Symbol = Null_Bounded_String`, `Default_Style`, `Skip False`); `Display_Symbol` maps an empty
  symbol to a single space for backends and Testing, and `Blank_Cell` is the explicit single-space
  cell used for frame clears. `Set_Style` patches an intersection area and `Clear_Area` resets one,
  both iterating only the proved `Tui.Geometry.Intersect` overlap. A richer Diff_Option
  (always-update, forced width) remains a documented later extension. Buffer is not SPARK-proved
  (Controlled heap ownership, `Bounded_String` cells and container diff); see `docs/development.md`
  Proofs for the concrete blockers and proved helper split.
- `TUI.Backends`: abstract tagged `Backend` interface: `Size`, `Draw`, `Flush`, `Clear`,
  `Clear_Region (Clear_Type)`, alternate-screen enter/leave, cursor hide/show, `Set_Cursor_Position`
  and `Get_Cursor_Position` (`Cursor_Position` record). `Clear_Type` mirrors ratatui `ClearType`:
  `All_Screen` (ratatui `All`, since `all` is reserved), `After_Cursor`, `Before_Cursor`,
  `Current_Line`, `Until_New_Line`. `TUI.Backends.ANSI`: pure-Ada escape-sequence backend over
  stdout with DEC erase sequences (`Clear_Region_Sequence` is pure and headless testable), CUP
  absolute moves, and a `Tracked_Cursor` field. `Get_Cursor_Position` returns the last
  backend-tracked set/clear position (origin after `Clear`); it never performs a blocking DSR
  terminal query and `Draw` does not update it. SGR and CUP encoding build into fixed stack buffers
  instead of `Unbounded_String`; `Draw` formats into a 4 KiB stack chunk, coalesces contiguous
  same-style cells into one cursor run, and emits `ESC[0m` plus style only when the style changes,
  so rendered glyph, style and cursor semantics match the per-cell stream without per-cell heap
  churn. Symbols containing control bytes break the run and force the next cell to reset and
  reposition like the per-cell stream.
- `TUI.Posix`: thin `Interfaces.C` binding (Interfaces.C is not generic; it declares C types
  directly). Per-OS source dirs contain BOTH spec and body of `TUI.Posix.Termios`, selected by GPR
  via Alire host OS. The exposed API is OS-neutral (opaque saved-state type). The OS delta is record
  layout, not just constants: Linux termios uses 32-bit tcflag_t and c_cc[32]; macOS uses 64-bit
  tcflag_t and c_cc[20]; winsize layouts differ too. Window_Size is a function of
  `Tui.Posix.Termios`, not a separate unit; its winsize record layout lives in the same per-OS
  spec+body. Raw mode sets flags explicitly (no reliance on cfmakeraw availability).
- `TUI.Terminal`: tagged `Terminal`, `Ada.Finalization.Limited_Controlled`. A default-initialized
  record has no backend and `Finalize` tolerates that. The only constructor
  `Create (B, Raw_Mode := True)` enters POSIX raw mode unless `Raw_Mode` is False (for headless
  tests and in-memory backends), assigns the backend, creates both buffers from `Backend.Size`, then
  enters the alternate screen and hides the cursor; `Initialize` is only the default field
  initialization. `Finalize` restores raw mode, shows the cursor and leaves the alternate screen and
  MUST NOT propagate exceptions (catch-all inside). Backend held via access-to- class-wide. Normal
  scope exit and exception unwinding both restore the terminal; abnormal termination (kill -9)
  cannot be covered, document that.
  `Draw (T : in out Terminal; Render : access procedure (F : in out Frame))` mirrors ratatui's
  `terminal.draw(|frame| ...)`. It calls `Resize` first: `Resize` queries `Backend.Size`, and when
  the area changed resizes both buffers, fills them blank, calls `Backend.Clear` and resets the
  cursor request. Draw fills the current buffer blank, skips the render callback for empty areas,
  diffs against the previous buffer, calls `Backend.Draw`, and swaps the buffers with
  `Tui.Buffer.Swap` so no cell array is copied; the recycled buffer is filled blank on the next
  frame. Empty areas are safe: Diff is empty, the render callback is skipped, the backend still
  flushes and the cursor hides when needed. Draw tracks cursor visibility: `Show_Cursor` is emitted
  only on a hidden-to-shown transition and `Hide_Cursor` only on a shown-to-hidden transition, while
  `Set_Cursor_Position` is applied at the clamped requested cell before `Flush`. `Finalize` still
  always calls `Show_Cursor` to restore the terminal. `Terminal` borrows its `Backend_Access`; the
  caller owns the backend lifetime and should use an `aliased` stack object or free the backend
  after the Terminal leaves scope. `Terminal.Set_Cursor_Position` stores a persistent request
  clamped to the current area (`Clear_Cursor_Position`, `Cursor_Position` and `Cursor_Position_Set`
  inspect or clear it); `Frame.Set_Cursor_Position` sets a request for one draw that overrides the
  persistent one. `Terminal.Clear` calls `Backend.Clear`, resets both buffers to blank cells and
  clears the cursor request. ANSI `Clear` emits `ESC[2J ESC[1;1H` and resets its tracked cursor to
  the origin.
- `TUI.Layout`: solver (`Tui.Layout`, Preelaborate pure, no heap; SPARK core proved): `Direction`
  (Horizontal, Vertical), `Flex` (Legacy, Start, End_Align, Center, Space_Between, Space_Around,
  Space_Evenly; maps to ratatui Flex, `End_Align` is ratatui `End` since `End` is an Ada reserved
  word), `Constraint_Kind` (Length, Percentage, Min, Max, Ratio, Fill), public `Constraint` record
  with constructors `Length`, `Percentage` (0..100 precondition), `Min`, `Max`, `Ratio`, `Fill`,
  `Constraint_Array`, `Rect_Array`, `Max_Constraints = 16`,
  `Split (Area, Constraints, Direction := Vertical, Spacing := 0, Flex_Mode := Legacy)`,
  `Spacers (...)` returning the `N + 1` gap rects (leading, between, trailing, indexed
  `1 .. N + 1`), and `Split_With_Spacers (...; Segments, Spacer_Rects)` mapping ratatui
  `split_with_spacers`. Result index `I` matches constraint `I` (bounds `1 .. N`); `N = 0` returns
  an empty segment array and one full-area spacer; `N > 16` raises `Constraint_Error`. Main-axis
  total `L` is width for Horizontal and height for Vertical; the perpendicular origin and extent
  stay full. `usable = max (0, L - Spacing*(N - 1))`. Relative targets use the full main axis `L`
  (ratatui area, not usable): Percentage = round half-up `L*percent / 100`, Ratio = round half-up
  `L*numerator / denominator`, capped at `L`; `Denom` is Positive so zero denominators are rejected
  by the type instead of ratatui's `den.max(1)`. Priority passes over usable: Min lower bounds
  (`Min >= cells`, declaration order, capped by remaining), then Length exact targets, then
  Percentage, then Ratio, then Max preferred targets; Max also caps its segment against absorbing
  leftover, and within a pass declaration order wins. Remaining space goes to the Fill group: Fill
  weights are `Value` (zero directly in the record is zero weight beside positive weights; an
  all-zero group splits equally), and for `Flex_Mode /= Legacy` Min constraints join the group with
  weight 1 after their reserved lower bound (approximation: combined Min+Fill weights do not
  renormalize around the Min floor as kasuari does). Group remainder cells go one each to the
  earliest positive-weight group members in declaration order; zero-weight Fill is skipped. Without
  a Fill group, `Legacy` leftover goes to the last declaration among the weakest preferred tier
  present (Min/Max target, then Ratio, Percentage, Length), skipping Max segments at their upper cap
  unless every segment is capped, then the last segment absorbs; other Flex modes place leftover:
  `Start` keeps it empty after the last segment with the first at the origin; `End_Align` shifts
  starts by leftover; `Center` shifts starts by floor (leftover / 2); `Space_Between` spreads
  leftover over `N - 1` extra gaps (base = leftover div (N - 1), earliest leftover mod (N - 1) gaps
  get +1; `N <= 1` acts like Start); `Space_Around` models 2N half-units (unit = leftover div 2N,
  rem = leftover mod 2N, half-gap `i` = unit + (i < rem); leading = half-gap 0, between segment `i`
  and `i + 1` = half-gaps `2i + 1` and `2i + 2` plus Spacing, trailing = half-gap `2N - 1`);
  `Space_Evenly` spreads leftover over `N + 1` gaps (base = leftover div (N + 1), earliest leftover
  mod (N + 1) gaps get +1; segment 1 starts after gap 0, later segments after size + Spacing + next
  gap). With leftover zero every Flex mode equals Start. Extra gaps add to Spacing; base starts
  begin at Area.X/Area.Y and advance by size + Spacing for every segment except the last, even when
  size is zero. Zero area or exhausted usable space yields zero-size rects with starts clamped to
  the main-axis end (nonnegative coordinates, inside Area). Margins use `Tui.Geometry.Margin` with
  `Inner`/`Outer` before `Split`; ratatui `Layout.margin` maps to `Inner` on the area. Remaining
  deviations from kasuari (deterministic integer priority passes instead of weighted constraint
  solving; equal-tier conflict and rounding tie-breaks; non-Legacy Min+Fill floor renormalization;
  Ratio multiple over-subscription and Fill zero-weight epsilon) are documented in `docs/parity.md`.
  Pure logic, SPARK core proved.
- `TUI.Widgets`: `Widget` interface, `Render (Self; Area; B : in out Buffer)` plus a class-wide
  `Draw` helper; widgets draw into a buffer area and perform no terminal IO. `Widget_State` tagged
  null-record base for caller-owned state and `StatefulWidget` interface with
  `Render (Self; Area; B : in out Buffer; State : in out Widget_State'Class)` plus a class-wide
  `Draw` overload: state is owned by the caller, passed in out, never stored in the widget (ratatui
  semantics; no generics needed, class-wide state dispatches fine). Widgets downcast with a tag test
  before touching concrete state and raise `Constraint_Error` with a clear message on a wrong state
  type before drawing. `Highlight_Spacing` (Always, When_Selected, Never) is shared by
  selection-gutter widgets. `Tui.Widgets.State` holds derived state types: `List_State` (selection
  with Has_Selection, zero-based index, offset, Set_Selected, Clear_Selection,
  Select_Next/Previous/First/Last using Natural'Last as the ratatui usize::MAX sentinel, Set_Offset,
  Reset), `Table_State` (optional row and column selections plus offset, a cell exists when both row
  and column are selected, row and column Select_Next/Previous/First/Last with the Natural'Last
  sentinel, Scroll_Down/Up/Right/Left_By saturation helpers, Reset) and `Scrollbar_State` (content
  length, position, viewport length, Prev/Next/First/Last, Scroll with Scroll_Direction).
  List_State, Table_State and Scrollbar_State are consumed by List, Table and Scrollbar. Landed
  children: `Tui.Widgets.Clear` (resets the buffer intersection), `Tui.Widgets.Block` (private
  record with `Make`/`Set_*` builders, `Border_Kind` None/Plain/Rounded/Double/Thick plus six dashed
  kinds, Quadrant_Inside/Outside and Custom with `Border_Set`/`Set_Border_Set`, directional 8-field
  `Tui.Symbols.Border_Set` constants including quadrant, one-eighth, proportional, full and empty
  sets, sides, styled top/bottom titles as `Tui.Text.Line` with per-side alignment
  (`Set_Top_Title_Align`/`Set_Bottom_Title_Align`, String and Line title setters, `Title_Style`
  patched under line and span styles, display-width alignment and clipped wide/combining glyphs),
  padding, styles, `Inner`, `Has_Border`, `Render`; border sides use directional glyphs and corners
  keep TL/TR/BL/BR order for degenerate areas) and `Tui.Widgets.Paragraph` (private record with
  `Make`/`Set_*` builders: Content, base Style, optional Block defaulting to
  `Block.Make (Kind => None)`, Wrap_Mode, alignment override, Scroll_Row/Scroll_Col. Render draws
  the block when it has a border, computes `Block.Inner (Area, block)`, clears the content area to
  blank cells patched with the base style (Block style, then Paragraph style, then Text style),
  wraps to content width, applies vertical scroll by skipping lines and horizontal scroll by
  shifting/clipping cells, aligns each line by display width, and draws via `Set_Line_Clipped`
  clipped to the content area. Alignment precedence: paragraph override, else non-Left `Line.Align`,
  else `Text.Align`. Empty text still clears the content area with the base style.
  `Tui.Widgets.Tabs` builds from `Title_Vectors` of Lines with zero-based selected index, clear
  selection, base and highlight styles (default reversed), divider (default vertical line),
  left/right padding (default space), optional Block, and one inner row of display-width clipped
  titles and dividers with highlight patched on selected cells. `Tui.Widgets.Gauge` clamps ratio to
  0..1 (NaN maps to 0), fills every inner row with rounded cell counts (or Unicode floor of total
  eighths split into full cells and one partial eighth block) using filled and empty glyphs (full
  block and light shade by default), gauge style over the bar, label style over base and gauge
  styles, optional Block, and a rounded-percent or custom label centered and clipped to the inner
  width on the middle inner row (`height / 2`). `Tui.Widgets.LineGauge` clamps ratio, draws a
  left-aligned width-3 padded percent (matching `{:3.0}%`) or custom label on the top inner row, one
  blank gap cell, then filled and unfilled symbols (heavy and light horizontal by default) with
  their styles and an optional Block. `Tui.Widgets.Sparkline` takes Optional_Value data (`No_Value`
  gaps), automatic or explicit max, floor scaled bar levels clamped 1..8 in a configurable bar set
  (zero max or zero value is the lowest bar), absent glyph/style, direction, style, optional Block,
  keeps the first min(count, width) values in both directions, and draws on the bottom inner row
  clipped to width. `Tui.Widgets.List` is both a `Widget` and a `StatefulWidget`: `ListItem` holds
  `Text` content plus an item style, `Item_Vectors` stores items, and builders cover items, base
  style, optional Block, Highlight_Style (default reversed), Highlight_Symbol (plain String, default
  empty), Repeat_Highlight_Symbol (default False), Highlight_Spacing (default When_Selected) and
  `List_Direction` (Top_To_Bottom, Bottom_To_Top). Render draws the optional block, clears the inner
  area with the base style (Block then List), clamps an out-of-range selection to the last item (an
  empty list clears selection and offset), computes visible item bounds by line height so the
  selected item scrolls into view and the offset becomes the first visible item index, renders
  multi-line items with item, Text, Line and Span style layering and alignment (centered or right
  aligned long lines truncate on the left), reserves a left gutter of the symbol display width
  according to Highlight_Spacing, draws the symbol on the first selected line or on every selected
  line when Repeat_Highlight_Symbol is True, patches highlight style over selected item rows
  including the gutter, and clips wide and combining glyphs to the content area. Stateless Render
  uses a fresh default List_State. An item taller than the content area is clipped to the content
  area instead of blanking the viewport. `Tui.Widgets.Table` is also both a `Widget` and a
  `StatefulWidget`: `Cell` holds `Tui.Text.Text` content, style and `Column_Span` (0 skips without
  consuming a column); `Row` holds cells, positive height, top and bottom margins, and style;
  `Cell_Vectors` and `Row_Vectors` store values; `Make_Cell`/`Make_Row` and `Make`/`Set_*`/`Add_Row`
  builders cover rows, optional header and footer, column widths (Layout constraints; empty means
  equal Fill (1) columns), column spacing (default 1), optional Block, base/header/footer styles,
  row/column/cell highlight styles, highlight symbol (String or styled Text), highlight spacing
  (default When_Selected) and Flex mode (default Start). Render draws the optional block, clears the
  inner area with the Block then Table base style, clamps out-of-range row and column selections
  (empty rows clear row selection and offset; zero columns clear column selection), computes column
  widths with `Tui.Layout.Split` over the column area after the selection gutter (equal-width
  fallback above `Max_Constraints`), splits header/rows/footer vertically with row margins, renders
  header and footer rows and the visible scrolled data rows with cell column spans, clips text to
  column width and row height with display-width alignment (centered or right aligned long lines
  truncate on the left), reserves the highlight symbol gutter per Highlight_Spacing and draws the
  symbol Text clipped to the gutter, patches row then column then cell highlight styles, and clips
  all drawing to the content area. A row taller than the rows area is clipped to the viewport; an
  empty area or empty inner leaves state untouched; stateless Render uses a fresh Table_State.
  Deliberate differences from ratatui (documented in docs/parity.md): column solving uses
  Tui.Layout.Split semantics, empty widths use equal Fill (1) instead of Length(max_width /
  column_count), and more than 16 constraints fall back to equal widths instead of raising.
  `Tui.Widgets.Scrollbar` is a stateful widget over `Scrollbar_State` with Vertical_Right,
  Vertical_Left, Horizontal_Bottom and Horizontal_Top orientations (plus Vertical/Horizontal
  constants), default double symbol sets, optional track/arrow symbols, per-part styles, builder
  `Make`/`Set_*`/`Clear_*` functions and proportional thumb/track math: thumb length is
  `viewport * track / content` clamped to 1..track (so all content visible fills the track) and
  position maps over the remaining track-minus-thumb travel using 64-bit-safe integer arithmetic; an
  empty area, zero content or an area too short for both arrows renders nothing (matching ratatui
  0.30.2's early return), disabled track symbols leave their cells untouched, begin/end arrows count
  as one cell each and custom symbols clip to one cell, and a wrong state type raises
  Constraint_Error before drawing. `Tui.Widgets.Chart` is a stateless Widget over Dataset_Vectors
  and Axis records supporting Scatter, Line, Bar and Area graph types, Braille/Dot/Block/Bar/
  HalfBlock/Quadrant markers, optional Block and base style, all eight legend positions and optional
  legend hiding, axis titles/labels with Left/Center/Right alignment, explicit or auto-derived
  bounds from finite data, non-zero range expansion for equal or reversed bounds, non-finite
  point/bound/fill-baseline filtering, and Canvas-backed rasterization clipped to the graph area.
  Chart cells are clamped per marker resolution so dot coordinates stay inside Canvas.Dot_Size (0 ..
  4096): Braille 2048x1024 cells, Quadrant 2048x2048, HalfBlock 4096x2048, and Block/Bar/Dot
  4096x4096; larger graph areas plot in the clamped top-left canvas instead of raising
  Constraint_Error. Both `Tui.Canvas` and `Tui.Chart_Math` use the one shared `Tui.Marker_Math`
  marker table; Chart maps its public `Marker` enum once before lookup. Chart reuses
  `Tui.Canvas_Clip` for Liang-Barsky clip parameters, rounding and normalized grid mapping, and
  `Tui.Canvas_Math.Line_State`/`Advance` for Bresenham stepping, with the redundant post-round grid
  clamps removed. Chart clears its inner area with the base style, styles labels/titles with
  Axis.Style (plain strings rather than styled Lines), and hides a legend that does not fit. Under
  -gnatVa, IEEE NaN/Infinity would fail validity checks before filtering, so Ada validity checks are
  suppressed only in the tiny `Finite` comparison, the `Float` storage builders (`Make_Dataset`,
  `Add_Point`, `Set_Fill_To_Y`, `Make_Axis`, `Set_Bounds`) and the two scanning/rasterizing helpers
  (`Resolve_Bounds`, `Render_Dataset`), each with a clear comment; no package-wide suppression
  remains.
- `TUI.Symbols`: Preelaborate pure constants: `UTF8` helper, fixed 3-byte `Glyph` (`Glyph_Of`,
  `Img`), 8-field directional border sets (Plain, Rounded, Double, Thick, six dashed sets,
  Quadrant_Inside, Quadrant_Outside, One_Eighth_Wide/Tall, Proportional_Wide/Tall, Full, Empty),
  line sets (Normal, Rounded, Double, Thick, six dashed sets), named block glyph constants, bar sets
  (Full, Half lower block, Empty, Eighth, Nine_Levels, Three_Levels), and scrollbar sets (Vertical,
  Horizontal, Double_Vertical, Double_Horizontal). Dashed line sets and all named block glyph
  constants are reserved public ratatui-parity surface even when widgets do not reference them, and
  `Test_Symbols` covers every value. `Tui.Canvas` provides the marker raster (Braille, Block, Bar,
  Dot, HalfBlock, Quadrant), clipped Bresenham lines, rectangle and circle outlines/fills, and
  bounds-safe cell glyphs.
- `TUI.Math`, `TUI.Marker_Math`, `TUI.Canvas_Clip`, `TUI.Widgets.Render_Support`: shared internals.
  `Tui.Math` is proved saturating/upper-clamp arithmetic (`Add_Sat`, `Sub_Sat`, `Mul_Sat`,
  `Clamp_Natural`, `Clamp_Nonneg`, `Clamp_Coordinate`) used by List/Table/State and the drawing math
  helpers. `Tui.Marker_Math` is the proved canonical marker table and cell limits. `Tui.Canvas_Clip`
  holds the shared floating-point floor/round, Liang-Barsky clip parameters and normalized grid map
  (floats stay outside SPARK). `Tui.Widgets.Render_Support` holds the shared ratio clamp, percent
  formatter with optional zero-padding, alignment offset/skip helpers and single-cell glyph draw
  helpers used across gauge, line gauge, sparkline, chart, block, scrollbar, paragraph, table and
  list.
- `TUI.Input` (M3): key events from stdin escape sequences; allocation-free incremental decoder,
  headless-testable. `Modifier_Kind` (Ctrl, Alt, Shift) with packed `Modifier_Set`, `Key_Code`
  (Char, Enter, Tab, Back_Tab, Backspace, Esc, arrows, Home, End_Key, Page_Up/Down, Insert, Delete,
  F1..F12; `End_Key` maps to ratatui `End`), `Key_Kind` (Press, Repeated, Release; `Repeated` maps
  to ratatui `Repeat`), and `Key_Event` (Code, Wide_Wide_Character code point, Modifiers, Kind).
  Private `Decoder` with bounded 32-byte buffer, `Feed` one byte at a time (at most one key per
  byte), `Flush` (emits a pending lone Esc and drops partial sequences), `Reset` and `Is_Idle`.
  Decodes printable ASCII, validated UTF-8 (overlong, surrogate and out-of-range forms dropped;
  malformed continuation drops the sequence and reprocesses the byte), C0 controls (CR/LF Enter,
  Tab, BS/DEL Backspace, Ctrl-A..Z as lowercase Char plus Ctrl), CSI/SS3 arrows/Home/End,
  `1~/4~/7~/8~`, Insert/Delete/PageUp/PageDown tildes (`2~/3~/5~/6~`), `ESC[Z` Back_Tab plus Shift,
  F1-F4 from SS3 `OP..S`, `11~..14~` and `1;mP..S`, F5-F12 from `15/17..21/23/24~`, xterm modifier
  params 2..8 (Shift/Alt/Ctrl bits), and ESC-prefixed Alt keys including UTF-8. Emits Press only;
  SGR and X10 mouse, bracketed paste and unknown/private CSI sequences are ignored without emitting
  garbage; lone Esc requires the caller to call Flush when input is idle (no wall-clock state in the
  decoder).

## 4. Key idioms

- Tagged types + class-wide dispatch for Backend and Widget; no globals.
- Controlled types for RAII terminal restore; exceptions for IO errors, contracts
  (Pre/Post/Predicate) for logic errors.
- Cells use small bounded strings (grapheme-sized bound, e.g. 32 bytes); Text/Span use unbounded
  strings. No heap per cell.
- SPARK subset on the proved pure cores (Geometry, Style, Layout solver, Unicode width, shared
  arithmetic and drawing math helpers), proved with gnatprove (Fenestra's prove.gpr is the
  template); Buffer diff, the Canvas owner and widget wrappers stay plain Ada 2022.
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
- Manual smoke example: `examples/hello` (the only example crate); layout and list behavior is
  covered by the headless unit and golden tests.

## 7. Milestones

- M0: scaffold (done), fix manifest placeholders, nested tests crate, CI green, README, AGENTS.md +
  Ada skill.
- M1: Style/Text/Cell/Buffer + diff, ANSI backend, Posix raw mode (both OS), Terminal controlled
  lifecycle. Examples: hello box, then the ping monitor (chosen test vehicle: spawn system ping,
  parse latency, live chart + stats table; quit key arrives with Input at M3).
- M2: Layout solver (semantics pinned + golden tests), Block, Paragraph (done).
- M3: List/Table + caller-owned state, Input keys, Symbols, Scrollbar, Chart and Canvas markers
  (List, Table, Scrollbar, Chart and all state types landed).
- M4: SPARK proofs (Geometry, Style, Layout, Unicode width, shared arithmetic/marker math and
  drawing arithmetic helpers landed; Buffer and the Canvas owner remain), display-width support
  (compact range table in `Tui.Unicode`, full unicode-width table deferred), docs polish.

## 8. Risks

- GNAT 16 is new; pin toolchain in CI. We control our own crate.
- termios layout delta handled by per-OS spec+body; CI on both OSes.
- Layout tie-break semantics are the classic bug source; golden tests first.
- Unicode width uses a compact range table in `Tui.Unicode`; full unicode-width data and grapheme
  segmentation remain documented limitations.
