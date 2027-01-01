package body Tui.Chart_Math is

   pragma SPARK_Mode (On);

   function Res_X (M : Marker_Kind) return Positive is
   begin
      if M = Braille or else M = Quadrant then
         return 2;
      else
         return 1;
      end if;
   end Res_X;

   function Res_Y (M : Marker_Kind) return Positive is
   begin
      case M is
         when Braille =>
            return 4;
         when Quadrant | HalfBlock =>
            return 2;
         when others =>
            return 1;
      end case;
   end Res_Y;

   function Max_Cols (M : Marker_Kind) return Natural is
   begin
      return Max_Dot / Res_X (M);
   end Max_Cols;

   function Max_Rows (M : Marker_Kind) return Natural is
   begin
      return Max_Dot / Res_Y (M);
   end Max_Rows;

   function Clamp_Cells (Dimension, Max : Natural) return Natural is
   begin
      if Dimension < Max then
         return Dimension;
      else
         return Max;
      end if;
   end Clamp_Cells;

   function Grid_Dots (Cells : Natural; Res : Positive) return Natural is
   begin
      return Cells * Res;
   end Grid_Dots;

   function Clamp_Coordinate
     (V : Long_Long_Integer) return Tui.Geometry.Coordinate
   is
   begin
      if V <= 0 then
         return 0;
      elsif V >= Long_Long_Integer (Tui.Geometry.Coordinate'Last) then
         return Tui.Geometry.Coordinate'Last;
      else
         return Tui.Geometry.Coordinate (V);
      end if;
   end Clamp_Coordinate;

end Tui.Chart_Math;
