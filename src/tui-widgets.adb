package body Tui.Widgets is

   procedure Draw
     (W    : Widget'Class;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
   begin
      Render (W, Area, B);
   end Draw;

   procedure Draw
     (W     : StatefulWidget'Class;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class)
   is
   begin
      Render (W, Area, B, State);
   end Draw;

end Tui.Widgets;
