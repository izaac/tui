--  Geometry: cell coordinates and rectangles shared by buffers and layout.
--  Pure logic, no IO. SPARK subset (M4, proved with prove.gpr). Right and
--  Bottom are exclusive bounds, matching ratatui's Rect semantics.

package Tui.Geometry is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Geometry);

   --  Coordinates, rectangles, and margin arithmetic.

   --  Cell coordinate axis value (column or row, zero-based).
   type Coordinate is new Natural;

   --  Cell rectangle in buffer coordinates; Right and Bottom are exclusive.
   --  @field X Left column.
   --  @field Y Top row.
   --  @field Width Number of columns.
   --  @field Height Number of rows.
   type Rect is record
      X      : Coordinate := 0;
      Y      : Coordinate := 0;
      Width  : Coordinate := 0;
      Height : Coordinate := 0;
   end record;

   --  Horizontal and vertical margin sizes in cells.
   --  @field Horizontal Cells removed or added on each horizontal side.
   --  @field Vertical Cells removed or added on each vertical side.
   type Margin is record
      Horizontal : Natural := 0;
      Vertical   : Natural := 0;
   end record;

   --  Exclusive right column of R (X + Width).
   --  @param R Rectangle to measure.
   --  @return X plus Width.
   function Right (R : Rect) return Coordinate is (R.X + R.Width)
     with Pre => R.X <= Coordinate'Last - R.Width;

   --  Exclusive bottom row of R (Y + Height).
   --  @param R Rectangle to measure.
   --  @return Y plus Height.
   function Bottom (R : Rect) return Coordinate is (R.Y + R.Height)
     with Pre => R.Y <= Coordinate'Last - R.Height;

   --  Number of cells in R (Width * Height).
   --  @param R Rectangle to measure.
   --  @return Cell count.
   function Area (R : Rect) return Natural is
     (Natural (R.Width) * Natural (R.Height))
     with Pre =>
       R.Height = 0 or else R.Width <= Coordinate'Last / R.Height;

   --  True when R has zero width or zero height.
   --  @param R Rectangle to test.
   --  @return True when either dimension is zero.
   function Is_Empty (R : Rect) return Boolean is
     (R.Width = 0 or else R.Height = 0);

   --  True when both exclusive bounds (Right and Bottom) fit in Coordinate.
   --  @param R Rectangle to test.
   --  @return True when X + Width and Y + Height do not overflow.
   function Bounds_Fit (R : Rect) return Boolean is
     (R.X <= Coordinate'Last - R.Width
      and then R.Y <= Coordinate'Last - R.Height);

   --  Intersection of A and B; disjoint or empty inputs give a zero rect.
   --  The result is empty exactly when the rectangles do not overlap.
   --  @param A First rectangle.
   --  @param B Second rectangle.
   --  @return Overlapping rectangle or zero-size empty rect.
   function Intersect (A, B : Rect) return Rect
     with Pre  => Bounds_Fit (A) and then Bounds_Fit (B),
          Post =>
            Bounds_Fit (Intersect'Result)
            and then
            (if Is_Empty (Intersect'Result) then
               Intersect'Result =
                 (X => 0, Y => 0, Width => 0, Height => 0)
             else
               Intersect'Result.X =
                 Coordinate'Max (A.X, B.X)
               and then Intersect'Result.Y =
                 Coordinate'Max (A.Y, B.Y)
               and then
               Intersect'Result.X + Intersect'Result.Width =
                 Coordinate'Min (A.X + A.Width, B.X + B.Width)
               and then
               Intersect'Result.Y + Intersect'Result.Height =
                 Coordinate'Min (A.Y + A.Height, B.Y + B.Height));

   --  True when (X, Y) lies inside R (right and bottom exclusive).
   --  @param R Rectangle to test.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   --  @return True when the point is inside R.
   function Contains (R : Rect; X, Y : Coordinate) return Boolean is
     (X >= R.X and then X < Right (R)
      and then Y >= R.Y and then Y < Bottom (R))
     with Pre =>
       R.X <= Coordinate'Last - R.Width
       and then R.Y <= Coordinate'Last - R.Height;

   --  Shrinks each side by M.Horizontal / M.Vertical. Width and height
   --  saturate at zero; X and Y still move inward by the full margin.
   --  @param R Rectangle to shrink.
   --  @param M Margin to apply.
   --  @return Inner rectangle.
   function Inner (R : Rect; M : Margin) return Rect is
     (X => R.X + Coordinate (M.Horizontal),
      Y => R.Y + Coordinate (M.Vertical),
      Width =>
        Coordinate
          (if M.Horizontal > Natural (R.Width) / 2 then 0
           else Natural (R.Width) - 2 * M.Horizontal),
      Height =>
        Coordinate
          (if M.Vertical > Natural (R.Height) / 2 then 0
           else Natural (R.Height) - 2 * M.Vertical))
     with Pre =>
       R.X <= Coordinate'Last - Coordinate (M.Horizontal)
       and then R.Y <= Coordinate'Last - Coordinate (M.Vertical);

   --  Grows each side by M.Horizontal / M.Vertical. X and Y saturate at
   --  zero instead of underflowing.
   --  @param R Rectangle to grow.
   --  @param M Margin to apply.
   --  @return Outer rectangle.
   function Outer (R : Rect; M : Margin) return Rect is
     (X =>
        (if Coordinate (M.Horizontal) > R.X then 0
         else R.X - Coordinate (M.Horizontal)),
      Y =>
        (if Coordinate (M.Vertical) > R.Y then 0
         else R.Y - Coordinate (M.Vertical)),
      Width =>
        Coordinate (Natural (R.Width) + 2 * M.Horizontal),
      Height =>
        Coordinate (Natural (R.Height) + 2 * M.Vertical))
     with Pre =>
       (M.Horizontal <= Natural'Last / 2
        and then
          Natural (R.Width) <= Natural'Last - 2 * M.Horizontal)
       and then
       (M.Vertical <= Natural'Last / 2
        and then
          Natural (R.Height) <= Natural'Last - 2 * M.Vertical);

end Tui.Geometry;