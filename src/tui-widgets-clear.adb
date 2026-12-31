package body Tui.Widgets.Clear is

   overriding procedure Render
     (Self : Clear;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      pragma Unreferenced (Self);
   begin
      Tui.Buffer.Clear_Area (B, Area);
   end Render;

end Tui.Widgets.Clear;
