with AUnit.Assertions;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Terminal;
with Tui.Testing;
with Tui.Text;
with Tui.Widgets;
with Tui.Widgets.Block;
with Tui.Widgets.Gauge;

package body Test_Gauge is
   use AUnit.Assertions;
   use Tui.Widgets.Gauge;

   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;

   function Make_Style
     (Fg   : Tui.Style.Optional_Color := Tui.Style.Default_Style.Fg;
      Bg   : Tui.Style.Optional_Color := Tui.Style.Default_Style.Bg;
      Bold : Boolean := False) return Tui.Style.Style
   is
      Mods : constant Tui.Style.Modifier_Set :=
        (if Bold
         then Tui.Style.With_Modifier
           (Tui.Style.No_Modifiers, Tui.Style.Bold)
         else Tui.Style.No_Modifiers);
   begin
      return
        (Fg        => Fg,
         Bg        => Bg,
         Underline => Tui.Style.Default_Style.Underline,
         Modifiers => Mods);
   end Make_Style;

   function Named
     (C : Tui.Style.Named_Color) return Tui.Style.Optional_Color
   is
     (Tui.Style.To_Optional (Tui.Style.Named (C)));

   function Sym (C : Tui.Buffer.Cell) return String is
     (Tui.Buffer.Symbol_Strings.To_String (C.Symbol));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Basic_Label'Access,
         "Gauge fills ratio and centers default percentage label");
      Register_Routine
        (T, Test_Clamp_And_Size'Access,
         "Gauge clamps ratio, clips and handles tiny sizes");
      Register_Routine
        (T, Test_Styles_Unicode_Block'Access,
         "Gauge styles, unicode partial cell, glyphs and block");
      Register_Routine
        (T, Test_Multi_Row_And_Label_Clip'Access,
         "Gauge fills all inner rows and clips centered label");
      Register_Routine
        (T, Test_Unicode_Eighth_Floor'Access,
         "Gauge unicode fill floors total eighths at thresholds");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Gauge basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Styled'Access,
         "Gauge block and style snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Gauge");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Basic_Label
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 1);
      Buf : Tui.Buffer.Buffer;
   begin
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Make (Ratio => 0.42), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 7, 0))
                = Default_Filled_Glyph,
              "filled cells use full block glyph");
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 0)) = "4"
              and then Sym (Tui.Buffer.Get (Buf, 9, 0)) = "2"
              and then Sym (Tui.Buffer.Get (Buf, 10, 0)) = "%",
              "default percentage label centered over bar");
      Assert (Sym (Tui.Buffer.Get (Buf, 11, 0))
              = Default_Empty_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 19, 0))
                = Default_Empty_Glyph,
              "empty cells use shade glyph");

      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 10,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => 0.0),
                        (X => 0, Y => 0, Width => 10, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Empty_Glyph,
              "zero ratio fills no cells");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = "0"
              and then Sym (Tui.Buffer.Get (Buf, 5, 0)) = "%",
              "zero ratio label is 0 percent centered");

      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 10,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => 1.0),
                        (X => 0, Y => 0, Width => 10, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 9, 0))
                = Default_Filled_Glyph,
              "full ratio fills every cell");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 0)) = "1"
              and then Sym (Tui.Buffer.Get (Buf, 4, 0)) = "0"
              and then Sym (Tui.Buffer.Get (Buf, 6, 0)) = "%",
              "full ratio label is 100 percent");
   end Test_Basic_Label;

   procedure Test_Clamp_And_Size
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Buf : Tui.Buffer.Buffer;
   begin
      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 10,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => 1.5),
                        (X => 0, Y => 0, Width => 10, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 9, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "1",
              "ratio above one clamps to full bar");

      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 10,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => -0.5, Label => "OK"),
                        (X => 0, Y => 0, Width => 10, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Empty_Glyph,
              "negative ratio clamps to zero fill");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = "O"
              and then Sym (Tui.Buffer.Get (Buf, 5, 0)) = "K",
              "custom label centered");

      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 2,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => 0.5),
                        (X => 0, Y => 0, Width => 2, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "5"
              and then Sym (Tui.Buffer.Get (Buf, 1, 0)) = "0",
              "label wider than bar is clipped to inner width");

      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 1,
                                Height => 1));
      Tui.Widgets.Draw (Make (Ratio => 0.5),
                        (X => 0, Y => 0, Width => 1, Height => 1), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "5",
              "minimal one cell gauge clips label to first cell");

      declare
         Big : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         ZBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Big);
      begin
         Tui.Buffer.Set_String (ZBuf, 0, 0, "ZZZZZ");
         Tui.Widgets.Draw (Make (Ratio => 0.5),
                           (X => 0, Y => 0, Width => 0, Height => 1),
                           ZBuf);
         Tui.Widgets.Draw (Make (Ratio => 0.5),
                           (X => 0, Y => 0, Width => 5, Height => 0),
                           ZBuf);
         Assert (Sym (Tui.Buffer.Get (ZBuf, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (ZBuf, 4, 0)) = "Z",
                 "zero width or height leaves buffer untouched");
      end;
   end Test_Clamp_And_Size;

   procedure Test_Styles_Unicode_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Gauge_St : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red),
                    Bg => Named (Tui.Style.Black));
      Label_St : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Yellow), Bold => True);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Cell : Tui.Buffer.Cell;
   begin
      Tui.Widgets.Draw
        (Make (Ratio => 0.5, Label => "OK", Style => Base,
               Gauge_Style => Gauge_St, Label_Style => Label_St),
         Area, Buf);
      Cell := Tui.Buffer.Get (Buf, 0, 0);
      Assert (Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Red
              and then Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
              "gauge style patches over base style");
      Cell := Tui.Buffer.Get (Buf, 4, 0);
      Assert (Sym (Cell) = "O"
              and then Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Yellow
              and then Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black
              and then Tui.Style.Has
                (Cell.Style.Modifiers, Tui.Style.Bold),
              "label style patches over gauge bar style");

      declare
         Buf2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw
           (Set_Filled_Glyph
              (Set_Empty_Glyph (Make (Ratio => 0.5), "."), "#"),
            Area, Buf2);
         Assert (Sym (Tui.Buffer.Get (Buf2, 0, 0)) = "#"
                 and then Sym (Tui.Buffer.Get (Buf2, 6, 0)) = ".",
                 "custom filled and empty glyphs used");
      end;

      declare
         Buf3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw
           (Set_Use_Unicode (Make (Ratio => 0.25)),
            Area, Buf3);
         Assert (Sym (Tui.Buffer.Get (Buf3, 0, 0))
                 = Default_Filled_Glyph
                 and then Sym (Tui.Buffer.Get (Buf3, 1, 0))
                   = Default_Filled_Glyph,
                 "unicode gauge fills full cells");
         Assert (Sym (Tui.Buffer.Get (Buf3, 2, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4)),
                 "unicode gauge uses partial block for fraction");
         Assert (Sym (Tui.Buffer.Get (Buf3, 3, 0)) = "2"
                 and then Sym (Tui.Buffer.Get (Buf3, 5, 0)) = "%",
                 "label drawn over partial bar");
      end;

      declare
         Blk_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 16, Height => 5);
         Blk : constant Tui.Widgets.Block.Block :=
           Tui.Widgets.Block.Make
             (Kind => Tui.Widgets.Block.Rounded,
              Padding => (Horizontal => 1, Vertical => 1),
              Style => Base);
         BBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Blk_Area);
      begin
         Tui.Widgets.Draw
           (Make (Ratio => 0.5, Block => Blk, Gauge_Style => Gauge_St),
            Blk_Area, BBuf);
         Assert (Sym (Tui.Buffer.Get (BBuf, 0, 0))
                 = Tui.Symbols.Img
                   (Tui.Symbols.Border_Rounded.Top_Left),
                 "gauge block border drawn");
         Assert (Sym (Tui.Buffer.Get (BBuf, 2, 2))
                 = Default_Filled_Glyph,
                 "gauge draws on first inner row after padding");
         Assert (Sym (Tui.Buffer.Get (BBuf, 6, 2)) = "5"
                 and then Sym (Tui.Buffer.Get (BBuf, 8, 2)) = "%",
                 "gauge label centered inside block inner area");
         Assert (Sym (Tui.Buffer.Get (BBuf, 13, 2))
                 = Default_Empty_Glyph,
                 "gauge bar clipped to block inner width");
         Assert (Sym (Tui.Buffer.Get (BBuf, 15, 2))
                 = Tui.Symbols.Img
                   (Tui.Symbols.Border_Rounded.Vertical_Right),
                 "block right border preserved");
         Cell := Tui.Buffer.Get (BBuf, 2, 2);
         Assert (Cell.Style.Bg.Set
                 and then Cell.Style.Bg.Value.Name = Tui.Style.Black
                 and then Cell.Style.Fg.Value.Name = Tui.Style.Red,
                 "block base style combined with gauge style");
      end;
   end Test_Styles_Unicode_Block;

   procedure Test_Multi_Row_And_Label_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Widgets.Draw (Make (Ratio => 0.5), Area, Buf);
      for Row in 0 .. 2 loop
         Assert (Sym (Tui.Buffer.Get
                        (Buf, 0, Tui.Geometry.Coordinate (Row)))
                 = Default_Filled_Glyph,
                 "filled cells drawn on every inner row");
         Assert (Sym (Tui.Buffer.Get
                        (Buf, 6, Tui.Geometry.Coordinate (Row)))
                 = Default_Empty_Glyph,
                 "empty cells drawn on every inner row");
      end loop;
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 4, 2))
                = Default_Filled_Glyph,
              "filled cells continue across non-label rows");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 1)) = "5"
              and then Sym (Tui.Buffer.Get (Buf, 4, 1)) = "0"
              and then Sym (Tui.Buffer.Get (Buf, 5, 1)) = "%",
              "label placed on middle inner row");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 3, 2))
                = Default_Filled_Glyph,
              "label only affects its centered row");

      declare
         Two_Rows : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 2);
         RBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Two_Rows);
      begin
         Tui.Widgets.Draw (Make (Ratio => 0.5), Two_Rows, RBuf);
         Assert (Sym (Tui.Buffer.Get (RBuf, 3, 1)) = "5"
                 and then Sym (Tui.Buffer.Get (RBuf, 3, 0))
                   = Default_Filled_Glyph,
                 "even height puts label on second inner row");
      end;

      declare
         Narrow : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 1);
         CBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Narrow);
      begin
         Tui.Widgets.Draw
           (Make (Ratio => 0.5, Label => "LONGER"), Narrow, CBuf);
         Assert (Sym (Tui.Buffer.Get (CBuf, 0, 0)) = "L"
                 and then Sym (Tui.Buffer.Get (CBuf, 1, 0)) = "O"
                 and then Sym (Tui.Buffer.Get (CBuf, 2, 0)) = "N"
                 and then Sym (Tui.Buffer.Get (CBuf, 3, 0)) = "G",
                 "long custom label clipped to inner width");
      end;

      declare
         Round_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         RBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Round_Area);
      begin
         Tui.Widgets.Draw
           (Make (Ratio => 0.3, Label => "X"), Round_Area, RBuf);
         Assert (Sym (Tui.Buffer.Get (RBuf, 1, 0))
                 = Default_Filled_Glyph
                 and then Sym (Tui.Buffer.Get (RBuf, 2, 0)) = "X"
                 and then Sym (Tui.Buffer.Get (RBuf, 3, 0))
                   = Default_Empty_Glyph,
                 "non-unicode fill rounds to nearest cell");
      end;
   end Test_Multi_Row_And_Label_Clip;

   procedure Test_Unicode_Eighth_Floor
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer;
   begin
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Set_Use_Unicode (Make (Ratio => 0.195, Label => "X")),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Filled_Glyph,
              "0.195 of width 10 has one full cell");
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (7)),
              "0.195 of width 10 has seven eighth partial cell");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 0))
              = Default_Empty_Glyph,
              "fractional rounding does not promote to a second full cell");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Set_Use_Unicode (Make (Ratio => 0.0124, Label => "X")),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Empty_Glyph,
              "just below one eighth floors to no fill");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Set_Use_Unicode (Make (Ratio => 0.0126, Label => "X")),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1))
              and then Sym (Tui.Buffer.Get (Buf, 1, 0))
                = Default_Empty_Glyph,
              "just above one eighth floors to eighth partial cell");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Set_Use_Unicode (Make (Ratio => 1.0, Label => "X")),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Default_Filled_Glyph
              and then Sym (Tui.Buffer.Get (Buf, 9, 0))
                = Default_Filled_Glyph,
              "unicode full ratio fills every cell with no partial");

      declare
         Full : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         ZBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Full);
      begin
         Tui.Buffer.Set_String (ZBuf, 0, 0, "ZZZZZ");
         Tui.Widgets.Draw
           (Set_Use_Unicode (Make (Ratio => 0.5)),
            (X => 0, Y => 0, Width => 0, Height => 1), ZBuf);
         Tui.Widgets.Draw
           (Set_Use_Unicode (Make (Ratio => 0.5)),
            (X => 0, Y => 0, Width => 5, Height => 0), ZBuf);
         Assert (Sym (Tui.Buffer.Get (ZBuf, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (ZBuf, 4, 0)) = "Z",
                 "unicode zero width or height leaves buffer untouched");
      end;
   end Test_Unicode_Eighth_Floor;

   --  Snapshots

   Basic_Gauge : constant Gauge :=
     Make
       (Ratio => 0.42,
        Gauge_Style => Make_Style
          (Fg => Named (Tui.Style.Light_Green),
           Bg => Named (Tui.Style.Black)),
        Label_Style => Make_Style
          (Fg => Named (Tui.Style.White), Bold => True));

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_Gauge, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 1);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/gauge_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/gauge_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   Styled_Gauge : constant Gauge :=
     Make
       (Ratio => 0.62,
        Use_Unicode => True,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 1),
             Style => Make_Style
               (Bg => Named (Tui.Style.Black)),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style =>
               Make_Style
                 (Fg => Named (Tui.Style.Light_Yellow),
                  Bold => True),
             Top_Title => "Progress",
             Title_Align => Tui.Text.Center),
        Style => Make_Style
          (Fg => Named (Tui.Style.White)),
        Gauge_Style => Make_Style
          (Fg => Named (Tui.Style.Light_Green),
           Bg => Named (Tui.Style.Dark_Gray), Bold => True),
        Label_Style =>
          Make_Style (Fg => Named (Tui.Style.White), Bold => True));

   procedure Draw_Styled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Styled_Gauge, R, B);
   end Draw_Styled;

   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 32, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/gauge_styled.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/gauge_styled.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Styled;

end Test_Gauge;
