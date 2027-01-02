with Tui.Math;

package body Tui.Gauge_Math is

   pragma SPARK_Mode (On);

   function Max_Eighths (Width : Natural) return Long_Long_Integer is
   begin
      return Long_Long_Integer (Width) * 8;
   end Max_Eighths;

   function Clamp_Eighths
     (Total, Max : Long_Long_Integer) return Long_Long_Integer
   is
   begin
      return Tui.Math.Clamp_Nonneg (Total, Max);
   end Clamp_Eighths;

   function Full_Cells (Total_Eighths : Natural) return Natural is
   begin
      return Total_Eighths / 8;
   end Full_Cells;

   function Partial_Level (Total_Eighths : Natural) return Natural is
   begin
      return Total_Eighths mod 8;
   end Partial_Level;

   function Clamp_Cells (Count, Width : Natural) return Natural is
   begin
      return Tui.Math.Clamp_Natural (Count, Width);
   end Clamp_Cells;

   procedure Center_Label
     (Width, Label_Width : Natural;
      Clamped_Width      : out Natural;
      Offset             : out Natural)
   is
   begin
      if Label_Width > Width then
         Clamped_Width := Width;
      else
         Clamped_Width := Label_Width;
      end if;
      Offset := (Width - Clamped_Width) / 2;
   end Center_Label;

end Tui.Gauge_Math;
