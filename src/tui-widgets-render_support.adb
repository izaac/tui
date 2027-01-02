package body Tui.Widgets.Render_Support is

   function Clamp_Ratio (Ratio : Float) return Float is
   begin
      if Ratio /= Ratio then
         return 0.0;
      elsif Ratio < 0.0 then
         return 0.0;
      elsif Ratio > 1.0 then
         return 1.0;
      else
         return Ratio;
      end if;
   end Clamp_Ratio;

   function Percent_Text
     (Ratio         : Float;
      Pad_Number_To : Natural := 0) return String
   is
      Whole : constant Natural :=
        Natural (Float'Floor (Ratio * 100.0 + 0.5));
      Img : constant String := Natural'Image (Whole);
      Number : constant String :=
        Img (Img'First + 1 .. Img'Last);
      Pad_Len : constant Natural :=
        (if Number'Length < Pad_Number_To
         then Pad_Number_To - Number'Length
         else 0);
      Pad : constant String (1 .. Pad_Len) := [others => ' '];
   begin
      return Pad & Number & "%";
   end Percent_Text;

   function Align_Offset
     (Align       : Tui.Text.Alignment;
      Container_W : Natural;
      Content_W   : Natural) return Natural
   is
   begin
      if Content_W >= Container_W then
         return 0;
      end if;
      case Align is
         when Tui.Text.Left =>
            return 0;
         when Tui.Text.Center =>
            return (Container_W - Content_W) / 2;
         when Tui.Text.Right =>
            return Container_W - Content_W;
      end case;
   end Align_Offset;

   function Align_Skip
     (Align       : Tui.Text.Alignment;
      Container_W : Natural;
      Content_W   : Natural) return Natural
   is
   begin
      if Content_W <= Container_W then
         return 0;
      end if;
      case Align is
         when Tui.Text.Left =>
            return 0;
         when Tui.Text.Center =>
            return (Content_W - Container_W) / 2;
         when Tui.Text.Right =>
            return Content_W - Container_W;
      end case;
   end Align_Skip;

   procedure Draw_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style)
   is
   begin
      if Glyph'Length in 1 .. 32
        and then Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y)
      then
         Tui.Buffer.Set
           (B, X, Y,
            (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String
               (Glyph),
             Style  => Style,
             Skip   => False));
      end if;
   end Draw_Glyph;

   procedure Draw_Glyph
     (B     : in out Tui.Buffer.Buffer;
      Clip  : Tui.Geometry.Rect;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style)
   is
      Cell_Clip : constant Tui.Geometry.Rect :=
        (X => X, Y => Y, Width => 1, Height => 1);
   begin
      if not Tui.Geometry.Contains (Clip, X, Y)
        or else not Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y)
      then
         return;
      end if;
      Tui.Buffer.Set_Line_Clipped
        (B, X, Y, Tui.Text.To_Line (Glyph, Style => Style),
         Clip => Cell_Clip, Max_Width => 1);
   end Draw_Glyph;

end Tui.Widgets.Render_Support;
