--  Sparkline arithmetic: level scaling and display index mapping. Pure
--  integer SPARK code, no heap, no IO.

package Tui.Sparkline_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Sparkline_Math);

   --  Floor level Amount * 8 / Max clamped to 1 .. 8. A zero maximum maps
   --  to the lowest level.
   --  @param Amount Value to scale.
   --  @param Max Maximum value for the dataset.
   --  @return Bar level in 1 .. 8.
   function Scale_Level (Amount, Max : Natural) return Natural
     with Post => Scale_Level'Result in 1 .. 8;

   --  Number of bars visible in Width cells.
   --  @param Count Number of data values.
   --  @param Width Content width in cells.
   --  @return Min (Count, Width).
   function Visible_Count (Count, Width : Natural) return Natural
     with Post => Visible_Count'Result = Natural'Min (Count, Width);

   --  Column offset for display index I in a width-cell sparkline.
   --  @param I Zero-based data index.
   --  @param Width Content width in cells.
   --  @param Left_To_Right True for left-to-right order.
   --  @return Column offset in 0 .. Width - 1.
   function Display_Index
     (I, Width       : Natural;
      Left_To_Right  : Boolean) return Natural
     with Pre  => I < Width,
          Post =>
            Display_Index'Result < Width
            and then
            (if Left_To_Right then Display_Index'Result = I
             else Display_Index'Result = Width - 1 - I);

end Tui.Sparkline_Math;
