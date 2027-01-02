--  Shared marker table: canonical marker kind, cell dot resolutions and
--  dot-grid limits used by Canvas, Chart and their proved math helpers.
--  Pure integer SPARK code, no heap, no IO.

package Tui.Marker_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Marker_Math);

   --  Upper bound of Tui.Canvas.Dot_Size; dot coordinates stay in
   --  0 .. Max_Dot.
   Max_Dot : constant := 4096;

   --  Canonical marker kinds in Tui.Canvas.Marker order so positional
   --  conversion from the Canvas marker enumeration keeps the mapping.
   --  Widgets with a different public order convert once before calling
   --  this package.
   --  @enum Braille 2 columns by 4 rows of dots per cell.
   --  @enum Block 1x1 dots per cell.
   --  @enum Bar 1x1 dots per cell.
   --  @enum Dot 1x1 dots per cell.
   --  @enum HalfBlock 1x2 dots per cell.
   --  @enum Quadrant 2x2 dots per cell.
   type Marker is (Braille, Block, Bar, Dot, HalfBlock, Quadrant);

   --  Horizontal dots per cell for M.
   --  @param M Marker kind.
   --  @return 1 or 2.
   function Resolution_X (M : Marker) return Positive
     with Post => Resolution_X'Result in 1 .. 2;

   --  Vertical dots per cell for M.
   --  @param M Marker kind.
   --  @return 1, 2 or 4.
   function Resolution_Y (M : Marker) return Positive
     with Post => Resolution_Y'Result in 1 .. 4;

   --  Maximum canvas columns for M: Max_Dot / Resolution_X (M).
   --  @param M Marker kind.
   --  @return Cell column limit.
   function Max_Cols (M : Marker) return Natural
     with Post => Max_Cols'Result = Max_Dot / Resolution_X (M);

   --  Maximum canvas rows for M: Max_Dot / Resolution_Y (M).
   --  @param M Marker kind.
   --  @return Cell row limit.
   function Max_Rows (M : Marker) return Natural
     with Post => Max_Rows'Result = Max_Dot / Resolution_Y (M);

   --  Marker at a canonical position (Canvas.Marker order).
   --  @param Position Zero-based marker position.
   --  @return Marker value at Position.
   function From_Position (Position : Natural) return Marker
     with Pre => Position <= Marker'Pos (Marker'Last);

   --  Clamps a canvas cell dimension to Max.
   --  @param Dimension Requested cell count.
   --  @param Max Maximum cell count.
   --  @return Min (Dimension, Max).
   function Clamp_Cells (Dimension, Max : Natural) return Natural
     with Post => Clamp_Cells'Result = Natural'Min (Dimension, Max);

end Tui.Marker_Math;
