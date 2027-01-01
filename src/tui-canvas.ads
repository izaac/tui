--  Canvas: a pure marker raster for line graphs and shapes. Braille cells
--  are a 2x4 dot grid (Unicode U+2800..U+28FF); Block, Dot, Bar and
--  HalfBlock use 1x1 or 1x2 cells and Quadrant uses 2x2 cells, matching
--  ratatui markers where supported. Coordinates are dots: X in
--  0 .. Cols*Res_X-1, Y in 0 .. Rows*Res_Y-1. No IO; headless-testable.

with Ada.Finalization;

package Tui.Canvas is

   --  Dot or cell dimension count (bounded for safe storage).
   type Dot_Size is range 0 .. 4096;

   --  Marker glyph grid used per cell. Braille is 2x4 dots, Quadrant 2x2,
   --  HalfBlock 1x2 and Block, Bar, Dot 1x1. Matches ratatui Marker values
   --  supported here; Custom, Sextant and Octant are not implemented.
   --  @enum Braille Unicode Braille Patterns (2x4 dots per cell).
   --  @enum Block Full block glyph per painted cell.
   --  @enum Bar Lower half block glyph per painted cell.
   --  @enum Dot Bullet glyph per painted cell.
   --  @enum HalfBlock Upper/lower half blocks (1x2 pixels per cell).
   --  @enum Quadrant Quadrant block glyphs (2x2 dots per cell).
   type Marker is (Braille, Block, Bar, Dot, HalfBlock, Quadrant);

   --  Horizontal dots per cell for M.
   --  @param M Marker to measure.
   --  @return 1 or 2.
   function Resolution_X (M : Marker) return Positive;

   --  Vertical dots per cell for M.
   --  @param M Marker to measure.
   --  @return 1, 2 or 4.
   function Resolution_Y (M : Marker) return Positive;

   --  Owned marker raster with deep copy.
   type Canvas is new Ada.Finalization.Controlled with private;

   --  Canvas of Rows rows and Cols columns of braille cells.
   --  @param Rows Cell row count.
   --  @param Cols Cell column count.
   --  @return Empty braille canvas.
   function Create (Rows, Cols : Dot_Size) return Canvas;

   --  Canvas of Rows rows and Cols columns using Marker.
   --  @param Rows Cell row count.
   --  @param Cols Cell column count.
   --  @param M Marker grid to use.
   --  @return Empty canvas with marker M.
   function Create
     (Rows, Cols : Dot_Size;
      M          : Marker) return Canvas;

   --  Marker currently used by C.
   --  @param C Canvas to inspect.
   --  @return Current marker.
   function Marker_Of (C : Canvas) return Marker;

   --  Changes the marker of C and clears every dot. Cell dimensions stay
   --  the same, so the dot grid resolution changes with the marker.
   --  @param C Canvas to update.
   --  @param M New marker grid.
   procedure Set_Marker (C : in out Canvas; M : Marker);

   --  Clears every dot in C.
   --  @param C Canvas to clear.
   procedure Clear (C : in out Canvas);

   --  Sets the dot at (X, Y). Out-of-grid coordinates are ignored.
   --  @param C Canvas to update.
   --  @param X Dot column.
   --  @param Y Dot row.
   procedure Set_Dot
     (C : in out Canvas;
      X : Dot_Size;
      Y : Dot_Size);

   --  Sets the dot at integer coordinates, clipping negative and oversized
   --  values to the grid.
   --  @param C Canvas to update.
   --  @param X Dot column.
   --  @param Y Dot row.
   procedure Set_Point
     (C : in out Canvas;
      X : Integer;
      Y : Integer);

   --  True when the dot at (X, Y) is set.
   --  @param C Canvas to inspect.
   --  @param X Dot column.
   --  @param Y Dot row.
   --  @return True when the dot is set.
   function Is_Set
     (C : Canvas;
      X : Dot_Size;
      Y : Dot_Size) return Boolean;

   --  Strokes a line between two dots (Bresenham). The segment is clipped
   --  to the dot grid before rasterizing, so endpoints outside the canvas
   --  are safe and cannot cause long loops.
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

   --  Draws a rectangle outline between two opposite corners. Corners may
   --  be given in any order and are clipped to the grid.
   --  @param C Canvas to draw on.
   --  @param X0 First corner dot column.
   --  @param Y0 First corner dot row.
   --  @param X1 Opposite corner dot column.
   --  @param Y1 Opposite corner dot row.
   procedure Draw_Rectangle
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer);

   --  Fills a rectangle between two opposite corners, clipping to the grid.
   --  @param C Canvas to draw on.
   --  @param X0 First corner dot column.
   --  @param Y0 First corner dot row.
   --  @param X1 Opposite corner dot column.
   --  @param Y1 Opposite corner dot row.
   procedure Fill_Rectangle
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer);

   --  Draws a circle outline (midpoint scanline raster). Negative radius
   --  is ignored; coordinates and radius are safe across the Integer range.
   --  @param C Canvas to draw on.
   --  @param CX Center dot column.
   --  @param CY Center dot row.
   --  @param Radius Circle radius in dots.
   procedure Draw_Circle
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer);

   --  Fills a circle, clipping to the grid. Negative radius is ignored.
   --  @param C Canvas to draw on.
   --  @param CX Center dot column.
   --  @param CY Center dot row.
   --  @param Radius Circle radius in dots.
   procedure Fill_Circle
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer);

   --  One-cell glyph for (Row, Col): the marker glyph for the mask, or a
   --  single space when empty or when Row or Col is outside the canvas.
   --  @param C Canvas to read.
   --  @param Row Cell row.
   --  @param Col Cell column.
   --  @return Cell glyph or a space.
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
      Mark      : Marker := Braille;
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
