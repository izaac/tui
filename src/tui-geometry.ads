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

   function Right (R : Rect) return Coordinate is (R.X + R.Width);

   function Bottom (R : Rect) return Coordinate is (R.Y + R.Height);

   function Area (R : Rect) return Natural is
     (Natural (R.Width) * Natural (R.Height));

   function Is_Empty (R : Rect) return Boolean is
     (R.Width = 0 or else R.Height = 0);

   function Contains (R : Rect; X, Y : Coordinate) return Boolean is
     (X >= R.X and then X < Right (R)
      and then Y >= R.Y and then Y < Bottom (R));

end Tui.Geometry;