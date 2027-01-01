with Tui.Gauge_Math;
with Tui.Text;
with Tui.Unicode;

package body Tui.Widgets.Gauge is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;

   function Clamp_Ratio (Ratio : Float) return Float;
   function Percent_Text (Ratio : Float) return String;
   procedure Put_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style);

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

   function Percent_Text (Ratio : Float) return String is
      Whole : constant Natural :=
        Natural (Float'Floor (Ratio * 100.0 + 0.5));
      Img : constant String := Natural'Image (Whole);
   begin
      return Img (Img'First + 1 .. Img'Last) & "%";
   end Percent_Text;

   procedure Put_Glyph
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
   end Put_Glyph;

   function Make
     (Ratio       : Float := 0.0;
      Label       : String := "";
      Block       : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Gauge_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Label_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Glyph : String := Default_Filled_Glyph;
      Empty_Glyph  : String := Default_Empty_Glyph;
      Use_Unicode  : Boolean := False) return Gauge
   is
   begin
      return Result : Gauge do
         Result.Ratio := Ratio;
         Result.Label := To_Unbounded_String (Label);
         Result.Has_Label := Label'Length > 0;
         Result.Block := Block;
         Result.Style := Style;
         Result.Gauge_Style := Gauge_Style;
         Result.Label_Style := Label_Style;
         Result.Filled_Glyph := To_Unbounded_String (Filled_Glyph);
         Result.Empty_Glyph := To_Unbounded_String (Empty_Glyph);
         Result.Use_Unicode := Use_Unicode;
      end return;
   end Make;

   function Set_Ratio (Self : Gauge; Ratio : Float) return Gauge is
      Result : Gauge := Self;
   begin
      Result.Ratio := Ratio;
      return Result;
   end Set_Ratio;

   function Set_Label (Self : Gauge; Label : String) return Gauge is
      Result : Gauge := Self;
   begin
      Result.Label := To_Unbounded_String (Label);
      Result.Has_Label := Label'Length > 0;
      return Result;
   end Set_Label;

   function Clear_Label (Self : Gauge) return Gauge is
      Result : Gauge := Self;
   begin
      Result.Label := Null_Unbounded_String;
      Result.Has_Label := False;
      return Result;
   end Clear_Label;

   function Set_Block
     (Self : Gauge; Block : Tui.Widgets.Block.Block) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Gauge_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Gauge_Style := Style;
      return Result;
   end Set_Gauge_Style;

   function Set_Label_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Label_Style := Style;
      return Result;
   end Set_Label_Style;

   function Set_Filled_Glyph
     (Self : Gauge; Glyph : String) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Filled_Glyph := To_Unbounded_String (Glyph);
      return Result;
   end Set_Filled_Glyph;

   function Set_Empty_Glyph
     (Self : Gauge; Glyph : String) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Empty_Glyph := To_Unbounded_String (Glyph);
      return Result;
   end Set_Empty_Glyph;

   function Set_Use_Unicode
     (Self : Gauge; Enabled : Boolean := True) return Gauge
   is
      Result : Gauge := Self;
   begin
      Result.Use_Unicode := Enabled;
      return Result;
   end Set_Use_Unicode;

   overriding procedure Render
     (Self : Gauge;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Ratio : constant Float := Clamp_Ratio (Self.Ratio);
      Base  : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Bar_Style : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.Gauge_Style);
      Content : Tui.Geometry.Rect;
      W : Natural;
      Filled_W : Float;
      Filled_Count : Natural;
      Partial_Level : Natural := 0;
      Label_Text : Unbounded_String;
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
      Filled_W := Float (W) * Ratio;
      if Self.Use_Unicode then
         declare
            Total_Eighths : constant Natural :=
              Natural (Float'Floor (Ratio * Float (W) * 8.0));
            Clamped : constant Long_Long_Integer :=
              Tui.Gauge_Math.Clamp_Eighths
                (Long_Long_Integer (Total_Eighths),
                 Tui.Gauge_Math.Max_Eighths (W));
            Clamped_N : constant Natural := Natural (Clamped);
         begin
            Filled_Count := Tui.Gauge_Math.Full_Cells (Clamped_N);
            Partial_Level := Tui.Gauge_Math.Partial_Level (Clamped_N);
         end;
      else
         Filled_Count :=
           Tui.Gauge_Math.Clamp_Cells
             (Natural (Float'Floor (Filled_W + 0.5)), W);
      end if;

      for Row_Off in 0 .. Natural (Content.Height) - 1 loop
         declare
            Row_Y : constant Tui.Geometry.Coordinate :=
              Content.Y + Tui.Geometry.Coordinate (Row_Off);
         begin
            for I in 0 .. W - 1 loop
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    Content.X + Tui.Geometry.Coordinate (I);
               begin
                  if I < Filled_Count then
                     Put_Glyph
                       (B, X, Row_Y, To_String (Self.Filled_Glyph),
                        Bar_Style);
                  elsif Partial_Level in 1 .. 7
                    and then I = Filled_Count
                  then
                     Put_Glyph
                       (B, X, Row_Y,
                        Tui.Symbols.Img
                          (Tui.Symbols.Bar_Eighth (Partial_Level)),
                        Bar_Style);
                  else
                     Put_Glyph
                       (B, X, Row_Y, To_String (Self.Empty_Glyph),
                        Bar_Style);
                  end if;
               end;
            end loop;
         end;
      end loop;

      if Self.Has_Label then
         Label_Text := Self.Label;
      else
         Label_Text :=
           To_Unbounded_String (Percent_Text (Ratio));
      end if;

      declare
         Text : constant String := To_String (Label_Text);
         Label_W : constant Natural :=
           Tui.Unicode.Display_Width (Text);
         Clamped_W : Natural;
         Offset : Natural;
         Label_Row : constant Tui.Geometry.Coordinate :=
           Content.Y + Tui.Geometry.Coordinate
             (Natural (Content.Height) / 2);
         L : constant Tui.Text.Line :=
           Tui.Text.To_Line
             (Text,
              Style =>
                Tui.Style.Patch (Bar_Style, Self.Label_Style));
      begin
         Tui.Gauge_Math.Center_Label (W, Label_W, Clamped_W, Offset);
         if Clamped_W > 0 then
            Tui.Buffer.Set_Line
              (B,
               Content.X + Tui.Geometry.Coordinate (Offset),
               Label_Row, L, Max_Width => Clamped_W);
         end if;
      end;
   end Render;

end Tui.Widgets.Gauge;
