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

   --  Constraint layout solver and Flex placement.

   --  Split axis.
   --  @enum Horizontal Split left to right.
   --  @enum Vertical Split top to bottom.
   type Direction is (Horizontal, Vertical);

   --  Excess-space distribution; maps to ratatui Flex. End_Align is
   --  ratatui's Flex::End (End is an Ada reserved word).
   --  @enum Legacy Append leftover space to the last segment.
   --  @enum Start Leave leftover space after the last segment.
   --  @enum End_Align Place leftover space before the first segment.
   --  @enum Center Split leftover space evenly at both ends.
   --  @enum Space_Between Spread leftover space between segments.
   --  @enum Space_Around Add half-sized gaps around segments.
   --  @enum Space_Evenly Spread leftover space over all gaps.
   type Flex is
     (Legacy, Start, End_Align, Center,
      Space_Between, Space_Around, Space_Evenly);

   --  Cap on constraints per Split call; more raise Constraint_Error.
   Max_Constraints : constant := 16;

   --  Kind of size calculation for a layout constraint.
   --  @enum Length Fixed number of cells.
   --  @enum Percentage Percentage of the usable main axis.
   --  @enum Min Minimum size in cells (base size in B1).
   --  @enum Max Maximum size in cells (base size in B1).
   --  @enum Ratio Fraction Numerator / Denominator of usable space.
   --  @enum Fill Share of remaining space proportional to Weight.
   type Constraint_Kind is
     (Length, Percentage, Min, Max, Ratio, Fill);

   --  One layout constraint.
   --  @field Kind Size calculation kind.
   --  @field Value Cell count, percentage, or ratio numerator.
   --  @field Denom Ratio denominator (positive).
   type Constraint is record
      Kind  : Constraint_Kind := Length;
      Value : Natural := 0;
      Denom : Positive := 1;
   end record;

   --  Array of constraints in declaration order.
   type Constraint_Array is array (Positive range <>) of Constraint;
   --  Array of resulting segment rectangles, index-matched to constraints.
   type Rect_Array is array (Positive range <>) of Tui.Geometry.Rect;

   --  Fixed-cell constraint.
   --  @param Cells Number of cells.
   --  @return Length constraint.
   function Length (Cells : Natural) return Constraint;

   --  Percentage constraint.
   --  @param Percent Percentage of usable space (0 .. 100).
   --  @return Percentage constraint.
   function Percentage (Percent : Natural) return Constraint
     with Pre => Percent <= 100;

   --  Minimum-cell constraint.
   --  @param Cells Number of cells.
   --  @return Min constraint.
   function Min (Cells : Natural) return Constraint;

   --  Maximum-cell constraint.
   --  @param Cells Number of cells.
   --  @return Max constraint.
   function Max (Cells : Natural) return Constraint;

   --  Ratio constraint.
   --  @param Numerator Ratio numerator.
   --  @param Denominator Ratio denominator (positive).
   --  @return Ratio constraint.
   function Ratio
     (Numerator   : Natural;
      Denominator : Positive) return Constraint;

   --  Fill constraint.
   --  @param Weight Relative fill weight.
   --  @return Fill constraint.
   function Fill (Weight : Positive := 1) return Constraint;

   --  Splits Area into segments according to Constraints and Flex_Mode.
   --  @param Area Area to split.
   --  @param Constraints Segment constraints in declaration order.
   --  @param Direction Split axis.
   --  @param Spacing Cells between adjacent segments.
   --  @param Flex_Mode Distribution of leftover main-axis space.
   --  @return Segment rectangles indexed like Constraints.
   --  @exception Constraint_Error Raised when there are more than
   --     Max_Constraints constraints.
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
