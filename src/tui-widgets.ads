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

   --  When highlight spacing is reserved for a selection symbol. Shared by
   --  list and table style widgets.
   --  @enum Always Reserve symbol width even without a selection.
   --  @enum When_Selected Reserve symbol width only when selected.
   --  @enum Never Never reserve symbol width or draw the symbol.
   type Highlight_Spacing is (Always, When_Selected, Never);

   --  Base class for caller-owned widget state. Concrete state types derive
   --  from this tagged type (for example Tui.Widgets.State.List_State).
   --  Widgets receive state as class-wide in out and downcast with a tag
   --  test before touching concrete fields; a wrong state type raises
   --  Constraint_Error plus a clear message.
   type Widget_State is tagged null record;

   --  Abstract stateful widget. State lives with the caller and is passed in
   --  out on every render; widgets never store state internally.
   type StatefulWidget is interface;

   --  Draws the widget into Area of B using caller-owned State. The state
   --  parameter is class-wide so derived state types pass directly and may
   --  be updated (for example scroll offsets) during render. Implementations
   --  clip to Area and must not touch the terminal or POSIX state.
   --  @param Self Stateful widget instance.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   --  @param State Caller-owned state, class-wide.
   procedure Render
     (Self  : StatefulWidget;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class) is abstract;

   --  Class-wide dispatch helper, equivalent to Render (W, Area, B, State).
   --  @param W Stateful widget to draw.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   --  @param State Caller-owned state, class-wide.
   procedure Draw
     (W     : StatefulWidget'Class;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class);

end Tui.Widgets;
