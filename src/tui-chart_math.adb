with Tui.Math;

package body Tui.Chart_Math is

   pragma SPARK_Mode (On);

   function Res_X (M : Marker_Kind) return Positive is
   begin
      return Tui.Marker_Math.Resolution_X (M);
   end Res_X;

   function Res_Y (M : Marker_Kind) return Positive is
   begin
      return Tui.Marker_Math.Resolution_Y (M);
   end Res_Y;

   function Max_Cols (M : Marker_Kind) return Natural is
   begin
      return Tui.Marker_Math.Max_Cols (M);
   end Max_Cols;

   function Max_Rows (M : Marker_Kind) return Natural is
   begin
      return Tui.Marker_Math.Max_Rows (M);
   end Max_Rows;

   function Clamp_Cells (Dimension, Max : Natural) return Natural is
   begin
      return Tui.Marker_Math.Clamp_Cells (Dimension, Max);
   end Clamp_Cells;

   function Grid_Dots (Cells : Natural; Res : Positive) return Natural is
   begin
      return Cells * Res;
   end Grid_Dots;

   function Clamp_Coordinate
     (V : Long_Long_Integer) return Tui.Geometry.Coordinate
   is
   begin
      return Tui.Math.Clamp_Coordinate (V);
   end Clamp_Coordinate;

end Tui.Chart_Math;
