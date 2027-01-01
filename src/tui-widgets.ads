--  Widgets: the Widget interface and a class-wide draw helper. Widgets
--  render into a caller-owned Buffer area and never perform terminal IO.

with Tui.Buffer;
with Tui.Geometry;

package Tui.Widgets is

   --  Abstract renderable widget.
   type Widget is interface;

   --  Draws the widget into Area of B. Implementations clip to the buffer
   --  and must not touch the terminal or POSIX state.
   --  @param Self Widget instance.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   procedure Render
     (Self : Widget;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer) is abstract;

   --  Class-wide dispatch helper, equivalent to Render (W, Area, B).
   --  @param W Widget to draw.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   procedure Draw
     (W    : Widget'Class;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

end Tui.Widgets;
