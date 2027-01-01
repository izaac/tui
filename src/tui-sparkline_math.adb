package body Tui.Sparkline_Math is

   pragma SPARK_Mode (On);

   function Scale_Level (Amount, Max : Natural) return Natural is
      Ticks : Long_Long_Integer;
   begin
      if Max = 0 then
         return 1;
      end if;
      Ticks :=
        (Long_Long_Integer (Amount) * 8) / Long_Long_Integer (Max);
      if Ticks < 1 then
         return 1;
      elsif Ticks >= 8 then
         return 8;
      else
         return Natural (Ticks);
      end if;
   end Scale_Level;

   function Visible_Count (Count, Width : Natural) return Natural is
   begin
      if Count < Width then
         return Count;
      else
         return Width;
      end if;
   end Visible_Count;

   function Display_Index
     (I, Width       : Natural;
      Left_To_Right  : Boolean) return Natural
   is
   begin
      if Left_To_Right then
         return I;
      else
         return Width - 1 - I;
      end if;
   end Display_Index;

end Tui.Sparkline_Math;
