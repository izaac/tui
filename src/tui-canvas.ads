--  Canvas: a pure braille raster for line graphs. Each cell is a 2x4 dot
--  grid (Unicode U+2800..U+28FF), so a chart gets four sub-cell rows of
--  vertical resolution. Coordinates are dots: X in 0 .. 2*Cols-1, Y in
--  0 .. 4*Rows-1. No IO; headless-testable.

with Ada.Finalization;

package Tui.Canvas is

   --  Dot or cell dimension count (bounded for safe storage).
   type Dot_Size is range 0 .. 4096;

   --  Owned braille dot grid with deep copy.
   type Canvas is new Ada.Finalization.Controlled with private;

   --  Canvas of Rows rows and Cols columns of braille cells.
   --  @param Rows Cell row count.
   --  @param Cols Cell column count.
   --  @return Empty canvas.
   function Create (Rows, Cols : Dot_Size) return Canvas;

   --  Clears every dot in C.
   --  @param C Canvas to clear.
   procedure Clear (C : in out Canvas);

   --  Sets the dot at (X, Y).
   --  @param C Canvas to update.
   --  @param X Dot column.
   --  @param Y Dot row.
   procedure Set_Dot
     (C : in out Canvas;
      X : Dot_Size;
      Y : Dot_Size);

   --  True when the dot at (X, Y) is set.
   --  @param C Canvas to inspect.
   --  @param X Dot column.
   --  @param Y Dot row.
   --  @return True when the dot is set.
   function Is_Set
     (C : Canvas;
      X : Dot_Size;
      Y : Dot_Size) return Boolean;

   --  Strokes a line between two dots (Bresenham). Points outside the
   --  canvas are skipped, so segments clip simply.
   --  @param C Canvas to draw on.
   --  @param X0 Start dot column.
   --  @param Y0 Start dot row.
   --  @param X1 End dot column.
   --  @param Y1 End dot row.
   procedure Draw_Line
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer);

   --  One-cell glyph: the 3-byte UTF-8 encoding of the braille cell, or a
   --  single space when the mask is empty.
   --  @param C Canvas to read.
   --  @param Row Cell row.
   --  @param Col Cell column.
   --  @return Braille glyph or a space.
   function To_Cell
     (C   : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return String;

   --  Number of cell rows in C.
   --  @param C Canvas to inspect.
   --  @return Cell row count.
   function Rows_Of (C : Canvas) return Natural;

   --  Number of cell columns in C.
   --  @param C Canvas to inspect.
   --  @return Cell column count.
   function Cols_Of (C : Canvas) return Natural;

private

   type Cell_Array is array (Positive range <>) of Natural;
   type Cell_Array_Access is access Cell_Array;

   type Canvas is new Ada.Finalization.Controlled with record
      Row_Count : Natural := 0;
      Col_Count : Natural := 0;
      Cells     : Cell_Array_Access := null;
   end record;

   --  Prepares a default-initialized canvas.
   --  @param C Canvas being initialized.
   overriding procedure Initialize (C : in out Canvas);
   --  Deep-copies the owned cell array.
   --  @param C Canvas being adjusted.
   overriding procedure Adjust (C : in out Canvas);
   --  Frees the owned cell array.
   --  @param C Canvas being finalized.
   overriding procedure Finalize (C : in out Canvas);

end Tui.Canvas;