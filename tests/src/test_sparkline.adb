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
with Tui.Widgets.Sparkline;

package body Test_Sparkline is
   use AUnit.Assertions;
   use Tui.Widgets.Sparkline;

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
        (T, Test_Basic_Scale'Access,
         "Sparkline scales values and maps zero max to lowest bar");
      Register_Routine
        (T, Test_Gaps_Clip_Direction'Access,
         "Sparkline gaps, clipping, direction and empty data");
      Register_Routine
        (T, Test_Block_Height_Style'Access,
         "Sparkline block, bottom row alignment and styles");
      Register_Routine
        (T, Test_Data_Wider_Than_Width'Access,
         "Sparkline keeps first width values in both directions");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Sparkline basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Styled'Access,
         "Sparkline block and style snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Sparkline");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Basic_Scale
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer;
      S : Sparkline := Make;
   begin
      for I in 1 .. 8 loop
         S := Add_Value (S, I);
      end loop;
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      for I in 1 .. 8 loop
         Assert (Sym (Tui.Buffer.Get
                        (Buf, Tui.Geometry.Coordinate (I - 1), 0))
                 = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (I)),
                 "value maps to matching bar level");
      end loop;
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 0)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 9, 0)) = " ",
              "unused columns stay blank");

      S := Make;
      S := Add_Value (S, 0);
      S := Add_Value (S, 0);
      S := Add_Value (S, 0);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1))
              and then Sym (Tui.Buffer.Get (Buf, 2, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1)),
              "zero max renders lowest bar rather than divide by zero");

      S := Make;
      S := Add_Value (S, 5);
      S := Add_Value (S, 10);
      S := Set_Max (S, 40);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1))
              and then Sym (Tui.Buffer.Get (Buf, 1, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (2)),
              "explicit max scales values down");
      S := Clear_Max (S);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4))
              and then Sym (Tui.Buffer.Get (Buf, 1, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (8)),
              "clear max restores automatic dataset max");

      S := Make;
      S := Add_Value (S, 100);
      S := Set_Max (S, 10);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (8)),
              "value above max clamps to full bar");

      declare
         Custom : constant Tui.Symbols.Bar_Array :=
           [others => Tui.Symbols.Bar_Full];
         Buf2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw
           (Set_Bar_Set (Add_Value (Make, 3), Custom), Area, Buf2);
         Assert (Sym (Tui.Buffer.Get (Buf2, 0, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Bar_Full),
                 "custom bar set glyphs used");
      end;
   end Test_Basic_Scale;

   procedure Test_Gaps_Clip_Direction
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer;
      S : Sparkline := Make;
   begin
      S := Add_Value (S, 2);
      S := Add_Absent (S);
      S := Add_Value (S, 4);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4))
              and then Sym (Tui.Buffer.Get (Buf, 2, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (8)),
              "present values around gap scaled");
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = " ",
              "gap renders blank");

      declare
         Absent_St : constant Tui.Style.Style :=
           Make_Style (Fg => Named (Tui.Style.Yellow), Bold => True);
         Buf2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
         Cell : Tui.Buffer.Cell;
      begin
         Tui.Widgets.Draw
           (Set_Absent_Style
              (Set_Absent_Glyph (S, "."), Absent_St),
            Area, Buf2);
         Cell := Tui.Buffer.Get (Buf2, 1, 0);
         Assert (Sym (Cell) = "."
                 and then Cell.Style.Fg.Set
                 and then Cell.Style.Fg.Value.Name
                   = Tui.Style.Yellow
                 and then Tui.Style.Has
                   (Cell.Style.Modifiers, Tui.Style.Bold),
                 "custom absent glyph and style");
      end;

      declare
         Clip_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 3, Height => 1);
         C : Sparkline := Make;
         CBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Clip_Area);
      begin
         for I in 1 .. 5 loop
            C := Add_Value (C, I);
         end loop;
         Tui.Widgets.Draw (C, Clip_Area, CBuf);
         Assert (Sym (Tui.Buffer.Get (CBuf, 0, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1))
                 and then Sym (Tui.Buffer.Get (CBuf, 1, 0))
                   = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (3))
                 and then Sym (Tui.Buffer.Get (CBuf, 2, 0))
                   = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4)),
                 "values clipped to area width");
      end;

      declare
         DC_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         R : Sparkline := Make;
         RBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (DC_Area);
      begin
         R := Add_Value (R, 1);
         R := Add_Value (R, 2);
         R := Add_Value (R, 3);
         R := Set_Direction (R, Right_To_Left);
         Tui.Widgets.Draw (R, DC_Area, RBuf);
         Assert (Sym (Tui.Buffer.Get (RBuf, 4, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (2))
                 and then Sym (Tui.Buffer.Get (RBuf, 3, 0))
                   = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (5))
                 and then Sym (Tui.Buffer.Get (RBuf, 2, 0))
                   = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (8)),
                 "right to left places first value at right edge");
         Assert (Sym (Tui.Buffer.Get (RBuf, 0, 0)) = " ",
                 "unused left columns stay blank");
      end;

      declare
         Empty_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 6, Height => 2);
         EBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Empty_Area);
      begin
         Tui.Buffer.Set_String (EBuf, 0, 0, "ZZZZZZ");
         Tui.Buffer.Set_String (EBuf, 0, 1, "ZZZZZZ");
         Tui.Widgets.Draw
           (Make (Style => Make_Style
                    (Bg => Named (Tui.Style.Blue))),
            Empty_Area, EBuf);
         Assert (Sym (Tui.Buffer.Get (EBuf, 0, 0)) = " "
                 and then Tui.Buffer.Get (EBuf, 0, 0).Style.Bg.Set
                 and then Tui.Buffer.Get (EBuf, 0, 0).Style.Bg.Value.Name
                   = Tui.Style.Blue,
                 "empty data clears area with base style");
         Assert (Sym (Tui.Buffer.Get (EBuf, 5, 1)) = " ",
                 "all rows of empty sparkline cleared");
      end;

      declare
         Full : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 1);
         ZBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Full);
      begin
         Tui.Buffer.Set_String (ZBuf, 0, 0, "ZZZZ");
         Tui.Widgets.Draw (Add_Value (Make, 1),
                           (X => 0, Y => 0, Width => 0, Height => 1),
                           ZBuf);
         Tui.Widgets.Draw (Add_Value (Make, 1),
                           (X => 0, Y => 0, Width => 4, Height => 0),
                           ZBuf);
         Assert (Sym (Tui.Buffer.Get (ZBuf, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (ZBuf, 3, 0)) = "Z",
                 "zero width or height leaves buffer untouched");
      end;
   end Test_Gaps_Clip_Direction;

   procedure Test_Block_Height_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Green),
                    Bg => Named (Tui.Style.Black));
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 7);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind => Tui.Widgets.Block.Rounded,
           Padding => (Horizontal => 1, Vertical => 1),
           Style => Base,
           Border_Style => Make_Style
             (Fg => Named (Tui.Style.Light_Cyan)));
      S : Sparkline := Make (Block => Blk, Style => Base);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Cell : Tui.Buffer.Cell;
   begin
      S := Add_Value (S, 1);
      S := Add_Value (S, 2);
      S := Add_Value (S, 3);
      S := Add_Value (S, 4);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Top_Left),
              "sparkline block border drawn");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 4))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (2))
              and then Sym (Tui.Buffer.Get (Buf, 5, 4))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (8)),
              "bars drawn on bottom inner row");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 2)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 6, 4)) = " ",
              "rows above bars and unused columns are blank");
      Cell := Tui.Buffer.Get (Buf, 2, 2);
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
              "inner area carries base style");
      Cell := Tui.Buffer.Get (Buf, 2, 4);
      Assert (Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name
                = Tui.Style.Light_Green
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
              "bar cells carry base style");
      Assert (Sym (Tui.Buffer.Get (Buf, 11, 4))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Vertical_Right),
              "block right border preserved");
      Assert (Sym (Tui.Buffer.Get (Buf, 11, 6))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Bottom_Right),
              "block bottom-right border preserved");
   end Test_Block_Height_Style;

   procedure Test_Data_Wider_Than_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 3, Height => 1);
      S : Sparkline := Make;
      Buf : Tui.Buffer.Buffer;
   begin
      for I in 1 .. 5 loop
         S := Add_Value (S, I);
      end loop;
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1))
              and then Sym (Tui.Buffer.Get (Buf, 1, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (3))
              and then Sym (Tui.Buffer.Get (Buf, 2, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4)),
              "left to right keeps first width values");

      S := Set_Direction (S, Right_To_Left);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (S, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (4))
              and then Sym (Tui.Buffer.Get (Buf, 1, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (3))
              and then Sym (Tui.Buffer.Get (Buf, 2, 0))
                = Tui.Symbols.Img (Tui.Symbols.Bar_Eighth (1)),
              "right to left keeps first width values at right");
   end Test_Data_Wider_Than_Width;

   --  Snapshots

   function Build_Basic return Sparkline is
      S : Sparkline :=
        Make (Style => Make_Style
                (Fg => Named (Tui.Style.Light_Green)));
   begin
      S := Add_Value (S, 1);
      S := Add_Value (S, 3);
      S := Add_Value (S, 5);
      S := Add_Value (S, 7);
      S := Add_Value (S, 8);
      S := Add_Value (S, 6);
      S := Add_Value (S, 4);
      S := Add_Value (S, 2);
      S := Add_Value (S, 0);
      S := Add_Absent (S);
      S := Add_Value (S, 2);
      S := Add_Value (S, 4);
      S := Add_Value (S, 6);
      S := Add_Value (S, 8);
      return S;
   end Build_Basic;

   Basic_Sparkline : constant Sparkline := Build_Basic;

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_Sparkline, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 1);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/sparkline_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/sparkline_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   function Build_Styled return Sparkline is
      S : Sparkline :=
        Make
          (Block =>
             Tui.Widgets.Block.Make
               (Kind => Tui.Widgets.Block.Rounded,
                Padding => (Horizontal => 1, Vertical => 1),
                Border_Style => Make_Style
                  (Fg => Named (Tui.Style.Light_Cyan)),
                Title_Style =>
                  Make_Style
                    (Fg => Named (Tui.Style.Light_Yellow),
                     Bold => True),
                Top_Title => "Sparkline",
                Title_Align => Tui.Text.Center),
           Style => Make_Style
             (Fg => Named (Tui.Style.Light_Green),
              Bg => Named (Tui.Style.Black)),
           Absent_Glyph =>
             Tui.Symbols.UTF8 (16#00B7#),
           Absent_Style => Make_Style
             (Fg => Named (Tui.Style.Dark_Gray)));
   begin
      S := Add_Value (S, 2);
      S := Add_Value (S, 4);
      S := Add_Value (S, 6);
      S := Add_Value (S, 8);
      S := Add_Absent (S);
      S := Add_Value (S, 7);
      S := Add_Value (S, 5);
      S := Add_Value (S, 3);
      S := Add_Value (S, 1);
      S := Add_Value (S, 0);
      S := Add_Value (S, 4);
      S := Add_Value (S, 8);
      return S;
   end Build_Styled;

   Styled_Sparkline : constant Sparkline := Build_Styled;

   procedure Draw_Styled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Styled_Sparkline, R, B);
   end Draw_Styled;

   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 28, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/sparkline_styled.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/sparkline_styled.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Styled;

end Test_Sparkline;
