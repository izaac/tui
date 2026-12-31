--  Clear: resets an area of a buffer so overlays can draw over existing
--  content. Only the buffer intersection with Area is touched.

with Tui.Buffer;
with Tui.Geometry;

package Tui.Widgets.Clear is

   type Clear is new Widget with null record;

   overriding procedure Render
     (Self : Clear;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

end Tui.Widgets.Clear;
