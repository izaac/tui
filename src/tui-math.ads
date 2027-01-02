--  Shared saturating and clamping arithmetic used by the widgets and the
--  proved drawing math helpers. Pure integer SPARK code, no heap, no IO.

with Tui.Geometry;

package Tui.Math is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Math);

   use type Tui.Geometry.Coordinate;

   --  Saturating Natural addition.
   --  @param A First addend.
   --  @param B Second addend.
   --  @return Min (A + B, Natural'Last).
   function Add_Sat (A, B : Natural) return Natural
     with Post =>
       (if B > Natural'Last - A then
          Add_Sat'Result = Natural'Last
        else
          Add_Sat'Result = A + B);

   --  Saturating Natural subtraction.
   --  @param A Minuend.
   --  @param B Subtrahend.
   --  @return 0 when B >= A, otherwise A - B.
   function Sub_Sat (A, B : Natural) return Natural
     with Post =>
       (if B >= A then Sub_Sat'Result = 0
        else Sub_Sat'Result = A - B);

   --  Saturating Natural multiplication.
   --  @param A First factor.
   --  @param B Second factor.
   --  @return Min (A * B, Natural'Last).
   function Mul_Sat (A, B : Natural) return Natural
     with Post =>
       (if A = 0 or else B = 0 then Mul_Sat'Result = 0
        elsif A > Natural'Last / B then Mul_Sat'Result = Natural'Last
        else Mul_Sat'Result = A * B);

   --  Natural upper clamp.
   --  @param V Value to clamp.
   --  @param Max Upper bound.
   --  @return Min (V, Max).
   function Clamp_Natural (V, Max : Natural) return Natural
     with Post => Clamp_Natural'Result = Natural'Min (V, Max);

   --  Clamps a value to 0 .. Max.
   --  @param V Value to clamp.
   --  @param Max Nonnegative upper bound.
   --  @return V clamped to 0 .. Max.
   function Clamp_Nonneg
     (V, Max : Long_Long_Integer) return Long_Long_Integer
     with Pre  => Max >= 0,
          Post =>
            Clamp_Nonneg'Result in 0 .. Max
            and then
            Clamp_Nonneg'Result =
              Long_Long_Integer'Min
                (Long_Long_Integer'Max (V, 0), Max);

   --  Clamps an integer coordinate to Geometry.Coordinate range.
   --  @param V Coordinate candidate.
   --  @return Clamped coordinate in 0 .. Coordinate'Last.
   function Clamp_Coordinate
     (V : Long_Long_Integer) return Tui.Geometry.Coordinate
     with Post =>
       (if V <= 0 then Clamp_Coordinate'Result = 0
        elsif V >= Long_Long_Integer (Tui.Geometry.Coordinate'Last) then
          Clamp_Coordinate'Result = Tui.Geometry.Coordinate'Last
        else
          Clamp_Coordinate'Result = Tui.Geometry.Coordinate (V));

end Tui.Math;
