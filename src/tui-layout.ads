--  Layout: deterministic constraint-based splitting of a Rect into segments.
--  Pure, Preelaborate, no heap; SPARK candidate (M4).
--
--  Phase B1 core solver (Flex modes and Min/Max bounds interpolation land
--  in B2). Pinned semantics:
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
--  * Without any Fill constraint, remaining is appended to the last segment.
--  * Starts begin at Area.X (Horizontal) or Area.Y (Vertical); each segment
--    starts size + Spacing after the previous one, including zero-size
--    segments, except after the last.
--  * Zero area or exhausted usable space yields zero-size rects; starts are
--    clamped to the main-axis end so rects stay inside Area and coordinates
--    stay nonnegative.
--  * N = 0 returns an empty Rect_Array. N > Max_Constraints raises
--    Constraint_Error. Result index I corresponds to constraint I in
--    declaration order, bounds 1 .. N.

with Tui.Geometry;

package Tui.Layout is

   pragma Preelaborate (Tui.Layout);

   type Direction is (Horizontal, Vertical);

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
      Spacing     : Natural := 0) return Rect_Array;

end Tui.Layout;
