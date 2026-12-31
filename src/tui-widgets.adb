package body Tui.Widgets is

   procedure Draw
     (W    : Widget'Class;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
   begin
      Render (W, Area, B);
   end Draw;

end Tui.Widgets;
