--  Canvas arithmetic: marker resolutions (shared table), cell bit mapping,
--  point and rectangle clipping, and Bresenham step arithmetic. Pure
--  integer SPARK code, no heap, no IO. The Canvas owner keeps the cell
--  array and the floating-point segment clipping and circle raster wrappers.

with Tui.Marker_Math;

package Tui.Canvas_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Canvas_Math);

   --  Upper bound of Tui.Canvas.Dot_Size; dot coordinates must stay in
   --  0 .. Max_Dot.
   Max_Dot : constant := Tui.Marker_Math.Max_Dot;

   --  Shared canonical marker kinds in Tui.Canvas.Marker order.
   --  @enum Braille 2x4 dots per cell.
   --  @enum Block 1x1 dots per cell.
   --  @enum Bar 1x1 dots per cell.
   --  @enum Dot 1x1 dots per cell.
   --  @enum HalfBlock 1x2 dots per cell.
   --  @enum Quadrant 2x2 dots per cell.
   subtype Marker_Kind is Tui.Marker_Math.Marker;

   --  Compatibility aliases for the shared marker literals.
   Braille   : constant Marker_Kind := Tui.Marker_Math.Braille;
   Block     : constant Marker_Kind := Tui.Marker_Math.Block;
   Bar       : constant Marker_Kind := Tui.Marker_Math.Bar;
   Dot       : constant Marker_Kind := Tui.Marker_Math.Dot;
   HalfBlock : constant Marker_Kind := Tui.Marker_Math.HalfBlock;
   Quadrant  : constant Marker_Kind := Tui.Marker_Math.Quadrant;

   --  Horizontal dots per cell for M.
   --  @param M Marker kind.
   --  @return 1 or 2.
   function Resolution_X (M : Marker_Kind) return Positive
     with Post => Resolution_X'Result in 1 .. 2;

   --  Vertical dots per cell for M.
   --  @param M Marker kind.
   --  @return 1, 2 or 4.
   function Resolution_Y (M : Marker_Kind) return Positive
     with Post => Resolution_Y'Result in 1 .. 4;

   --  Exclusive dot-column bound: Cols * Resolution_X (M) - 1.
   --  -1 when Cols is zero.
   --  @param Cols Cell column count (0 .. Max_Dot).
   --  @param M Marker kind.
   --  @return Max dot column or -1.
   function Max_Grid_X (Cols : Natural; M : Marker_Kind) return Integer
     with Pre  => Cols <= Max_Dot,
          Post => Max_Grid_X'Result in -1 .. 8191;

   --  Exclusive dot-row bound: Rows * Resolution_Y (M) - 1.
   --  -1 when Rows is zero.
   --  @param Rows Cell row count (0 .. Max_Dot).
   --  @param M Marker kind.
   --  @return Max dot row or -1.
   function Max_Grid_Y (Rows : Natural; M : Marker_Kind) return Integer
     with Pre  => Rows <= Max_Dot,
          Post => Max_Grid_Y'Result in -1 .. 16383;

   --  Maps dot (X, Y) to one-based cell (Row, Col) and in-cell offset
   --  (Dx, Dy) for resolution Rx by Ry.
   --  @param X Dot column.
   --  @param Y Dot row.
   --  @param Rx Horizontal resolution (1 or 2).
   --  @param Ry Vertical resolution (1, 2 or 4).
   --  @param Row One-based cell row.
   --  @param Col One-based cell column.
   --  @param Dx In-cell horizontal dot offset.
   --  @param Dy In-cell vertical dot offset.
   procedure Cell_Bits
     (X, Y         : Natural;
      Rx, Ry       : Positive;
      Row, Col     : out Natural;
      Dx, Dy       : out Natural)
     with Pre  => X <= Max_Dot and then Y <= Max_Dot
                  and then Rx in 1 .. 2 and then Ry in 1 .. 4,
          Post =>
            Row = Y / Ry + 1
            and then Col = X / Rx + 1
            and then Dx = X mod Rx
            and then Dy = Y mod Ry
            and then Dx < Rx
            and then Dy < Ry
            and then Row <= 4097
            and then Col <= 4097;

   --  Bit index within a cell mask: Dy * Rx + Dx.
   --  @param Dx In-cell horizontal offset.
   --  @param Dy In-cell vertical offset.
   --  @param Rx Horizontal resolution.
   --  @return Bit index in 0 .. 7.
   function Bit_Index
     (Dx, Dy, Rx : Natural) return Natural
     with Pre  => Dx < Rx and then Rx in 1 .. 2 and then Dy <= 3,
          Post => Bit_Index'Result = Dy * Rx + Dx
                  and then Bit_Index'Result <= 7;

   --  Clips an integer dot coordinate to a grid whose maximum dot
   --  coordinates are Max_X and Max_Y.
   --  @param X Candidate dot column.
   --  @param Y Candidate dot row.
   --  @param Max_X Maximum dot column (-1 .. 8191).
   --  @param Max_Y Maximum dot row (-1 .. 16383).
   --  @param PX Clipped dot column (0 when not Ok).
   --  @param PY Clipped dot row (0 when not Ok).
   --  @param Ok True when (X, Y) lies inside the grid.
   procedure Clip_Point
     (X, Y           : Integer;
      Max_X, Max_Y   : Integer;
      PX, PY         : out Natural;
      Ok             : out Boolean)
     with Pre  => Max_X in -1 .. 8191 and then Max_Y in -1 .. 16383,
          Post =>
            Ok = (X >= 0 and then X <= Max_X
                  and then Y >= 0 and then Y <= Max_Y)
            and then
            (if Ok then
               PX = Natural (X) and then PY = Natural (Y)
             else
               PX = 0 and then PY = 0);

   --  Clips a rectangle between opposite corners to the grid.
   --  @param X0 First corner dot column.
   --  @param Y0 First corner dot row.
   --  @param X1 Opposite corner dot column.
   --  @param Y1 Opposite corner dot row.
   --  @param Max_X Maximum dot column (-1 .. 8191).
   --  @param Max_Y Maximum dot row (-1 .. 16383).
   --  @param LX Left clipped dot column (0 when not Ok).
   --  @param RX Right clipped dot column (0 when not Ok).
   --  @param TY Top clipped dot row (0 when not Ok).
   --  @param BY Bottom clipped dot row (0 when not Ok).
   --  @param Ok True when the clipped rectangle is non-empty.
   procedure Clip_Rectangle
     (X0, Y0, X1, Y1 : Integer;
      Max_X, Max_Y    : Integer;
      LX, RX, TY, BY  : out Natural;
      Ok              : out Boolean)
     with Pre  => Max_X in -1 .. 8191 and then Max_Y in -1 .. 16383,
          Post =>
            (if Ok then
               Max_X >= 0 and then Max_Y >= 0
               and then LX <= RX and then TY <= BY
               and then Integer (LX) <= Max_X
               and then Integer (RX) <= Max_X
               and then Integer (TY) <= Max_Y
               and then Integer (BY) <= Max_Y
             else
               LX = 0 and then RX = 0 and then TY = 0 and then BY = 0);

   --  Bresenham line state derived from clipped endpoints.
   --  @param X0 Start dot column.
   --  @param Y0 Start dot row.
   --  @param X1 End dot column.
   --  @param Y1 End dot row.
   --  @param DX Absolute X delta.
   --  @param DY Negative absolute Y delta.
   --  @param SX X step (-1 or 1).
   --  @param SY Y step (-1 or 1).
   --  @param Err Initial error DX + DY.
   procedure Line_State
     (X0, Y0, X1, Y1 : Integer;
      DX, DY, SX, SY : out Long_Long_Integer;
      Err            : out Long_Long_Integer)
     with Pre  => X0 in 0 .. 16383 and then Y0 in 0 .. 16383
                  and then X1 in 0 .. 16383 and then Y1 in 0 .. 16383,
          Post =>
            DX = abs (Long_Long_Integer (X1) - Long_Long_Integer (X0))
            and then
            DY = -abs (Long_Long_Integer (Y1) - Long_Long_Integer (Y0))
            and then
            SX = (if X0 < X1 then 1 else -1)
            and then SY = (if Y0 < Y1 then 1 else -1)
            and then Err = DX + DY
            and then DX in 0 .. 16383
            and then DY in -16383 .. 0
            and then SX in -1 .. 1
            and then SY in -1 .. 1
            and then Err in -16383 .. 16383;

   --  Next Bresenham position and error.
   --  @field X Next dot column.
   --  @field Y Next dot row.
   --  @field Err Next error term.
   type Line_Step is record
      X   : Long_Long_Integer;
      Y   : Long_Long_Integer;
      Err : Long_Long_Integer;
   end record;

   --  Advances one Bresenham step from (X, Y) with error Err.
   --  @param X Current dot column.
   --  @param Y Current dot row.
   --  @param Err Current error term.
   --  @param DX Absolute X delta.
   --  @param DY Negative absolute Y delta.
   --  @param SX X step.
   --  @param SY Y step.
   --  @return Next step state.
   function Advance
     (X, Y, Err     : Long_Long_Integer;
      DX, DY        : Long_Long_Integer;
      SX, SY        : Long_Long_Integer) return Line_Step
     with Pre  =>
       X in 0 .. 16383 and then Y in 0 .. 16383
       and then Err in -100000 .. 100000
       and then DX in 0 .. 16383 and then DY in -16383 .. 0
       and then SX in -1 .. 1 and then SY in -1 .. 1;

end Tui.Canvas_Math;
