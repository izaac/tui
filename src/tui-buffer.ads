--  Buffer: the cell grid and frame diffing. Immediate mode renders into a
--  Buffer; Diff emits only changed cells so the backend writes minimally.
--  Whole-cell equality (symbol + full style). Cells marked Skip in Current
--  are never emitted; a Previous wide glyph forces the next cell to emit so
--  clearing it cannot leave a ghost column. Set_Span/Set_Line use Unicode
--  display width: wide glyphs occupy two cells (second Skip), combining
--  marks attach to the previous written cell. SPARK candidate (M4).

with Ada.Finalization;
with Ada.Strings.Bounded;
with Ada.Containers.Vectors;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;
use type Tui.Geometry.Rect;

package Tui.Buffer is

   --  One grapheme cluster per cell; 32 bytes covers common emoji sequences.
   package Symbol_Strings is new Ada.Strings.Bounded.Generic_Bounded_Length
     (Max => 32);
   subtype Symbol_String is Symbol_Strings.Bounded_String;

   type Cell is record
      Symbol : Symbol_String := Symbol_Strings.Null_Bounded_String;
      Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Skip   : Boolean := False;
   end record;

   type Buffer is new Ada.Finalization.Controlled with private;

   function Create (Area : Tui.Geometry.Rect) return Buffer;

   function Area (B : Buffer) return Tui.Geometry.Rect;

   --  Keeps overlapping content, clears new cells.
   procedure Resize (B : in out Buffer; Area : Tui.Geometry.Rect);

   function Get
     (B : Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate) return Cell with
      Pre => Tui.Geometry.Contains (Area (B), X, Y);

   --  Writes C at (X, Y). Wide glyphs (display width 2) own the next cell
   --  as a Skip continuation; a wide glyph that does not fit at the right
   --  edge is not written. Overwriting half of an existing wide glyph clears
   --  its partner cell so no stale Skip continuation remains.
   procedure Set
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      C : Cell) with
      Pre => Tui.Geometry.Contains (Area (B), X, Y);

   procedure Fill (B : in out Buffer; C : Cell);

   --  Writes S starting at (X, Y), one character per cell (M1 ASCII rule),
   --  clipping at the right edge. Out-of-bounds start is a contract error.
   procedure Set_String
     (B     : in out Buffer;
      X     : Tui.Geometry.Coordinate;
      Y     : Tui.Geometry.Coordinate;
      S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) with
      Pre => Tui.Geometry.Contains (Area (B), X, Y);

   --  Patches Style into every cell of B inside Area (intersection only),
   --  using Tui.Style.Patch so unset fields keep the cell's existing style.
   procedure Set_Style
     (B     : in out Buffer;
      Area  : Tui.Geometry.Rect;
      Style : Tui.Style.Style);

   --  Resets every cell of B inside Area (intersection only) to a blank
   --  single-space cell with Default_Style and Skip False.
   procedure Clear_Area (B : in out Buffer; Area : Tui.Geometry.Rect);

   --  Writes S.Content starting at (X, Y) with Unicode display width.
   --  Wide glyphs take two cells (second Skip=True with a blank symbol);
   --  a wide glyph that does not fit at the clip edge is not written.
   --  Combining marks attach to the previous written cell's symbol when
   --  they fit in 32 bytes, otherwise they are ignored; leading combining
   --  marks are ignored. Clips at the right edge and buffer bounds.
   procedure Set_Span
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      S : Tui.Text.Span);

   --  Writes L.Spans left to right at row Y starting at X, each span via
   --  Set_Span's Unicode rule, patching L.Style into span styles, stopping
   --  after Max_Width display cells or at the right edge. Alignment is not
   --  applied here (raw left-to-right).
   procedure Set_Line
     (B         : in out Buffer;
      X, Y      : Tui.Geometry.Coordinate;
      L         : Tui.Text.Line;
      Max_Width : Natural := Natural'Last);

   --  Set_Line clipped to Clip and optionally skipping the first Skip_Cells
   --  display cells of L (for horizontal scroll). Only rows inside Clip are
   --  written and only cells intersecting Clip are touched.
   procedure Set_Line_Clipped
     (B          : in out Buffer;
      X, Y       : Tui.Geometry.Coordinate;
      L          : Tui.Text.Line;
      Clip       : Tui.Geometry.Rect;
      Max_Width  : Natural := Natural'Last;
      Skip_Cells : Natural := 0);

   type Change is record
      X, Y  : Tui.Geometry.Coordinate;
      Value : Cell;
   end record;

   package Change_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Change);

   --  Emits cells of Current that differ from Previous and are not Skip.
   --  A non-Skip cell following a Previous wide glyph is emitted even if
   --  equal, so overwriting a wide glyph clears both terminal columns.
   function Diff (Previous, Current : Buffer) return Change_Vectors.Vector with
      Pre => Area (Previous) = Area (Current);

private

   type Cell_Array is
     array (Natural range <>, Natural range <>) of Cell;
   type Cell_Array_Access is access Cell_Array;

   type Buffer is new Ada.Finalization.Controlled with record
      Region : Tui.Geometry.Rect;
      Cells  : Cell_Array_Access := null;
   end record;

   overriding procedure Initialize (B : in out Buffer);
   overriding procedure Adjust (B : in out Buffer);
   overriding procedure Finalize (B : in out Buffer);

end Tui.Buffer;
