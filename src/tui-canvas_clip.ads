--  Shared floating-point raster helpers for Canvas and Chart: rounding,
--  Liang-Barsky segment clip parameters and normalized grid mapping.
--  Floats stay outside the proved SPARK core by design; integer Bresenham
--  stepping lives in Tui.Canvas_Math.

package Tui.Canvas_Clip is

   --  Floor of X as an integer.
   --  @param X Floating value.
   --  @return Largest integer <= X.
   function Floor_To_Int (X : Long_Long_Float) return Long_Long_Integer;

   --  Rounds X half away from zero to an integer.
   --  @param X Floating value.
   --  @return Nearest integer.
   function Round_To_Int (X : Long_Long_Float) return Long_Long_Integer;

   --  Liang-Barsky clip of a segment to an axis-aligned box. Returns the
   --  parameter interval T0 .. T1 and Ok False when the segment misses.
   --  @param X0 Start x coordinate.
   --  @param Y0 Start y coordinate.
   --  @param X1 End x coordinate.
   --  @param Y1 End y coordinate.
   --  @param Min_X Minimum x bound.
   --  @param Min_Y Minimum y bound.
   --  @param Max_X Maximum x bound.
   --  @param Max_Y Maximum y bound.
   --  @param T0 Clipped start parameter.
   --  @param T1 Clipped end parameter.
   --  @param Ok True when the segment intersects the box.
   procedure Clip_Params
     (X0, Y0, X1, Y1             : Long_Long_Float;
      Min_X, Min_Y, Max_X, Max_Y : Long_Long_Float;
      T0, T1                     : out Long_Long_Float;
      Ok                         : out Boolean);

   --  Maps a normalized parameter T in 0 .. 1 to a grid cell index.
   --  @param T Normalized value (clamped to 0 .. 1).
   --  @param Grid Grid cell count.
   --  @return Rounded index in 0 .. Grid - 1.
   function Map_Normalized
     (T    : Long_Long_Float;
      Grid : Long_Long_Integer) return Long_Long_Integer;

end Tui.Canvas_Clip;
