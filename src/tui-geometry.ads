--  Geometry: cell coordinates and rectangles shared by buffers and layout.
--  Pure logic, no IO. SPARK candidate (M4). Right and Bottom are exclusive
--  bounds, matching ratatui's Rect semantics.

package Tui.Geometry is

   pragma Preelaborate (Tui.Geometry);

   type Coordinate is new Natural;

   type Rect is record
      X      : Coordinate := 0;
      Y      : Coordinate := 0;
      Width  : Coordinate := 0;
      Height : Coordinate := 0;
   end record;

   type Margin is record
      Horizontal : Natural := 0;
      Vertical   : Natural := 0;
   end record;

   function Right (R : Rect) return Coordinate is (R.X + R.Width);

   function Bottom (R : Rect) return Coordinate is (R.Y + R.Height);

   function Area (R : Rect) return Natural is
     (Natural (R.Width) * Natural (R.Height));

   function Is_Empty (R : Rect) return Boolean is
     (R.Width = 0 or else R.Height = 0);

   function Contains (R : Rect; X, Y : Coordinate) return Boolean is
     (X >= R.X and then X < Right (R)
      and then Y >= R.Y and then Y < Bottom (R));

   --  Shrinks each side by M.Horizontal / M.Vertical. Width and height
   --  saturate at zero; X and Y still move inward by the full margin.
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
           else Natural (R.Height) - 2 * M.Vertical));

   --  Grows each side by M.Horizontal / M.Vertical. X and Y saturate at
   --  zero instead of underflowing.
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
        Coordinate (Natural (R.Height) + 2 * M.Vertical));

end Tui.Geometry;