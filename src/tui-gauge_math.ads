--  Gauge arithmetic: eighth-cell totals, cell clamping and centered label
--  placement. Pure integer SPARK code, no heap, no IO. Float ratio
--  clamping and percent formatting stay in the Gauge wrapper.

package Tui.Gauge_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Gauge_Math);

   --  Maximum fill eighths for Width cells: Width * 8.
   --  @param Width Inner width in cells.
   --  @return Maximum eighth count.
   function Max_Eighths (Width : Natural) return Long_Long_Integer
     with Post => Max_Eighths'Result = Long_Long_Integer (Width) * 8;

   --  Clamps a nonnegative eighth total to Max.
   --  @param Total Requested eighth total.
   --  @param Max Maximum eighth total.
   --  @return Total clamped to 0 .. Max.
   function Clamp_Eighths
     (Total, Max : Long_Long_Integer) return Long_Long_Integer
     with Pre  => Total >= 0 and then Max >= 0,
          Post =>
            Clamp_Eighths'Result in 0 .. Max
            and then
            (Clamp_Eighths'Result = Total
             or else Clamp_Eighths'Result = Max);

   --  Full filled cells from an eighth total.
   --  @param Total_Eighths Clamped eighth total.
   --  @return Full cell count.
   function Full_Cells (Total_Eighths : Natural) return Natural
     with Post => Full_Cells'Result = Total_Eighths / 8;

   --  Partial eighth level from an eighth total.
   --  @param Total_Eighths Clamped eighth total.
   --  @return Partial level in 0 .. 7.
   function Partial_Level (Total_Eighths : Natural) return Natural
     with Post => Partial_Level'Result = Total_Eighths mod 8
                  and then Partial_Level'Result in 0 .. 7;

   --  Clamps a rounded fill count to the bar width.
   --  @param Count Rounded fill count.
   --  @param Width Bar width in cells.
   --  @return Min (Count, Width).
   function Clamp_Cells (Count, Width : Natural) return Natural
     with Post => Clamp_Cells'Result = Natural'Min (Count, Width);

   --  Computes centered label clipped width and offset.
   --  @param Width Inner width in cells.
   --  @param Label_Width Display width of the label.
   --  @param Clamped_Width Min (Label_Width, Width).
   --  @param Offset Center offset (Width - Clamped_Width) / 2.
   procedure Center_Label
     (Width, Label_Width : Natural;
      Clamped_Width      : out Natural;
      Offset             : out Natural)
     with Post =>
       Clamped_Width = Natural'Min (Label_Width, Width)
       and then Clamped_Width <= Width
       and then Offset = (Width - Clamped_Width) / 2;

end Tui.Gauge_Math;
