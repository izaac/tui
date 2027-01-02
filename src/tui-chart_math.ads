--  Chart arithmetic: marker resolution cell limits, dot-grid dimensions
--  and coordinate clamping. Pure integer SPARK code, no heap, no IO.
--  Float bounds expansion, normalization and bounded mapping stay in the
--  Chart wrapper because floating-point proofs are outside the proved core.

with Tui.Geometry;
with Tui.Marker_Math;

package Tui.Chart_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Chart_Math);

   use type Tui.Geometry.Coordinate;

   --  Upper bound of Tui.Canvas.Dot_Size (shared with Canvas_Math).
   Max_Dot : constant := Tui.Marker_Math.Max_Dot;

   --  Shared canonical marker kinds; the compatibility names below match
   --  Tui.Widgets.Chart.Marker literals.
   --  @enum Braille 2x4 dots per cell.
   --  @enum Dot 1x1 dots per cell.
   --  @enum Block 1x1 dots per cell.
   --  @enum Bar 1x1 dots per cell.
   --  @enum HalfBlock 1x2 dots per cell.
   --  @enum Quadrant 2x2 dots per cell.
   subtype Marker_Kind is Tui.Marker_Math.Marker;

   --  Compatibility aliases for the shared marker literals.
   Braille   : constant Marker_Kind := Tui.Marker_Math.Braille;
   Dot       : constant Marker_Kind := Tui.Marker_Math.Dot;
   Block     : constant Marker_Kind := Tui.Marker_Math.Block;
   Bar       : constant Marker_Kind := Tui.Marker_Math.Bar;
   HalfBlock : constant Marker_Kind := Tui.Marker_Math.HalfBlock;
   Quadrant  : constant Marker_Kind := Tui.Marker_Math.Quadrant;

   --  Horizontal dots per cell for M.
   --  @param M Marker kind.
   --  @return 1 or 2.
   function Res_X (M : Marker_Kind) return Positive
     with Post =>
       Res_X'Result in 1 .. 2
       and then Res_X'Result = Tui.Marker_Math.Resolution_X (M);

   --  Vertical dots per cell for M.
   --  @param M Marker kind.
   --  @return 1, 2 or 4.
   function Res_Y (M : Marker_Kind) return Positive
     with Post =>
       Res_Y'Result in 1 .. 4
       and then Res_Y'Result = Tui.Marker_Math.Resolution_Y (M);

   --  Maximum canvas columns for M: Max_Dot / Res_X (M).
   --  @param M Marker kind.
   --  @return Cell column limit.
   function Max_Cols (M : Marker_Kind) return Natural
     with Post => Max_Cols'Result = Max_Dot / Res_X (M);

   --  Maximum canvas rows for M: Max_Dot / Res_Y (M).
   --  @param M Marker kind.
   --  @return Cell row limit.
   function Max_Rows (M : Marker_Kind) return Natural
     with Post => Max_Rows'Result = Max_Dot / Res_Y (M);

   --  Clamps a canvas cell dimension to Max.
   --  @param Dimension Requested cell count.
   --  @param Max Maximum cell count.
   --  @return Min (Dimension, Max).
   function Clamp_Cells (Dimension, Max : Natural) return Natural
     with Post =>
       Clamp_Cells'Result = Natural'Min (Dimension, Max)
       and then Clamp_Cells'Result <= Dimension
       and then Clamp_Cells'Result <= Max;

   --  Dot count for a clamped cell count: Cells * Res.
   --  @param Cells Clamped cell count (0 .. Max_Dot).
   --  @param Res Marker resolution (1 .. 4).
   --  @return Dot count.
   function Grid_Dots (Cells : Natural; Res : Positive) return Natural
     with Pre  => Cells <= Max_Dot and then Res in 1 .. 4,
          Post => Grid_Dots'Result = Cells * Res
                  and then Grid_Dots'Result <= 16384;

   --  Clamps an integer coordinate to Geometry.Coordinate range.
   --  @param V Coordinate candidate.
   --  @return Clamped coordinate in 0 .. Coordinate'Last.
   function Clamp_Coordinate
     (V : Long_Long_Integer) return Tui.Geometry.Coordinate
     with Post =>
       (if V <= 0 then Clamp_Coordinate'Result = 0
        elsif V >= Long_Long_Integer (Tui.Geometry.Coordinate'Last) then
          Clamp_Coordinate'Result = Tui.Geometry.Coordinate'Last
        else
          Clamp_Coordinate'Result = Tui.Geometry.Coordinate (V));

end Tui.Chart_Math;
