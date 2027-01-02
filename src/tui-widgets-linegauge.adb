with Tui.Text;
with Tui.Unicode;
with Tui.Widgets.Render_Support;

package body Tui.Widgets.LineGauge is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;


   function Make
     (Ratio        : Float := 0.0;
      Label        : String := "";
      Block        : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Unfilled_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Symbol : String := Default_Filled_Symbol;
      Unfilled_Symbol : String := Default_Unfilled_Symbol) return LineGauge
   is
   begin
      return Result : LineGauge do
         Result.Ratio := Ratio;
         Result.Label := To_Unbounded_String (Label);
         Result.Has_Label := Label'Length > 0;
         Result.Block := Block;
         Result.Style := Style;
         Result.Filled_Style := Filled_Style;
         Result.Unfilled_Style := Unfilled_Style;
         Result.Filled_Symbol := To_Unbounded_String (Filled_Symbol);
         Result.Unfilled_Symbol := To_Unbounded_String
           (Unfilled_Symbol);
      end return;
   end Make;

   function Set_Ratio
     (Self : LineGauge; Ratio : Float) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Ratio := Ratio;
      return Result;
   end Set_Ratio;

   function Set_Label
     (Self : LineGauge; Label : String) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Label := To_Unbounded_String (Label);
      Result.Has_Label := Label'Length > 0;
      return Result;
   end Set_Label;

   function Clear_Label (Self : LineGauge) return LineGauge is
      Result : LineGauge := Self;
   begin
      Result.Label := Null_Unbounded_String;
      Result.Has_Label := False;
      return Result;
   end Clear_Label;

   function Set_Block
     (Self : LineGauge; Block : Tui.Widgets.Block.Block) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Filled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Filled_Style := Style;
      return Result;
   end Set_Filled_Style;

   function Set_Unfilled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Unfilled_Style := Style;
      return Result;
   end Set_Unfilled_Style;

   function Set_Filled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Filled_Symbol := To_Unbounded_String (Symbol);
      return Result;
   end Set_Filled_Symbol;

   function Set_Unfilled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge
   is
      Result : LineGauge := Self;
   begin
      Result.Unfilled_Symbol := To_Unbounded_String (Symbol);
      return Result;
   end Set_Unfilled_Symbol;

   overriding procedure Render
     (Self : LineGauge;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Ratio : constant Float :=
        Tui.Widgets.Render_Support.Clamp_Ratio (Self.Ratio);
      Base  : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Filled_St : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.Filled_Style);
      Unfilled_St : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.Unfilled_Style);
      Content : Tui.Geometry.Rect;
      W : Natural;
      Row_Y : Tui.Geometry.Coordinate;
      Label_Text : Unbounded_String;
      Label_W : Natural;
      Bar_Start : Natural;
      Bar_Len : Natural;
      Filled : Natural;
   begin
      if Tui.Widgets.Block.Has_Border (Self.Block) then
         Tui.Widgets.Draw (Self.Block, Area, B);
      end if;

      if Tui.Geometry.Is_Empty (Area) then
         return;
      end if;

      Content := Tui.Widgets.Block.Inner (Self.Block, Area);
      Tui.Buffer.Clear_Area (B, Content);
      Tui.Buffer.Set_Style (B, Content, Base);

      if Tui.Geometry.Is_Empty (Content) then
         return;
      end if;

      W := Natural (Content.Width);
      Row_Y := Content.Y;

      if Self.Has_Label then
         Label_Text := Self.Label;
      else
         Label_Text :=
           To_Unbounded_String
             (Tui.Widgets.Render_Support.Percent_Text
                (Ratio, Pad_Number_To => 3));
      end if;

      declare
         Text : constant String := To_String (Label_Text);
         Line : constant Tui.Text.Line :=
           Tui.Text.To_Line (Text, Style => Base);
      begin
         Label_W := Tui.Unicode.Display_Width (Text);
         if Label_W > 0 then
            Tui.Buffer.Set_Line
              (B, Content.X, Row_Y, Line, Max_Width => W);
         end if;
      end;

      Bar_Start := Label_W + 1;
      if Bar_Start >= W then
         return;
      end if;

      Bar_Len := W - Bar_Start;
      Filled := Natural (Float'Floor (Float (Bar_Len) * Ratio));
      if Filled > Bar_Len then
         Filled := Bar_Len;
      end if;

      for I in 0 .. Bar_Len - 1 loop
         declare
            X : constant Tui.Geometry.Coordinate :=
              Content.X + Tui.Geometry.Coordinate (Bar_Start + I);
         begin
            if I < Filled then
               Tui.Widgets.Render_Support.Draw_Glyph
                 (B, X, Row_Y, To_String (Self.Filled_Symbol),
                  Filled_St);
            else
               Tui.Widgets.Render_Support.Draw_Glyph
                 (B, X, Row_Y, To_String (Self.Unfilled_Symbol),
                  Unfilled_St);
            end if;
         end;
      end loop;
   end Render;

end Tui.Widgets.LineGauge;
