with AUnit;
with Tui.Buffer;
with Tui.Canvas;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Terminal;
with Tui.Testing;
with Tui.Text;

package body Test_Testing is

   function Make
     (Fg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Fg;
      Bg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Bg;
      Modifiers : Tui.Style.Modifier_Set := Tui.Style.No_Modifiers)
      return Tui.Style.Style
   is
     ((Fg        => Fg,
       Bg        => Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Modifiers));

   function Named
     (C : Tui.Style.Named_Color) return Tui.Style.Optional_Color
   is
     (Tui.Style.To_Optional (Tui.Style.Named (C)));

   function M (List : Tui.Style.Modifier) return Tui.Style.Modifier_Set
   is
     (Tui.Style.With_Modifier (Tui.Style.No_Modifiers, List));

   function Add
     (Set : Tui.Style.Modifier_Set;
      Item : Tui.Style.Modifier) return Tui.Style.Modifier_Set
   is
     (Tui.Style.With_Modifier (Set, Item));

   Header_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.Light_Cyan),
           Modifiers => M (Tui.Style.Bold));

   Green_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.Light_Green));

   procedure Put_Cell
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Natural;
      Sym   : String;
      Style : Tui.Style.Style)
   is
   begin
      Tui.Buffer.Set
        (B,
         Tui.Geometry.Coordinate (X),
         Tui.Geometry.Coordinate (Y),
         (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (Sym),
          Style  => Style,
          Skip   => False));
   end Put_Cell;

   procedure Draw_Hello (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      W : constant Natural := Natural (R.Width);
      H : constant Natural := Natural (R.Height);
      Top : String (1 .. W) := [others => '-'];
      Side : String (1 .. W) := [others => ' '];
      Bottom : String (1 .. W) := [others => '-'];
      Header : constant String := "TUI Snapshot";
      Label : constant String := "braille:";
      Line_W : constant Natural := 12;
      X0 : constant Natural := (W - Line_W) / 2;
      Glyph_X : constant Natural := X0 + Label'Length + 1;
      X_Pos : constant Natural := X0 + Line_W - 1;
      Cv : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Top (Top'First) := '+';
      Top (Top'Last) := '+';
      Bottom (Bottom'First) := '+';
      Bottom (Bottom'Last) := '+';
      Side (Side'First) := '|';
      Side (Side'Last) := '|';
      Tui.Buffer.Set_String (B, R.X, R.Y, Top);
      for Row in 1 .. H - 2 loop
         Tui.Buffer.Set_String
           (B, R.X, Tui.Geometry.Coordinate (Natural (R.Y) + Row),
            Side);
      end loop;
      Tui.Buffer.Set_String
        (B, R.X, Tui.Geometry.Coordinate (Natural (R.Y) + H - 1),
         Bottom);
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (X0), 3, Header, Header_Style);
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (X0), 5, Label, Green_Style);
      for Y in 0 .. 3 loop
         for X in 0 .. 1 loop
            Tui.Canvas.Set_Dot
              (Cv, Tui.Canvas.Dot_Size (X), Tui.Canvas.Dot_Size (Y));
         end loop;
      end loop;
      declare
         Glyph : constant String := Tui.Canvas.To_Cell (Cv, 1, 1);
      begin
         Put_Cell (B, Glyph_X, 5, Glyph, Green_Style);
      end;
      --  The trailing 'x' keeps the default style (no colour survived).
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (X_Pos), 5, "x",
         Tui.Style.Default_Style);
   end Draw_Hello;

   Reverse_Style : constant Tui.Style.Style :=
     Tui.Style.Patch
       (Tui.Style.Default_Style,
        Make (Fg => Tui.Style.To_Optional
                       (Tui.Style.Rgb (255, 0, 128)),
              Bg => Named (Tui.Style.Black),
              Modifiers => M (Tui.Style.Reversed)));

   Bold_Under_Style : constant Tui.Style.Style :=
     Tui.Style.Patch
       (Tui.Style.Default_Style,
        Make (Fg => Named (Tui.Style.Cyan),
              Bg => Named (Tui.Style.Black),
              Modifiers => Add (M (Tui.Style.Bold),
                                Tui.Style.Underlined)));

   Dim_Italic_Style : constant Tui.Style.Style :=
     Tui.Style.Patch
       (Tui.Style.Default_Style,
        Make (Fg => Tui.Style.To_Optional (Tui.Style.Indexed (196)),
              Bg => Tui.Style.To_Optional (Tui.Style.Indexed (17)),
              Modifiers => Add (M (Tui.Style.Italic),
                                Tui.Style.Dim)));

   Struck_Style : constant Tui.Style.Style :=
     Tui.Style.Patch
       (Tui.Style.Default_Style,
        Make (Fg => Named (Tui.Style.Light_Yellow),
              Bg => Tui.Style.To_Optional (Tui.Style.Indexed (255)),
              Modifiers => M (Tui.Style.Crossed_Out)));

   Both_Decor_Style : constant Tui.Style.Style :=
     Tui.Style.Patch
       (Tui.Style.Default_Style,
        Make (Fg => Tui.Style.To_Optional (Tui.Style.Indexed (232)),
              Modifiers => Add (M (Tui.Style.Underlined),
                                Tui.Style.Crossed_Out)));

   Amp_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.Light_Red),
           Modifiers => M (Tui.Style.Bold));

   Gray_Italic_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.Gray),
           Bg => Named (Tui.Style.Blue),
           Modifiers => M (Tui.Style.Italic));

   All_Mods_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.White),
           Bg => Tui.Style.To_Optional (Tui.Style.Rgb (0, 128, 64)),
           Modifiers =>
             Add (Add (Add (Add (M (Tui.Style.Bold), Tui.Style.Dim),
                            Tui.Style.Italic),
                       Tui.Style.Underlined),
                  Tui.Style.Crossed_Out));

   Indexed_Style : constant Tui.Style.Style :=
     Make (Fg => Tui.Style.To_Optional (Tui.Style.Indexed (46)),
           Bg => Named (Tui.Style.Dark_Gray));

   Reset_Style : constant Tui.Style.Style :=
     Make (Fg => Tui.Style.To_Optional (Tui.Style.Reset_Color),
           Bg => Tui.Style.To_Optional (Tui.Style.Reset_Color));

   Cube_Style : constant Tui.Style.Style :=
     Make (Fg => Named (Tui.Style.Light_Magenta),
           Bg => Tui.Style.To_Optional (Tui.Style.Indexed (16)));

   procedure Draw_Styles (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
   begin
      Put_Cell (B, 0, 0, "R", Reverse_Style);
      Put_Cell (B, 1, 0, "B", Bold_Under_Style);
      Put_Cell (B, 2, 0, "I", Dim_Italic_Style);
      Put_Cell (B, 3, 0, "C", Struck_Style);
      Put_Cell (B, 4, 0, "D", Both_Decor_Style);
      Put_Cell (B, 5, 0, "&", Amp_Style);
      Put_Cell (B, 0, 1, "G", Gray_Italic_Style);
      Put_Cell (B, 1, 1, "<", All_Mods_Style);
      Put_Cell (B, 2, 1, ">", Indexed_Style);
      Put_Cell (B, 3, 1, "S", Reset_Style);
      Put_Cell (B, 4, 1, "P", Cube_Style);
   end Draw_Styles;

   procedure Put_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Natural;
      G     : Tui.Symbols.Glyph;
      Style : Tui.Style.Style)
   is
   begin
      Tui.Buffer.Set_Span
        (B,
         Tui.Geometry.Coordinate (X),
         Tui.Geometry.Coordinate (Y),
         Tui.Text.To_Span (Tui.Symbols.Img (G), Style));
   end Put_Glyph;

   procedure Draw_Symbols (F : in out Tui.Terminal.Frame) is
      B     : Tui.Buffer.Buffer renames F.B.all;
      R     : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      X0    : constant Natural := Natural (R.X);
      Y0    : constant Natural := Natural (R.Y);
      W     : constant Natural := Natural (R.Width);
      H     : constant Natural := Natural (R.Height);
      Border_Style : constant Tui.Style.Style :=
        Make (Fg => Named (Tui.Style.Light_Cyan));
      Bar_Style : constant Tui.Style.Style :=
        Make (Fg => Named (Tui.Style.Yellow),
              Bg => Named (Tui.Style.Black));
      Patch_Style : constant Tui.Style.Style :=
        Make (Fg => Named (Tui.Style.Black),
              Bg => Named (Tui.Style.Yellow),
              Modifiers => M (Tui.Style.Bold));
      Line1 : Tui.Text.Line :=
        Tui.Text.To_Line ("Symbols ", Style => Header_Style);
      Line2 : Tui.Text.Line :=
        Tui.Text.To_Line ("box: ", Style => Green_Style);
      Line3 : Tui.Text.Line :=
        Tui.Text.To_Line ("clipped span", Style => Green_Style);
      Box_Glyphs : constant String :=
        Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Top_Left)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Horizontal_Top)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Top_Right)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Vertical_Right)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Bottom_Left)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Horizontal_Bottom)
        & Tui.Symbols.Img (Tui.Symbols.Border_Rounded.Bottom_Right);
   begin
      Put_Glyph (B, X0, Y0, Tui.Symbols.Border_Rounded.Top_Left,
                 Border_Style);
      for I in 1 .. W - 2 loop
         Put_Glyph (B, X0 + I, Y0,
                    Tui.Symbols.Border_Rounded.Horizontal_Top,
                    Border_Style);
      end loop;
      Put_Glyph (B, X0 + W - 1, Y0, Tui.Symbols.Border_Rounded.Top_Right,
                 Border_Style);
      for I in 1 .. H - 2 loop
         Put_Glyph (B, X0, Y0 + I,
                    Tui.Symbols.Border_Rounded.Vertical_Left,
                    Border_Style);
         Put_Glyph (B, X0 + W - 1, Y0 + I,
                    Tui.Symbols.Border_Rounded.Vertical_Right,
                    Border_Style);
      end loop;
      Put_Glyph (B, X0, Y0 + H - 1,
                 Tui.Symbols.Border_Rounded.Bottom_Left, Border_Style);
      for I in 1 .. W - 2 loop
         Put_Glyph (B, X0 + I, Y0 + H - 1,
                    Tui.Symbols.Border_Rounded.Horizontal_Bottom,
                    Border_Style);
      end loop;
      Put_Glyph (B, X0 + W - 1, Y0 + H - 1,
                 Tui.Symbols.Border_Rounded.Bottom_Right, Border_Style);

      Line1.Spans.Append (Tui.Text.To_Span ("rounded", Green_Style));
      Tui.Buffer.Set_Line
        (B, Tui.Geometry.Coordinate (X0 + 2),
         Tui.Geometry.Coordinate (Y0 + 2), Line1);
      Line2.Spans.Append (Tui.Text.To_Span (Box_Glyphs, Header_Style));
      Tui.Buffer.Set_Line
        (B, Tui.Geometry.Coordinate (X0 + 2),
         Tui.Geometry.Coordinate (Y0 + 3), Line2);
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (X0 + 2),
         Tui.Geometry.Coordinate (Y0 + 4), "bar:", Green_Style);
      for I in 0 .. 8 loop
         Put_Glyph (B, X0 + 7 + I, Y0 + 4,
                    Tui.Symbols.Bar_Eighth (I), Bar_Style);
      end loop;
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (X0 + 2),
         Tui.Geometry.Coordinate (Y0 + 5), "patched styled area");
      Tui.Buffer.Set_Style
        (B,
         (X => Tui.Geometry.Coordinate (X0 + 2),
          Y => Tui.Geometry.Coordinate (Y0 + 5),
          Width => 19, Height => 1),
         Patch_Style);
      Line3.Spans.Append (Tui.Text.To_Span (" tail", Header_Style));
      Tui.Buffer.Set_Line
        (B, Tui.Geometry.Coordinate (X0 + 2),
         Tui.Geometry.Coordinate (Y0 + 6), Line3, Max_Width => 12);
   end Draw_Symbols;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Hello_Box'Access, "hello box snapshot");
      Register_Routine (T, Test_Styles'Access, "style SVG snapshot");
      Register_Routine
        (T, Test_Symbols_Card'Access, "symbols card snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      (AUnit.Format ("Tui.Testing"));

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Hello_Box
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 10);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Hello'Access);
      Txt : constant String := Tui.Testing.To_Text (B);
      Svg : constant String := Tui.Testing.To_SVG (B);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/hello_box.txt", Txt);
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/hello_box.svg", Svg);
   end Test_Hello_Box;

   procedure Test_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 3);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styles'Access);
      Txt : constant String := Tui.Testing.To_Text (B);
      Svg : constant String := Tui.Testing.To_SVG (B);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/styles.txt", Txt);
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/styles.svg", Svg);
   end Test_Styles;

   procedure Test_Symbols_Card
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 8);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Symbols'Access);
      Txt : constant String := Tui.Testing.To_Text (B);
      Svg : constant String := Tui.Testing.To_SVG (B);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/symbols.txt", Txt);
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/symbols.svg", Svg);
   end Test_Symbols_Card;

end Test_Testing;
