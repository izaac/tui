--  Tui.Testing: headless rendering and agent-readable snapshots.
--  Render runs a Draw callback against an in-memory Buffer using the same
--  blank fill as Terminal.Draw, with no raw mode, no ANSI escapes, and no
--  POSIX calls. To_Text turns a Buffer into a deterministic UTF-8 line grid
--  and To_SVG into a standalone dark-theme SVG. Check_Snapshot compares
--  against golden files on disk; set UPDATE_SNAPSHOTS=1 to (re)generate
--  them.

with Tui.Buffer;
with Tui.Geometry;
with Tui.Terminal;

package Tui.Testing is

   --  Creates a Buffer for Area filled with single-space blank cells, runs
   --  Draw on a Frame pointing at it, and returns a copy of the result.
   --  @param Area Frame rectangle.
   --  @param Draw Callback drawing into the frame.
   --  @return Rendered buffer copy.
   function Render
     (Area : Tui.Geometry.Rect;
      Draw : access procedure (F : in out Tui.Terminal.Frame))
      return Tui.Buffer.Buffer;

   --  One LF-terminated line per row; trailing spaces are trimmed, empty
   --  cell symbols render as a single space, Skip continuation cells emit
   --  nothing (wide glyphs occupy two columns themselves), UTF-8 bytes pass.
   --  @param B Buffer to serialize.
   --  @return Plain-text line grid.
   function To_Text (B : Tui.Buffer.Buffer) return String;

   --  Standalone SVG using a fixed 10x20 monospace grid, default background
   --  #1e1e1e and default foreground #cccccc. Deterministic output.
   --  @param B Buffer to serialize.
   --  @return SVG document string.
   function To_SVG (B : Tui.Buffer.Buffer) return String;

   --  Raised when a snapshot comparison mismatches.
   Snapshot_Mismatch : exception;

   --  True when environment variable UPDATE_SNAPSHOTS is exactly "1".
   --  @return True when snapshots should be rewritten.
   function Updating return Boolean;

   --  With updating enabled, writes Actual to Path (creating parent
   --  directories). Otherwise compares raw bytes with the file at Path and
   --  prints a line diff before raising Snapshot_Mismatch on absence or
   --  mismatch. No newline translation is performed.
   --  @param Path Golden file path.
   --  @param Actual Serialized output to compare or write.
   --  @exception Snapshot_Mismatch Raised when the golden is absent or
   --     differs and updating is disabled.
   procedure Check_Snapshot (Path : String; Actual : String);

end Tui.Testing;
