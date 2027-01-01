--  Clear: resets an area of a buffer so overlays can draw over existing
--  content. Only the buffer intersection with Area is touched.

with Tui.Buffer;
with Tui.Geometry;

package Tui.Widgets.Clear is

   --  Widget that blanks its target area with default cells.
   type Clear is new Widget with null record;

   --  Clears the intersection of Area and B.
   --  @param Self Clear widget.
   --  @param Area Rectangle to clear.
   --  @param B Buffer to clear.
   overriding procedure Render
     (Self : Clear;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

end Tui.Widgets.Clear;
