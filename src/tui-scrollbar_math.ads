--  Scrollbar arithmetic: 64-bit-safe ratio scaling and thumb placement.
--  Pure integer SPARK code, no heap, no IO. Mirrors the scrollbar render
--  math so callers can prove bounds and saturation once.

package Tui.Scrollbar_Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Scrollbar_Math);

   --  floor (A * B / C) saturated to Natural'Last. The product uses
   --  64-bit intermediates, so Natural operands never overflow.
   --  @param A First factor.
   --  @param B Second factor.
   --  @param C Positive divisor.
   --  @return Saturated quotient.
   function Mul_Div
     (A, B : Natural;
      C    : Positive) return Natural
     with Post =>
       Long_Long_Integer (Mul_Div'Result) =
         Long_Long_Integer'Min
           (Long_Long_Integer (Natural'Last),
            Long_Long_Integer (A) * Long_Long_Integer (B)
            / Long_Long_Integer (C));

   --  Thumb length proportional to the viewport over the content,
   --  clamped to 1 .. track.
   --  @param Viewport Visible viewport length.
   --  @param Track Track length in cells (at least 1).
   --  @param Content Content length in cells (at least 1).
   --  @return Thumb length in 1 .. Track.
   function Thumb_Length
     (Viewport, Track, Content : Natural) return Natural
     with Pre  => Track >= 1 and then Content >= 1,
          Post => Thumb_Length'Result in 1 .. Track;

   --  Computes thumb length, thumb start and trailing track from the
   --  content length, track length, viewport and scroll position.
   --  @param Viewport Visible viewport length.
   --  @param Track Track length in cells (at least 1).
   --  @param Content Content length in cells (at least 1).
   --  @param Position Scroll position.
   --  @param Length Resulting thumb length in 1 .. Track.
   --  @param Start Resulting thumb start offset.
   --  @param After Resulting track cells after the thumb.
   procedure Thumb_Bounds
     (Viewport, Track, Content, Position : Natural;
      Length, Start, After               : out Natural)
     with Pre  => Track >= 1 and then Content >= 1,
          Post =>
            Length in 1 .. Track
            and then Start <= Track - Length
            and then After = Track - Length - Start;

end Tui.Scrollbar_Math;
