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
with Tui.Widgets.LineGauge;

package body Test_LineGauge is
   use AUnit.Assertions;
   use Tui.Widgets.LineGauge;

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
         "LineGauge draws left label, gap and filled line");
      Register_Routine
        (T, Test_Clip_Custom_Size'Access,
         "LineGauge custom label, clipping and tiny sizes");
      Register_Routine
        (T, Test_Styles_And_Block'Access,
         "LineGauge styles and block inner area");
      Register_Routine
        (T, Test_Multi_Row_Only_Top'Access,
         "LineGauge draws only on the top inner row");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "LineGauge basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Styled'Access,
         "LineGauge block and style snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_LineGauge");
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
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Widgets.Draw (Make (Ratio => 0.43), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 1, 0)) = "4"
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = "3"
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "%",
              "default label is padded percentage on the left");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = " ",
              "one blank cell separates label and bar");
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 0))
              = Default_Filled_Symbol
              and then Sym (Tui.Buffer.Get (Buf, 10, 0))
                = Default_Filled_Symbol,
              "filled portion uses filled symbol");
      Assert (Sym (Tui.Buffer.Get (Buf, 11, 0))
              = Default_Unfilled_Symbol
              and then Sym (Tui.Buffer.Get (Buf, 19, 0))
                = Default_Unfilled_Symbol,
              "unfilled portion uses unfilled symbol");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Make (Ratio => 0.0), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 0)) = "0"
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "%"
              and then Sym (Tui.Buffer.Get (Buf, 5, 0))
                = Default_Unfilled_Symbol,
              "zero ratio has empty bar and padded label");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Make (Ratio => 1.0), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "1"
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "%"
              and then Sym (Tui.Buffer.Get (Buf, 19, 0))
                = Default_Filled_Symbol,
              "full ratio fills entire bar and shows 100 percent");
   end Test_Basic_Label;

   procedure Test_Clip_Custom_Size
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Widgets.Draw (Make (Ratio => 0.5, Label => "HP"), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "H"
              and then Sym (Tui.Buffer.Get (Buf, 1, 0)) = "P"
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = " ",
              "custom label followed by blank cell");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 0))
              = Default_Filled_Symbol
              and then Sym (Tui.Buffer.Get (Buf, 5, 0))
                = Default_Filled_Symbol
              and then Sym (Tui.Buffer.Get (Buf, 6, 0))
                = Default_Unfilled_Symbol,
              "bar starts after custom label and gap");

      declare
         Buf2 : Tui.Buffer.Buffer :=
           Tui.Buffer.Create ((X => 0, Y => 0, Width => 3,
                               Height => 1));
      begin
         Tui.Widgets.Draw (Make (Ratio => 0.43),
                           (X => 0, Y => 0, Width => 3, Height => 1),
                           Buf2);
         Assert (Sym (Tui.Buffer.Get (Buf2, 0, 0)) = " "
                 and then Sym (Tui.Buffer.Get (Buf2, 1, 0)) = "4"
                 and then Sym (Tui.Buffer.Get (Buf2, 2, 0)) = "3",
                 "narrow area clips label and omits bar");
      end;

      declare
         Buf3 : Tui.Buffer.Buffer :=
           Tui.Buffer.Create ((X => 0, Y => 0, Width => 2,
                               Height => 1));
      begin
         Tui.Widgets.Draw (Make (Ratio => 0.5, Label => "A"),
                           (X => 0, Y => 0, Width => 2, Height => 1),
                           Buf3);
         Assert (Sym (Tui.Buffer.Get (Buf3, 0, 0)) = "A"
                 and then Sym (Tui.Buffer.Get (Buf3, 1, 0)) = " ",
                 "label plus gap consumes narrow area");
      end;

      declare
         Full : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         Buf4 : Tui.Buffer.Buffer := Tui.Buffer.Create (Full);
      begin
         Tui.Buffer.Set_String (Buf4, 0, 0, "ZZZZZ");
         Tui.Widgets.Draw (Make (Ratio => 0.5),
                           (X => 0, Y => 0, Width => 0, Height => 1),
                           Buf4);
         Tui.Widgets.Draw (Make (Ratio => 0.5),
                           (X => 0, Y => 0, Width => 5, Height => 0),
                           Buf4);
         Assert (Sym (Tui.Buffer.Get (Buf4, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (Buf4, 4, 0)) = "Z",
                 "zero width or height leaves buffer untouched");
      end;
   end Test_Clip_Custom_Size;

   procedure Test_Styles_And_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Filled_St : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red), Bold => True);
      Unfilled_St : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Gray));
      Blk_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 18, Height => 3);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind => Tui.Widgets.Block.Rounded,
           Padding => (Horizontal => 1, Vertical => 0),
           Style => Base);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Blk_Area);
      Cell : Tui.Buffer.Cell;
   begin
      Tui.Widgets.Draw
        (Make (Ratio => 0.5, Label => "HP", Block => Blk,
               Style => Base, Filled_Style => Filled_St,
               Unfilled_Style => Unfilled_St),
         Blk_Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Top_Left),
              "line gauge block border drawn");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 1)) = "H"
              and then Sym (Tui.Buffer.Get (Buf, 3, 1)) = "P",
              "custom label drawn inside block padding");
      Cell := Tui.Buffer.Get (Buf, 2, 1);
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue,
              "label carries base style");
      Cell := Tui.Buffer.Get (Buf, 5, 1);
      Assert (Sym (Cell) = Default_Filled_Symbol
              and then Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Red
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue
              and then Tui.Style.Has
                (Cell.Style.Modifiers, Tui.Style.Bold),
              "filled cells use filled style patched over base");
      Cell := Tui.Buffer.Get (Buf, 10, 1);
      Assert (Sym (Cell) = Default_Unfilled_Symbol
              and then Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Gray
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue,
              "unfilled cells use unfilled style patched over base");
      Assert (Sym (Tui.Buffer.Get (Buf, 17, 1))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Vertical_Right),
              "block right border preserved");
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 0).Style.Modifiers,
                 Tui.Style.Reversed) = False,
              "default border style untouched");
   end Test_Styles_And_Block;

   procedure Test_Multi_Row_Only_Top
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Base : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Cell : Tui.Buffer.Cell;
   begin
      Tui.Widgets.Draw (Make (Ratio => 0.5, Style => Base), Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = "5"
              and then Sym (Tui.Buffer.Get (Buf, 5, 0))
                = Default_Filled_Symbol,
              "top row holds label and filled bar");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 1, 2)) = " ",
              "lower rows are cleared blank");
      Cell := Tui.Buffer.Get (Buf, 1, 1);
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue,
              "lower rows carry base style only");
      Cell := Tui.Buffer.Get (Buf, 7, 0);
      Assert (Sym (Cell) = Default_Unfilled_Symbol,
              "unfilled bar drawn on top row");
   end Test_Multi_Row_Only_Top;

   --  Snapshots

   Basic_LineGauge : constant LineGauge :=
     Make
       (Ratio => 0.43,
        Style => Make_Style (Fg => Named (Tui.Style.White)),
        Filled_Style => Make_Style
          (Fg => Named (Tui.Style.Light_Green), Bold => True),
        Unfilled_Style => Make_Style
          (Fg => Named (Tui.Style.Dark_Gray)));

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_LineGauge, R, B);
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
        ("snapshots/tui/linegauge_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/linegauge_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   Styled_LineGauge : constant LineGauge :=
     Make
       (Ratio => 0.72,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 1),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style =>
               Make_Style
                 (Fg => Named (Tui.Style.Light_Yellow),
                  Bold => True),
             Top_Title => "Download",
             Title_Align => Tui.Text.Center),
        Style => Make_Style
          (Fg => Named (Tui.Style.White),
           Bg => Named (Tui.Style.Black)),
        Filled_Style => Make_Style
          (Fg => Named (Tui.Style.Light_Green), Bold => True),
        Unfilled_Style =>
          Make_Style (Fg => Named (Tui.Style.Dark_Gray)));

   procedure Draw_Styled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Styled_LineGauge, R, B);
   end Draw_Styled;

   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 32, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/linegauge_styled.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/linegauge_styled.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Styled;

end Test_LineGauge;
