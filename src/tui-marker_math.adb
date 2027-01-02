with Tui.Math;

package body Tui.Marker_Math is

   pragma SPARK_Mode (On);

   function Resolution_X (M : Marker) return Positive is
   begin
      if M = Braille or else M = Quadrant then
         return 2;
      else
         return 1;
      end if;
   end Resolution_X;

   function Resolution_Y (M : Marker) return Positive is
   begin
      case M is
         when Braille =>
            return 4;
         when Quadrant | HalfBlock =>
            return 2;
         when others =>
            return 1;
      end case;
   end Resolution_Y;

   function Max_Cols (M : Marker) return Natural is
   begin
      return Max_Dot / Resolution_X (M);
   end Max_Cols;

   function Max_Rows (M : Marker) return Natural is
   begin
      return Max_Dot / Resolution_Y (M);
   end Max_Rows;

   function From_Position (Position : Natural) return Marker is
   begin
      return Marker'Val (Position);
   end From_Position;

   function Clamp_Cells (Dimension, Max : Natural) return Natural is
   begin
      return Tui.Math.Clamp_Natural (Dimension, Max);
   end Clamp_Cells;

end Tui.Marker_Math;
