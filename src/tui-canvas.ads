--  Canvas: a pure braille raster for line graphs. Each cell is a 2x4 dot
--  grid (Unicode U+2800..U+28FF), so a chart gets four sub-cell rows of
--  vertical resolution. Coordinates are dots: X in 0 .. 2*Cols-1, Y in
--  0 .. 4*Rows-1. No IO; headless-testable.

with Ada.Finalization;

package Tui.Canvas is

   type Dot_Size is range 0 .. 4096;

   type Canvas is new Ada.Finalization.Controlled with private;

   function Create (Rows, Cols : Dot_Size) return Canvas;

   procedure Clear (C : in out Canvas);

   procedure Set_Dot
     (C : in out Canvas;
      X : Dot_Size;
      Y : Dot_Size);

   function Is_Set
     (C : Canvas;
      X : Dot_Size;
      Y : Dot_Size) return Boolean;

   --  Strokes a line between two dots (Bresenham). Points outside the
   --  canvas are skipped, so segments clip simply.
   procedure Draw_Line
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer);

   --  One-cell glyph: the 3-byte UTF-8 encoding of the braille cell, or a
   --  single space when the mask is empty.
   function To_Cell
     (C : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return String;

   function Rows_Of (C : Canvas) return Natural;

   function Cols_Of (C : Canvas) return Natural;

private

   type Cell_Array is array (Positive range <>) of Natural;
   type Cell_Array_Access is access Cell_Array;

   type Canvas is new Ada.Finalization.Controlled with record
      Row_Count : Natural := 0;
      Col_Count : Natural := 0;
      Cells     : Cell_Array_Access := null;
   end record;

   overriding procedure Initialize (C : in out Canvas);
   overriding procedure Adjust (C : in out Canvas);
   overriding procedure Finalize (C : in out Canvas);

end Tui.Canvas;