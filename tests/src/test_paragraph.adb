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
with Tui.Widgets.Paragraph;
with Tui.Wrap;

package body Test_Paragraph is
   use AUnit.Assertions;
   use Tui.Widgets.Paragraph;

   use type Tui.Geometry.Coordinate;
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

   function Red_Style return Tui.Style.Style is
     (Make_Style (Fg => Named (Tui.Style.Red)));

   function Green_Style return Tui.Style.Style is
     (Make_Style (Fg => Named (Tui.Style.Light_Green)));

   function Base_Blue return Tui.Style.Style is
     (Make_Style (Bg => Named (Tui.Style.Blue)));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Basic_Styles'Access,
         "Paragraph draws styled text and base style");
      Register_Routine
        (T, Test_Empty_Clears'Access,
         "Paragraph clears content area with base style");
      Register_Routine
        (T, Test_Alignment_Rules'Access,
         "Paragraph alignment precedence");
      Register_Routine
        (T, Test_Wrap_Render'Access,
         "Paragraph wraps Trim and No_Trim");
      Register_Routine
        (T, Test_Scroll_And_Clip'Access,
         "Paragraph scroll and clipping");
      Register_Routine
        (T, Test_Block_Base_Style_Layers'Access,
         "Paragraph base style layers over block style");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Paragraph basic styled block snapshot");
      Register_Routine
        (T, Test_Snapshot_Alignment'Access,
         "Paragraph alignment snapshot");
      Register_Routine
        (T, Test_Snapshot_Wrap'Access,
         "Paragraph wrap trim snapshot");
      Register_Routine
        (T, Test_Snapshot_Wide'Access,
         "Paragraph wide and combining snapshot");
      Register_Routine
        (T, Test_Snapshot_Scroll'Access,
         "Paragraph scroll snapshot");
      Register_Routine
        (T, Test_Snapshot_Clip'Access,
         "Paragraph narrow clip snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Paragraph");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Basic_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 3);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Txt : Tui.Text.Text := Tui.Text.To_Text ("ab");
      P : Paragraph;
      Base : constant Tui.Style.Style := Base_Blue;
   begin
      Tui.Buffer.Set_String (Buf, 0, 0, "XXXXXXXX");
      Tui.Buffer.Set_String (Buf, 0, 1, "XXXXXXXX");
      Tui.Buffer.Set_String (Buf, 0, 2, "XXXXXXXX");
      Txt.Lines (1).Spans (1).Style := Red_Style;
      P := Make (Content => Txt, Style => Base);

      Tui.Widgets.Draw (P, (X => 0, Y => 0, Width => 4, Height => 2), Buf);

      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 1, 0)) = "b",
              "text glyphs written");
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Value.Name
                = Tui.Style.Red,
              "span style applied");
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "base style background combined with span");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 0)) = " "
              and then Tui.Buffer.Get (Buf, 2, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 2, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "cleared rest of content area has base background");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = " ",
              "second row cleared to blank");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = "X"
              and then Sym (Tui.Buffer.Get (Buf, 0, 2)) = "X",
              "cells outside widget area untouched");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 2)) = "X",
              "outside area bottom-right untouched");
   end Test_Basic_Styles;

   procedure Test_Empty_Clears
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 6, Height => 3);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      P : constant Paragraph :=
        Make (Content => Tui.Text.Empty_Text,
              Style => Make_Style (Bg => Named (Tui.Style.Blue)));
   begin
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 2, "ZZZZZZ");

      Tui.Widgets.Draw
        (P, (X => 1, Y => 1, Width => 4, Height => 1), Buf);

      Assert (Sym (Tui.Buffer.Get (Buf, 1, 1)) = " "
              and then not Tui.Buffer.Get (Buf, 1, 1).Skip,
              "empty paragraph clears content area to blank");
      Assert (Tui.Buffer.Get (Buf, 4, 1).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 4, 1).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "cleared area carries base style");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = "Z"
              and then Sym (Tui.Buffer.Get (Buf, 5, 1)) = "Z"
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = "Z",
              "cells outside area untouched");
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = "Z"
              and then Sym (Tui.Buffer.Get (Buf, 1, 2)) = "Z",
              "rows outside area untouched");
   end Test_Empty_Clears;

   procedure Test_Alignment_Rules
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Txt : Tui.Text.Text := Tui.Text.Empty_Text;
      L1 : constant Tui.Text.Line :=
        Tui.Text.To_Line ("ab", Align => Tui.Text.Left);
      L2 : constant Tui.Text.Line :=
        Tui.Text.To_Line ("ab", Align => Tui.Text.Center);
      L3 : constant Tui.Text.Line :=
        Tui.Text.To_Line ("ab", Align => Tui.Text.Right);
      Buf : Tui.Buffer.Buffer;
      P : Paragraph;
   begin
      Tui.Text.Push_Line (Txt, L1);
      Tui.Text.Push_Line (Txt, L2);
      Tui.Text.Push_Line (Txt, L3);

      P := Make (Content => Txt);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "a",
              "left aligned line starts at x 0");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 1)) = "a",
              "center aligned line starts at x 4");
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 2)) = "a",
              "right aligned line starts at x 8");

      Txt.Align := Tui.Text.Center;
      P := Make (Content => Txt);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = "a",
              "Text alignment used when line is default Left");
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 2)) = "a",
              "non-Left line alignment beats Text alignment");

      P := Set_Alignment (Make (Content => Txt), Tui.Text.Right);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 0)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 8, 1)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 8, 2)) = "a",
              "paragraph alignment overrides every line");

      P := Clear_Alignment (P);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = "a",
              "Clear_Alignment restores text alignment fallback");
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 2)) = "a",
              "Clear_Alignment restores line alignment");
   end Test_Alignment_Rules;

   procedure Test_Wrap_Render
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 3);
      Txt : constant Tui.Text.Text :=
        Tui.Text.To_Text ("hello world");
      P_Trim : constant Paragraph :=
        Make (Content => Txt, Wrap_Mode => Tui.Wrap.Trim);
      P_No : constant Paragraph :=
        Make (Content => Txt, Wrap_Mode => Tui.Wrap.No_Trim);
      Buf : Tui.Buffer.Buffer;
   begin
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P_Trim, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "h"
              and then Sym (Tui.Buffer.Get (Buf, 4, 0)) = "o",
              "trim first line hello");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = "w",
              "trim second line starts with world");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 2)) = " ",
              "unused row cleared");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P_No, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "h"
              and then Sym (Tui.Buffer.Get (Buf, 4, 0)) = "o",
              "no-trim first line hello");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 1, 1)) = "w",
              "no-trim keeps leading space on wrapped line");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 2)) = "d",
              "no-trim third line d");
   end Test_Wrap_Render;

   procedure Test_Scroll_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 2);
      Txt : constant Tui.Text.Text :=
        Tui.Text.To_Text
          ("0123456789" & ASCII.LF & "abcdefghij" & ASCII.LF
           & "klmnopqrst");
      P : Paragraph;
      Buf : Tui.Buffer.Buffer;
      Wide_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 1);
      Wide_Txt : constant Tui.Text.Text :=
        Tui.Text.To_Text ("1234" & Tui.Symbols.UTF8 (16#4E16#));
      Wide_P : constant Paragraph :=
        Make (Content => Wide_Txt, Wrap_Mode => Tui.Wrap.None);
   begin
      P := Set_Scroll (Make (Content => Txt), Row => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 9, 0)) = "j",
              "scroll row 1 shows second line");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = "k"
              and then Sym (Tui.Buffer.Get (Buf, 9, 1)) = "t",
              "scroll row shows third line next");

      P := Set_Scroll (Make (Content => Txt), Row => 1, Col => 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "d"
              and then Sym (Tui.Buffer.Get (Buf, 6, 0)) = "j",
              "scroll col 3 cuts first three columns");
      Assert (Sym (Tui.Buffer.Get (Buf, 7, 0)) = " ",
              "columns past scrolled line cleared");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = "n",
              "second scrolled line starts at column 3");

      P := Set_Scroll (Make (Content => Txt), Row => 9);
      Buf := Tui.Buffer.Create (Area);
      Tui.Buffer.Set_String (Buf, 0, 0, "XXXXXXXXXX");
      Tui.Widgets.Draw (P, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 9, 1)) = " ",
              "scroll past end clears content area");

      Buf := Tui.Buffer.Create (Wide_Area);
      Tui.Widgets.Draw (Wide_P, Wide_Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0)) = " "
              and then not Tui.Buffer.Get (Buf, 4, 0).Skip,
              "wide glyph at clip edge leaves blank cell");

      declare
         Block_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 3);
         BP : constant Paragraph :=
           Make
             (Content => Tui.Text.To_Text ("abcdefgh"),
              Block =>
                Tui.Widgets.Block.Make
                  (Kind => Tui.Widgets.Block.Plain));
         BBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Block_Area);
      begin
         Tui.Widgets.Draw (BP, Block_Area, BBuf);
         Assert (Sym (Tui.Buffer.Get (BBuf, 1, 1)) = "a"
                 and then Sym (Tui.Buffer.Get (BBuf, 3, 1)) = "c",
                 "block content clips to inner width");
         Assert (Sym (Tui.Buffer.Get (BBuf, 4, 1))
                 = Tui.Symbols.Img (Tui.Symbols.Border_Plain.Vertical_Right),
                 "paragraph does not overwrite block right border");
      end;
   end Test_Scroll_And_Clip;

   procedure Test_Block_Base_Style_Layers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 5);
      Block_Style : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Para_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red));
      Content_Style : constant Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Make_Style (Bg => Named (Tui.Style.Black)),
           Tui.Style.Bold);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind    => Tui.Widgets.Block.Plain,
           Padding => (Horizontal => 1, Vertical => 1),
           Style   => Block_Style);
      Txt : Tui.Text.Text := Tui.Text.To_Text ("ab");
      P : Paragraph;
      Buf : Tui.Buffer.Buffer;
      Cell : Tui.Buffer.Cell;
   begin
      Txt.Style := Content_Style;
      P := Make (Content => Txt, Style => Para_Style, Block => Blk);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (P, Area, Buf);

      Assert (Sym (Tui.Buffer.Get (Buf, 1, 1)) = ""
              or else Sym (Tui.Buffer.Get (Buf, 1, 1)) = " ",
              "block padding cell stays blank");
      Cell := Tui.Buffer.Get (Buf, 1, 1);
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue
              and then not Cell.Style.Fg.Set,
              "block padding carries block style only");

      Cell := Tui.Buffer.Get (Buf, 4, 2);
      Assert (Sym (Cell) = " ",
              "blank content cell after text is space");
      Assert (Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Red,
              "blank content cell carries paragraph style");
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
              "blank content cell carries Content.Style background");
      Assert (Tui.Style.Has (Cell.Style.Modifiers, Tui.Style.Bold),
              "blank content cell carries Content.Style modifier");

      Buf := Tui.Buffer.Create (Area);
      Txt.Lines.Clear;
      Txt.Style := Content_Style;
      P := Make (Content => Txt, Style => Para_Style, Block => Blk);
      Tui.Widgets.Draw (P, Area, Buf);
      Cell := Tui.Buffer.Get (Buf, 2, 2);
      Assert (Sym (Cell) = " " and then Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Red
              and then Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Black
              and then Tui.Style.Has (Cell.Style.Modifiers, Tui.Style.Bold),
              "empty text clears content area with layered base style");
   end Test_Block_Base_Style_Layers;

   --  Snapshots

   function Build_Basic_Text return Tui.Text.Text is
      Txt : Tui.Text.Text := Tui.Text.Empty_Text;
      L1 : Tui.Text.Line :=
        Tui.Text.To_Line
          ("Styled ", Style => Make_Style
             (Fg => Named (Tui.Style.Light_Yellow), Bold => True));
      L2 : Tui.Text.Line :=
        Tui.Text.To_Line
          ("line two ", Style => Green_Style);
      L3 : constant Tui.Text.Line := Tui.Text.To_Line ("");
      L4 : constant Tui.Text.Line :=
        Tui.Text.To_Line
          ("done", Style => Make_Style (Fg => Named (Tui.Style.White)));
   begin
      L1.Spans.Append
        (Tui.Text.To_Span
           ("paragraph",
            Tui.Style.With_Modifier
              (Make_Style (Fg => Named (Tui.Style.Light_Cyan)),
               Tui.Style.Underlined)));
      L2.Spans.Append
        (Tui.Text.To_Span
           ("with style", Make_Style
              (Fg => Named (Tui.Style.Light_Red), Bold => True)));
      Tui.Text.Push_Line (Txt, L1);
      Tui.Text.Push_Line (Txt, L2);
      Tui.Text.Push_Line (Txt, L3);
      Tui.Text.Push_Line (Txt, L4);
      return Txt;
   end Build_Basic_Text;

   Basic_Paragraph : constant Paragraph :=
     Make
       (Content => Build_Basic_Text,
        Style => Base_Blue,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 1),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "Note",
             Title_Align => Tui.Text.Center));

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_Paragraph, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 8);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   function Build_Align_Text return Tui.Text.Text is
      Txt : Tui.Text.Text := Tui.Text.Empty_Text;
   begin
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Left aligned", Style => Green_Style, Align => Tui.Text.Left));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Centered", Style => Make_Style
              (Fg => Named (Tui.Style.Light_Cyan)),
            Align => Tui.Text.Center));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Right aligned", Style => Make_Style
              (Fg => Named (Tui.Style.Light_Yellow)),
            Align => Tui.Text.Right));
      Txt.Align := Tui.Text.Center;
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Text centered", Style => Make_Style
              (Fg => Named (Tui.Style.White)),
            Align => Tui.Text.Left));
      return Txt;
   end Build_Align_Text;

   Align_Paragraph : constant Paragraph :=
     Make (Content => Build_Align_Text);

   procedure Draw_Align (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Align_Paragraph, R, B);
   end Draw_Align;

   procedure Test_Snapshot_Alignment
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 36, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Align'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_align.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_align.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Alignment;

   Wrap_Source : constant Tui.Text.Text :=
     Tui.Text.To_Text ("  alpha beta gamma delta");

   Wrap_Trim_Paragraph : constant Paragraph :=
     Make
       (Content => Wrap_Source,
        Wrap_Mode => Tui.Wrap.Trim,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 0),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "Trim",
             Title_Align => Tui.Text.Center));

   Wrap_No_Paragraph : constant Paragraph :=
     Make
       (Content => Wrap_Source,
        Wrap_Mode => Tui.Wrap.No_Trim,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 0),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "No trim",
             Title_Align => Tui.Text.Center));

   procedure Draw_Wrap (F : in out Tui.Terminal.Frame) is
      B  : Tui.Buffer.Buffer renames F.B.all;
      R  : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      LW : constant Tui.Geometry.Coordinate := R.Width / 2;
      Left  : constant Tui.Geometry.Rect :=
        (X => R.X, Y => R.Y, Width => LW, Height => R.Height);
      Right : constant Tui.Geometry.Rect :=
        (X => R.X + LW, Y => R.Y,
         Width => R.Width - LW, Height => R.Height);
   begin
      Tui.Widgets.Draw (Wrap_Trim_Paragraph, Left, B);
      Tui.Widgets.Draw (Wrap_No_Paragraph, Right, B);
   end Draw_Wrap;

   procedure Test_Snapshot_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 44, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Wrap'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_wrap.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_wrap.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Wrap;

   function Build_Wide_Text return Tui.Text.Text is
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Jie   : constant String := Tui.Symbols.UTF8 (16#754C#);
      Zhong : constant String := Tui.Symbols.UTF8 (16#4E2D#);
      Grin  : constant String := Tui.Symbols.UTF8 (16#1F600#);
      Rocket : constant String := Tui.Symbols.UTF8 (16#1F680#);
      Acute : constant String := Tui.Symbols.UTF8 (16#0301#);
      Txt : Tui.Text.Text := Tui.Text.Empty_Text;
   begin
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("CJK: " & Shi & Jie & " wide",
            Style => Green_Style));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Emoji: " & Grin & Rocket,
            Style => Make_Style
              (Fg => Named (Tui.Style.Light_Yellow))));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("Accent: e" & Acute & " cafe" & Acute,
            Style => Make_Style
              (Fg => Named (Tui.Style.Light_Cyan)),
            Align => Tui.Text.Center));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           (Zhong & Shi & " right",
            Style => Make_Style
              (Fg => Named (Tui.Style.Light_Red)),
            Align => Tui.Text.Right));
      return Txt;
   end Build_Wide_Text;

   Wide_Paragraph : constant Paragraph :=
     Make
       (Content => Build_Wide_Text,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 0),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "Wide",
             Title_Align => Tui.Text.Center));

   procedure Draw_Wide (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Wide_Paragraph, R, B);
   end Draw_Wide;

   procedure Test_Snapshot_Wide
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 32, Height => 7);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Wide'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_wide.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_wide.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Wide;

   Scroll_Paragraph : constant Paragraph :=
     Make
       (Content => Tui.Text.To_Text
          ("line-zero-abcdefghij" & ASCII.LF
           & "line-one-klmnopqrst" & ASCII.LF
           & "line-two-uvwxyz0123" & ASCII.LF
           & "line-three-456789" & ASCII.LF
           & "line-four-tail"),
        Wrap_Mode => Tui.Wrap.None,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 0),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "Scroll",
             Title_Align => Tui.Text.Center));

   Scroll_Scrolled : constant Paragraph :=
     Set_Scroll (Scroll_Paragraph, Row => 1, Col => 3);

   procedure Draw_Scroll (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Scroll_Scrolled, R, B);
   end Draw_Scroll;

   procedure Test_Snapshot_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 7);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Scroll'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_scroll.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_scroll.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Scroll;

   function Build_Clip_Text return Tui.Text.Text is
      Shi : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Txt : Tui.Text.Text := Tui.Text.Empty_Text;
   begin
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line ("abcdefghijklmnop",
                                Style => Green_Style));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line ("123456789" & Shi,
                                Style => Make_Style
                                  (Fg => Named (Tui.Style.Light_Yellow))));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("centered text too long",
            Style => Make_Style
              (Fg => Named (Tui.Style.Light_Cyan)),
            Align => Tui.Text.Center));
      Tui.Text.Push_Line
        (Txt, Tui.Text.To_Line
           ("right aligned long text",
            Style => Make_Style
              (Fg => Named (Tui.Style.Light_Red)),
            Align => Tui.Text.Right));
      return Txt;
   end Build_Clip_Text;

   Clip_Paragraph : constant Paragraph :=
     Make
       (Content => Build_Clip_Text,
        Wrap_Mode => Tui.Wrap.None,
        Block =>
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
             Top_Title => "Clip",
             Title_Align => Tui.Text.Center));

   procedure Draw_Clip (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Clip_Paragraph, R, B);
   end Draw_Clip;

   procedure Test_Snapshot_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Clip'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_clip.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/paragraph_clip.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Clip;

end Test_Paragraph;
