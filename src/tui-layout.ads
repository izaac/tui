--  Layout: deterministic constraint-based splitting of a Rect into segments.
--  Pure, Preelaborate, no heap; SPARK candidate (M4).
--
--  Phase B1 core solver plus Phase B2 Flex modes. Min/Max bounds
--  interpolation and priorities remain later work. Pinned semantics:
--  * Horizontal splits Width and Vertical splits Height. The perpendicular
--    extent and origin stay the full area extent and origin.
--  * Main-axis total L is Area.Width (Horizontal) or Area.Height (Vertical).
--    usable = max (0, L - Spacing * (N - 1)).
--  * Initial sizes from usable: Length = Cells; Percentage = floor (usable *
--    Percent / 100); Ratio = floor (usable * Numerator / Denominator);
--    Min = Cells; Max = Cells; Fill = 0. Min and Max are base size kinds in
--    B1, not bounds on other constraints.
--  * Left-to-right pass: each constraint gets min (desired, remaining usable);
--    once remaining is zero, later constraints get zero.
--  * Fill pass: when remaining > 0 and Fill constraints exist, each Fill gets
--    floor (remaining * weight / total weight); leftover remainder cells go
--    one each to the earliest Fill constraints in declaration order.
--  * Leftover is remaining usable when no Fill constraint consumes it; with a
--    Fill constraint leftover is always zero.
--  * Flex controls placement of leftover (maps to ratatui Flex::*):
--    Legacy (default, exact B1) appends leftover to the last segment;
--    Start leaves leftover empty after the last segment, first segment at the
--    origin; End_Align (ratatui End; End is an Ada reserved word) places
--    leftover before the first segment; Center shifts starts by leftover / 2
--    (floor); Space_Between spreads leftover over N - 1 extra gaps (base =
--    leftover div (N - 1), earliest leftover mod (N - 1) gaps get +1; N <= 1
--    acts like Start); Space_Around models 2 * N half-units: unit = leftover
--    div (2 * N), rem = leftover mod (2 * N), half-gap i = unit + (i < rem),
--    leading = unit 0, between segment i and i + 1 = units 2i + 1 and 2i + 2
--    plus Spacing, trailing = unit 2N - 1; Space_Evenly spreads leftover over
--    N + 1 gaps (base = leftover div (N + 1), earliest leftover mod (N + 1)
--    gaps get +1), with Spacing added between every pair of segments. With
--    leftover zero every Flex mode equals Start.
--  * Starts begin at Area.X (Horizontal) or Area.Y (Vertical); each segment
--    starts size + Spacing after the previous one, including zero-size
--    segments, except after the last.
--  * Zero area or exhausted usable space yields zero-size rects; starts are
--    clamped to the main-axis end so rects stay inside Area and coordinates
--    stay nonnegative.
--  * N = 0 returns an empty Rect_Array. N > Max_Constraints raises
--    Constraint_Error. Result index I corresponds to constraint I in
--    declaration order, bounds 1 .. N.
--  * Precondition: Area must satisfy the Geometry.Rect bounds invariant
--    (Area.X + Area.Width and Area.Y + Area.Height fit in Coordinate), so
--    segment coordinates cannot overflow. Constraint bounds must lie in
--    Positive. The public Split wrapper is SPARK_Mode Off only for the
--    documented Constraint_Error guard; the solver core is proved SPARK.

with Tui.Geometry;

package Tui.Layout is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Layout);

   type Direction is (Horizontal, Vertical);

   --  Excess-space distribution; maps to ratatui Flex. End_Align is
   --  ratatui's Flex::End (End is an Ada reserved word).
   type Flex is
     (Legacy, Start, End_Align, Center,
      Space_Between, Space_Around, Space_Evenly);

   --  Cap on constraints per Split call; more raise Constraint_Error.
   Max_Constraints : constant := 16;

   type Constraint_Kind is
     (Length, Percentage, Min, Max, Ratio, Fill);

   type Constraint is record
      Kind  : Constraint_Kind := Length;
      Value : Natural := 0;
      Denom : Positive := 1;
   end record;

   type Constraint_Array is array (Positive range <>) of Constraint;
   type Rect_Array is array (Positive range <>) of Tui.Geometry.Rect;

   function Length (Cells : Natural) return Constraint;

   function Percentage (Percent : Natural) return Constraint
     with Pre => Percent <= 100;

   function Min (Cells : Natural) return Constraint;

   function Max (Cells : Natural) return Constraint;

   function Ratio
     (Numerator   : Natural;
      Denominator : Positive) return Constraint;

   function Fill (Weight : Positive := 1) return Constraint;

   function Split
     (Area        : Tui.Geometry.Rect;
      Constraints : Constraint_Array;
      Direction   : Tui.Layout.Direction := Vertical;
      Spacing     : Natural := 0;
      Flex_Mode   : Flex := Legacy) return Rect_Array
     with Pre =>
       Constraints'First >= Positive'First
       and then Constraints'Last <= Positive'Last
       and then
       Natural (Area.X) <= Natural'Last - Natural (Area.Width)
       and then
       Natural (Area.Y) <= Natural'Last - Natural (Area.Height),
       SPARK_Mode => Off;

end Tui.Layout;
