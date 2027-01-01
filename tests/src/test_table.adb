with Ada.Characters.Latin_1;
with Ada.Exceptions;
with Ada.Strings;
with Ada.Strings.Fixed;
with AUnit.Assertions;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Layout;
with Tui.Style;
with Tui.Symbols;
with Tui.Terminal;
with Tui.Testing;
with Tui.Text;
with Tui.Widgets;
with Tui.Widgets.Block;
with Tui.Widgets.State;
with Tui.Widgets.Table;

package body Test_Table is
   use AUnit.Assertions;
   use Tui.Widgets.Table;
   use Tui.Widgets.State;

   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;
   use type Tui.Style.Color_Kind;

   LF : constant Character := Ada.Characters.Latin_1.LF;
   LF_Str : constant String := [LF];
   Wide : constant String := Tui.Symbols.UTF8 (16#754C#);
   Combining_Acute : constant String :=
     Character'Val (16#CC#) & Character'Val (16#81#);
   Rounded_TL : constant String := Tui.Symbols.UTF8 (16#256D#);
   Rounded_TR : constant String := Tui.Symbols.UTF8 (16#256E#);
   Box_TL     : constant String := Tui.Symbols.UTF8 (16#250C#);
   Box_TR     : constant String := Tui.Symbols.UTF8 (16#2510#);
   Box_BL     : constant String := Tui.Symbols.UTF8 (16#2514#);
   Box_BR     : constant String := Tui.Symbols.UTF8 (16#2518#);
   Box_H      : constant String := Tui.Symbols.UTF8 (16#2500#);

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Both));

   function Make_Style
     (Fg         : Tui.Style.Optional_Color :=
        Tui.Style.Default_Style.Fg;
      Bg         : Tui.Style.Optional_Color :=
        Tui.Style.Default_Style.Bg;
      Bold       : Boolean := False;
      Dim        : Boolean := False;
      Italic     : Boolean := False;
      Underlined : Boolean := False;
      Reversed   : Boolean := False) return Tui.Style.Style
   is
      Mods : Tui.Style.Modifier_Set := Tui.Style.No_Modifiers;
   begin
      if Bold then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Bold);
      end if;
      if Dim then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Dim);
      end if;
      if Italic then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Italic);
      end if;
      if Underlined then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Underlined);
      end if;
      if Reversed then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Reversed);
      end if;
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

   function Style_At
     (B : Tui.Buffer.Buffer;
      X, Y : Natural) return Tui.Style.Style
   is
     (Tui.Buffer.Get
        (B, Tui.Geometry.Coordinate (X), Tui.Geometry.Coordinate (Y)).Style);

   function Sym_At
     (B : Tui.Buffer.Buffer;
      X, Y : Natural) return String
   is
     (Tui.Buffer.Symbol_Strings.To_String
        (Tui.Buffer.Get
           (B, Tui.Geometry.Coordinate (X), Tui.Geometry.Coordinate (Y)).
              Symbol));

   function Has_Fg
     (S : Tui.Style.Style; C : Tui.Style.Named_Color) return Boolean
   is
     (S.Fg.Set
      and then S.Fg.Value.Kind = Tui.Style.Named
      and then S.Fg.Value.Name = C);

   function Has_Bg
     (S : Tui.Style.Style; C : Tui.Style.Named_Color) return Boolean
   is
     (S.Bg.Set
      and then S.Bg.Value.Kind = Tui.Style.Named
      and then S.Bg.Value.Name = C);

   function Has_Mod
     (S : Tui.Style.Style; M : Tui.Style.Modifier) return Boolean
   is
     (Tui.Style.Has (S.Modifiers, M));

   function Row_2
     (A, B : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Height : Positive := 1;
      Top_Margin : Natural := 0;
      Bottom_Margin : Natural := 0) return Row
   is
      V : Cell_Vectors.Vector;
   begin
      V.Append (Make_Cell (A));
      V.Append (Make_Cell (B));
      return Make_Row
        (V, Height, Top_Margin, Bottom_Margin, Style);
   end Row_2;

   function Row_3
     (A, B, C : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Height : Positive := 1;
      Top_Margin : Natural := 0;
      Bottom_Margin : Natural := 0) return Row
   is
      V : Cell_Vectors.Vector;
   begin
      V.Append (Make_Cell (A));
      V.Append (Make_Cell (B));
      V.Append (Make_Cell (C));
      return Make_Row
        (V, Height, Top_Margin, Bottom_Margin, Style);
   end Row_3;

   function Row_4
     (A, B, C, D : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Height : Positive := 1;
      Top_Margin : Natural := 0;
      Bottom_Margin : Natural := 0) return Row
   is
      V : Cell_Vectors.Vector;
   begin
      V.Append (Make_Cell (A));
      V.Append (Make_Cell (B));
      V.Append (Make_Cell (C));
      V.Append (Make_Cell (D));
      return Make_Row
        (V, Height, Top_Margin, Bottom_Margin, Style);
   end Row_4;

   function Row_Cell
     (C : Cell;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Height : Positive := 1;
      Top_Margin : Natural := 0;
      Bottom_Margin : Natural := 0) return Row
   is
      V : Cell_Vectors.Vector;
   begin
      V.Append (C);
      return Make_Row
        (V, Height, Top_Margin, Bottom_Margin, Style);
   end Row_Cell;

   function Row_Text
     (T : Tui.Text.Text;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Height : Positive := 1;
      Top_Margin : Natural := 0;
      Bottom_Margin : Natural := 0) return Row
   is
     (Row_Cell (Make_Cell (T), Style, Height, Top_Margin, Bottom_Margin));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Builders_And_Empty'Access,
         "Table builders, empty table and zero columns");
      Register_Routine
        (T, Test_Header_Footer_And_Margins'Access,
         "Table header, footer, styles and margins");
      Register_Routine
        (T, Test_Column_Widths_And_Flex'Access,
         "Table column constraints and Flex modes");
      Register_Routine
        (T, Test_Column_Span_And_Threshold'Access,
         "Table column spans and more than 16 constraints");
      Register_Routine
        (T, Test_Highlights_And_Clamp'Access,
         "Table row, column and cell highlight order and clamp");
      Register_Routine
        (T, Test_Highlight_Symbol_And_Spacing'Access,
         "Table highlight symbol, spacing and clipping");
      Register_Routine
        (T, Test_Row_Height_MultiLine_Align'Access,
         "Table row height, margins, multi-line and alignment");
      Register_Routine
        (T, Test_Wide_And_Clip'Access,
         "Table wide glyphs, combining marks and clipping");
      Register_Routine
        (T, Test_Scroll_And_Offset'Access,
         "Table scroll offset, selection visibility and clamp");
      Register_Routine
        (T, Test_Block_And_Style_Layers'Access,
         "Table block and style layering");
      Register_Routine
        (T, Test_Wrong_State_And_Empty_Inner'Access,
         "Table rejects wrong state and leaves empty state untouched");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Table basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Header_Footer'Access,
         "Table header and footer snapshot");
      Register_Routine
        (T, Test_Snapshot_Widths_Flex'Access,
         "Table widths and Flex snapshot");
      Register_Routine
        (T, Test_Snapshot_Highlights'Access,
         "Table highlight layers snapshot");
      Register_Routine
        (T, Test_Snapshot_Highlight_Symbol'Access,
         "Table highlight symbol snapshot");
      Register_Routine
        (T, Test_Snapshot_Scrolled'Access,
         "Table scrolled snapshot");
      Register_Routine
        (T, Test_Snapshot_Styles_Block'Access,
         "Table styles and block snapshot");
      Register_Routine
        (T, Test_Snapshot_Wide_Clip'Access,
         "Table wide and clipped snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Table");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Builders_And_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 4);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      S : Table_State;
      C1 : Cell;
      R1 : Row;
      Table_Empty : constant Table := Make;
      Table_No_Cells : Table;
      Table_Header_Only : Table;
      Stateless_T : Table;
   begin
      Assert (Length (Table_Empty) = 0 and then Is_Empty (Table_Empty),
              "default table has no rows");
      Assert (Column_Count (Table_Empty) = 0,
              "default table has no columns");

      C1 := Make_Cell ("ab", Style => Make_Style
                       (Fg => Named (Tui.Style.Red)), Column_Span => 2);
      Assert (Tui.Text.Width (C1.Content) = 2
              and then C1.Column_Span = 2,
              "Make_Cell String stores content and span");
      Assert (Natural (Make_Cell (Tui.Text.To_Line ("L")).
                 Content.Lines.Length) = 1,
              "Make_Cell Line builds one line");
      Assert (Natural (Make_Cell (Tui.Text.To_Text ("a" & LF & "b")).
                 Content.Lines.Length) = 2,
              "Make_Cell Text keeps multi-line content");

      R1 := Make_Row (Height => 2, Top_Margin => 1,
                      Bottom_Margin => 3);
      Assert (R1.Height = 2 and then R1.Top_Margin = 1
              and then R1.Bottom_Margin = 3,
              "Make_Row stores height and margins");
      Assert (Make_Row.Height = 1 and then Make_Row.Top_Margin = 0
              and then Make_Row.Bottom_Margin = 0,
              "Make_Row defaults height 1 and zero margins");

      V.Append (Row_2 ("A", "B"));
      V.Append (Row_2 ("C", "D"));
      declare
         Tbl : Table := Make (Rows => V);
      begin
         Assert (Length (Tbl) = 2 and then Column_Count (Tbl) = 2,
                 "Make stores rows");
         Tbl := Add_Row (Tbl, Row_3 ("E", "F", "G"));
         Assert (Length (Tbl) = 3 and then Column_Count (Tbl) = 3,
                 "Add_Row grows rows and column count");
         Tbl := Set_Rows (Tbl, V);
         Assert (Length (Tbl) = 2,
                 "Set_Rows replaces rows");
         Tbl := Set_Header (Tbl, Row_3 ("H1", "H2", "H3"));
         Assert (Column_Count (Tbl) = 3,
                 "header contributes to column count");
         Tbl := Clear_Header (Tbl);
         Assert (Column_Count (Tbl) = 2,
                 "Clear_Header removes header contribution");
         Tbl := Set_Footer (Tbl, Row_2 ("F1", "F2"));
         Assert (Column_Count (Tbl) = 2,
                 "Set_Footer stores footer");
         Tbl := Clear_Footer (Tbl);
         Assert (Length (Tbl) = 2,
                 "Clear_Footer leaves rows");
      end;

      --  Empty table clears content area with the base style.
      Buf := Tui.Buffer.Create (Area);
      for Y in 0 .. 3 loop
         Tui.Buffer.Set_String
           (Buf, 0, Tui.Geometry.Coordinate (Y), "XXXXXXXXXX");
      end loop;
      Tui.Widgets.Draw
        (Make (Style => Make_Style (Bg => Named (Tui.Style.Blue))),
         Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = LF & LF & LF & LF,
              "empty table clears content area");
      Assert (Has_Bg (Style_At (Buf, 0, 0), Tui.Style.Blue),
              "empty table applies base style");

      --  Empty rows clear row selection and offset and column selection.
      Set_Offset (S, 5);
      Select_Cell (S, 2, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Table_Empty, Area, Buf, S);
      Assert (not Has_Row_Selection (S) and then Offset (S) = 0,
              "empty table clears row selection and offset");
      Assert (not Has_Column_Selection (S),
              "zero columns clear column selection");

      --  Rows with no cells are safe and clear column selection.
      V.Clear;
      V.Append (Make_Row);
      Table_No_Cells := Make (Rows => V);
      Assert (Column_Count (Table_No_Cells) = 0,
              "row with no cells has zero columns");
      Select_Column (S, 2);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Table_No_Cells, Area, Buf, S);
      Assert (not Has_Column_Selection (S),
              "zero-column table clears column selection");
      Assert (Tui.Testing.To_Text (Buf) = LF & LF & LF & LF,
              "zero-column table draws blank content");
      Assert (not Has_Bg (Style_At (Buf, 0, 0), Tui.Style.Blue),
              "zero-column table default base style");

      --  Header only still renders without data rows.
      Table_Header_Only :=
        Set_Header
          (Make (Widths => [Tui.Layout.Length (4), Tui.Layout.Length (4)],
                 Column_Spacing => 0),
           Row_2 ("H1", "H2", Style => Make_Style
                  (Fg => Named (Tui.Style.Light_Cyan))));
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Table_Header_Only, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "H1  H2" & LF & LF & LF & LF,
              "header renders when there are no data rows");
      Select_Column (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Table_Header_Only, Area, Buf, S);
      Assert (Has_Column_Selection (S) and then Selected_Column (S) = 1,
              "column selection kept for header-only table");
      Assert (not Has_Mod (Style_At (Buf, 0, 0), Tui.Style.Reversed),
              "no row highlight on header-only table");

      --  Stateless render uses fresh default state (no highlight gutter).
      V.Clear;
      V.Append (Row_2 ("A", "B"));
      Stateless_T :=
        Set_Row_Highlight_Style
          (Set_Highlight_Symbol
             (Make (Rows => V,
                    Widths => [Tui.Layout.Length (4)]),
              ">>"),
           Make_Style (Fg => Named (Tui.Style.Red)));
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Stateless_T, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "A" & LF & LF & LF & LF,
              "stateless table renders without selection gutter");
      Assert (not Has_Fg (Style_At (Buf, 0, 0), Tui.Style.Red),
              "stateless table has no row highlight");
   end Test_Builders_And_Empty;

   procedure Test_Header_Footer_And_Margins
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Widths : constant Tui.Layout.Constraint_Array :=
        [Tui.Layout.Length (3), Tui.Layout.Length (3)];
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 5);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Tbl : Table;
   begin
      V.Append (Row_2 ("A", "B"));
      V.Append (Row_2 ("C", "D"));
      Tbl :=
        Make (Rows => V, Widths => Widths, Column_Spacing => 1,
              Header_Style => Make_Style (Bg => Named (Tui.Style.Blue)),
              Footer_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Green)));
      Tbl := Set_Header
        (Tbl,
         Row_2 ("H1", "H2", Style => Make_Style (Bold => True),
                Bottom_Margin => 1));
      Tbl := Set_Footer
        (Tbl,
         Row_2 ("F1", "F2", Top_Margin => 1));
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "H1  H2" & LF & LF & "A   B" & LF & LF & "F1  F2" & LF,
              "header and footer margins split rows area");
      Assert (Has_Bg (Style_At (Buf, 0, 0), Tui.Style.Blue)
              and then Has_Mod (Style_At (Buf, 0, 0), Tui.Style.Bold),
              "header style and row style layer on header cells");
      Assert (Has_Bg (Style_At (Buf, 3, 0), Tui.Style.Blue),
              "header style fills spacing between header cells");
      Assert (Has_Fg (Style_At (Buf, 0, 4), Tui.Style.Light_Green),
              "footer style applies to footer cells");
      Assert (not Has_Mod (Style_At (Buf, 0, 1), Tui.Style.Bold),
              "header margin is not header row style");

      --  Header top margin and footer bottom margin.
      Tbl := Make (Rows => V, Widths => Widths, Column_Spacing => 1);
      Tbl := Set_Header
        (Tbl, Row_2 ("H1", "H2", Top_Margin => 1));
      Tbl := Set_Footer
        (Tbl, Row_2 ("F1", "F2", Bottom_Margin => 1));
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = LF & "H1  H2" & LF & "A   B" & LF & "F1  F2" & LF & LF,
              "header top and footer bottom margins reserve space");

      --  Multi-line header and footer rows.
      Tbl := Make (Rows => V, Widths => Widths, Column_Spacing => 1);
      Tbl := Set_Header
        (Tbl, Row_2 ("L1" & LF & "L2", "R1" & LF & "R2",
                     Height => 2));
      Tbl := Set_Footer
        (Tbl, Row_2 ("FL1" & LF & "FL2", "FR1" & LF & "FR2",
                     Height => 2));
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "L1  R1" & LF & "L2  R2" & LF & "A   B" & LF
                & "FL1 FR1" & LF & "FL2 FR2" & LF,
              "multi-line header and footer render both lines");

      --  Header height 1 clips extra content lines.
      Tbl := Make (Rows => V, Widths => Widths, Column_Spacing => 1);
      Tbl := Set_Header
        (Tbl, Row_2 ("H1" & LF & "H2", "X1" & LF & "X2"));
      Area := (X => 0, Y => 0, Width => 12, Height => 4);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "H1  X1" & LF & "A   B" & LF & "C   D" & LF & LF,
              "header height clips extra content lines");

      --  Huge margins saturate safely without raising.
      Tbl := Make (Rows => V, Widths => Widths);
      Tbl := Set_Header
        (Tbl, Row_2 ("H1", "H2", Top_Margin => Natural'Last));
      Tbl := Set_Footer
        (Tbl, Row_2 ("F1", "F2", Bottom_Margin => Natural'Last));
      Area := (X => 0, Y => 0, Width => 12, Height => 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = LF & LF & LF,
              "huge header/footer margins clip safely");
   end Test_Header_Footer_And_Margins;

   procedure Test_Column_Widths_And_Flex
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 11, Height => 1);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Tbl : Table;
   begin
      --  Default widths are equal Fill (1) columns.
      V.Append (Row_3 ("a", "b", "c"));
      Tbl := Make (Rows => V, Column_Spacing => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "a   b   c" & LF,
              "empty widths default to equal Fill columns");
      Tbl := Set_Column_Spacing (Tbl, 0);
      Area := (X => 0, Y => 0, Width => 10, Height => 1);
      V.Clear;
      V.Append (Row_2 ("a", "b"));
      Tbl := Set_Rows (Tbl, V);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "a    b" & LF,
              "zero column spacing works with default fill columns");

      --  Explicit Length with Start and Legacy flex.
      Area := (X => 0, Y => 0, Width => 12, Height => 1);
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (4), Tui.Layout.Length (4)],
              Column_Spacing => 1);
      V.Clear;
      V.Append (Row_2 ("abcdef", "ghijklm"));
      Tbl := Set_Rows (Tbl, V);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "abcd ghij" & LF,
              "Length columns clip with Flex Start default");
      Tbl := Set_Flex_Mode (Tbl, Tui.Layout.Legacy);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "abcd ghijklm" & LF,
              "Flex Legacy adds leftover to last column");

      --  Flex placement using short cells, width 11 spacing 0.
      V.Clear;
      V.Append (Row_2 ("aa", "bb"));
      Tbl := Set_Rows
        (Make (Widths => [Tui.Layout.Length (2),
                          Tui.Layout.Length (2)],
               Column_Spacing => 0),
         V);
      Area := (X => 0, Y => 0, Width => 11, Height => 1);
      declare
         Phases : constant array (1 .. 7) of Tui.Layout.Flex :=
           [Tui.Layout.Start, Tui.Layout.End_Align,
            Tui.Layout.Center, Tui.Layout.Space_Between,
            Tui.Layout.Space_Around, Tui.Layout.Space_Evenly,
            Tui.Layout.Legacy];
         Expected : constant array (1 .. 7) of String (1 .. 11) :=
           ["aabb       ", "       aabb",
            "   aabb    ", "aa       bb",
            "  aa    bb ", "   aa  bb  ",
            "aabb       "];
      begin
         for I in Phases'Range loop
            Tbl := Set_Flex_Mode (Tbl, Phases (I));
            Buf := Tui.Buffer.Create (Area);
            Tui.Widgets.Draw (Tbl, Area, Buf);
            Assert
              (Tui.Testing.To_Text (Buf)
               = Ada.Strings.Fixed.Trim
                 (Expected (I), Ada.Strings.Right) & LF,
               "Flex mode places columns as expected");
         end loop;
      end;

      --  Long content with Flex Legacy appends leftover to last column.
      V.Clear;
      V.Append (Row_2 ("aa", "0123456789"));
      Tbl :=
        Set_Rows
          (Make (Widths => [Tui.Layout.Length (2),
                            Tui.Layout.Length (2)],
                 Column_Spacing => 0),
           V);
      Tbl := Set_Flex_Mode (Tbl, Tui.Layout.Legacy);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "aa012345678" & LF,
              "Flex Legacy widens last column to leftover");
      Tbl := Set_Flex_Mode (Tbl, Tui.Layout.Start);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "aa01" & LF,
              "Flex Start leaves leftover after last column");

      --  Percentage, Ratio, Fill, Min and Max integrate with Layout.
      V.Clear;
      V.Append (Row_2 ("aa", "bb"));
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [Tui.Layout.Percentage (50), Tui.Layout.Percentage (50)];
      begin
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 0);
         Area := (X => 0, Y => 0, Width => 10, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf) = "aa   bb" & LF,
                 "Percentage constraints split columns");
      end;
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [Tui.Layout.Ratio (1, 3), Tui.Layout.Ratio (1, 3)];
      begin
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 0);
         Area := (X => 0, Y => 0, Width => 9, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf) = "aa bb" & LF,
                 "Ratio constraints split columns");
      end;
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [Tui.Layout.Fill (1), Tui.Layout.Fill (2)];
      begin
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 0);
         Area := (X => 0, Y => 0, Width => 10, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf) = "aa  bb" & LF,
                 "Fill weights split remaining width");
      end;
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [Tui.Layout.Min (3), Tui.Layout.Max (5)];
      begin
         V.Clear;
         V.Append (Row_2 ("aaa", "bbbbb"));
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 1);
         Area := (X => 0, Y => 0, Width => 12, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf) = "aaa    bbbbb" & LF,
                 "Min fills around Max under Start Flex");
      end;
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [Tui.Layout.Length (0), Tui.Layout.Length (0)];
      begin
         V.Clear;
         V.Append (Row_2 ("abc", "xyz"));
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 0);
         Area := (X => 0, Y => 0, Width => 5, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf) = LF_Str,
                 "zero width columns draw nothing safely");
      end;

      --  Fewer constraints than columns renders only available columns.
      V.Clear;
      V.Append (Row_3 ("a", "b", "c"));
      Tbl :=
        Make (Rows => V, Widths => [Tui.Layout.Length (4)],
              Column_Spacing => 0);
      declare
         S : Table_State;
      begin
         Select_Column (S, 2);
         Area := (X => 0, Y => 0, Width => 8, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf, S);
         Assert (Tui.Testing.To_Text (Buf) = "a" & LF,
                 "fewer widths than cells renders available columns");
         Assert (Selected_Column (S) = 2,
                 "column clamp uses cell count not width count");
      end;
   end Test_Column_Widths_And_Flex;

   procedure Test_Column_Span_And_Threshold
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 17, Height => 2);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Tbl : Table;
      S : Table_State;
   begin
      --  Column span includes spacing between spanned columns.
      Cells.Append (Make_Cell ("ABCDEFGHIJ", Column_Span => 2));
      Cells.Append (Make_Cell ("123"));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (5), Tui.Layout.Length (5),
                         Tui.Layout.Length (5)],
              Column_Spacing => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "ABCDEFGHIJ  123" & LF & LF,
              "column span covers two columns plus spacing");

      --  Column span 0 skips the cell without consuming a column.
      V.Clear;
      Cells.Clear;
      Cells.Append (Make_Cell ("skip", Column_Span => 0));
      Cells.Append (Make_Cell ("one"));
      Cells.Append (Make_Cell ("two"));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (3), Tui.Layout.Length (3),
                         Tui.Layout.Length (3)],
              Column_Spacing => 1);
      Area := (X => 0, Y => 0, Width => 11, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "one two" & LF,
              "zero span skips cell without consuming a column");

      --  Span larger than remaining columns takes what is available.
      V.Clear;
      Cells.Clear;
      Cells.Append (Make_Cell ("a"));
      Cells.Append (Make_Cell ("BBBBBB", Column_Span => 5));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (3), Tui.Layout.Length (3)],
              Column_Spacing => 1);
      Area := (X => 0, Y => 0, Width => 7, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "a   BBB" & LF,
              "span larger than remaining columns clips safely");

      --  More than Tui.Layout.Max_Constraints columns fall back safely.
      V.Clear;
      Cells.Clear;
      for I in 0 .. 19 loop
         declare
            L : constant String :=
              [Character'Val (Character'Pos ('A') + I)];
         begin
            Cells.Append (Make_Cell (L));
         end;
      end loop;
      V.Append (Make_Row (Cells));
      Tbl := Make (Rows => V, Column_Spacing => 0);
      Assert (Column_Count (Tbl) = 20,
              "twenty columns are counted");
      Area := (X => 0, Y => 0, Width => 40, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "A B C D E F G H I J K L M N O P Q R S T" & LF,
              "twenty columns fall back to equal widths");
      declare
         W : constant Tui.Layout.Constraint_Array :=
           [1 .. 20 => Tui.Layout.Length (2)];
      begin
         Tbl := Make (Rows => V, Widths => W, Column_Spacing => 1);
         Area := (X => 0, Y => 0, Width => 40, Height => 1);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         declare
            Txt : constant String := Tui.Testing.To_Text (Buf);
         begin
            Assert (Txt'Length = 41
                    and then Txt (Txt'First .. Txt'First + 4)
                      = "A  B ",
                    "twenty explicit constraints use fallback safely");
         end;
         Tbl := Set_Column_Highlight_Style
           (Tbl, Make_Style (Fg => Named (Tui.Style.Blue)));
         Select_Column (S, 99);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf, S);
         Assert (Selected_Column (S) = 19,
                 "selected column clamps to last of twenty");
         Assert (Has_Fg (Style_At (Buf, 39, 0), Tui.Style.Blue),
                 "highlight column in fallback layout applies");
      end;
   end Test_Column_Span_And_Threshold;

   procedure Test_Highlights_And_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Widths : constant Tui.Layout.Constraint_Array :=
        [Tui.Layout.Length (5), Tui.Layout.Length (5),
         Tui.Layout.Length (5)];
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 4);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Tbl : Table;
      S : Table_State;
      Header_Only : Table;
   begin
      V.Append (Row_3 ("Cell1", "Cell2", "Cell3"));
      V.Append (Row_3 ("Cell4", "Cell5", "Cell6"));
      V.Append (Row_3 ("Cell7", "Cell8", "Cell9"));
      Tbl :=
        Make (Rows => V, Widths => Widths, Column_Spacing => 1,
              Highlight_Symbol => ">>",
              Row_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Red)),
              Column_Highlight_Style =>
                Make_Style (Bg => Named (Tui.Style.Blue)),
              Cell_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Green)));

      --  Selected row, column and cell: row then column then cell.
      Select_Cell (S, 1, 2);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "  Cell1 Cell2 Cell3" & LF
                & ">>Cell4 Cell5 Cell6" & LF
                & "  Cell7 Cell8 Cell9" & LF & LF,
              "selected cell highlights row, column and cell layout");
      Assert (Style_At (Buf, 0, 0) = Tui.Style.Default_Style,
              "unselected gutter keeps default style");
      Assert (Has_Bg (Style_At (Buf, 14, 0), Tui.Style.Blue)
              and then not Style_At (Buf, 14, 0).Fg.Set,
              "column highlight applies blue background only");
      Assert (Has_Fg (Style_At (Buf, 0, 1), Tui.Style.Red)
              and then Sym_At (Buf, 0, 1) = ">",
              "row highlight covers highlight symbol gutter");
      Assert (Has_Fg (Style_At (Buf, 2, 1), Tui.Style.Red)
              and then not Style_At (Buf, 2, 1).Bg.Set,
              "row highlight applies red foreground to row cells");
      Assert (Has_Fg (Style_At (Buf, 14, 1), Tui.Style.Green)
              and then Has_Bg (Style_At (Buf, 14, 1), Tui.Style.Blue),
              "cell highlight patches over column and row highlights");
      Assert (Has_Bg (Style_At (Buf, 14, 2), Tui.Style.Blue),
              "column highlight covers other rows");
      Assert (Has_Bg (Style_At (Buf, 14, 3), Tui.Style.Blue),
              "column highlight covers blank rows area");
      Assert (Style_At (Buf, 0, 3) = Tui.Style.Default_Style,
              "blank row outside column keeps default style");

      --  Row only highlight.
      Reset (S);
      Select_Row (S, 0);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = ">>Cell1 Cell2 Cell3" & LF
                & "  Cell4 Cell5 Cell6" & LF
                & "  Cell7 Cell8 Cell9" & LF & LF,
              "row-only selection draws symbol and shifts columns");
      Assert (Has_Fg (Style_At (Buf, 14, 0), Tui.Style.Red)
              and then not Style_At (Buf, 14, 0).Bg.Set,
              "row highlight covers cell without column highlight");
      Assert (not Has_Fg (Style_At (Buf, 14, 1), Tui.Style.Red),
              "row highlight does not color other rows");

      --  Column only highlight, no gutter because When_Selected.
      Reset (S);
      Select_Column (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "Cell1 Cell2 Cell3" & LF
                & "Cell4 Cell5 Cell6" & LF
                & "Cell7 Cell8 Cell9" & LF & LF,
              "column-only selection has no gutter when unselected");
      Assert (Has_Bg (Style_At (Buf, 6, 0), Tui.Style.Blue)
              and then Has_Bg (Style_At (Buf, 6, 3), Tui.Style.Blue),
              "column highlight spans rows area without row selection");
      Assert (Style_At (Buf, 0, 0) = Tui.Style.Default_Style,
              "column-only selection leaves other columns plain");

      --  Highlight_Spacing Always reserves gutter without selection.
      Tbl := Set_Highlight_Spacing (Tbl, Tui.Widgets.Always);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "  Cell1 Cell2 Cell3" & LF
                & "  Cell4 Cell5 Cell6" & LF
                & "  Cell7 Cell8 Cell9" & LF & LF,
              "Always spacing reserves gutter without selection");
      Assert (Has_Bg (Style_At (Buf, 8, 0), Tui.Style.Blue),
              "column highlight shifts by Always gutter");

      --  Row and column without cell style: column keeps row foreground.
      Tbl := Set_Highlight_Spacing
        (Tbl, Tui.Widgets.When_Selected);
      Tbl := Set_Cell_Highlight_Style (Tbl, Tui.Style.Default_Style);
      Reset (S);
      Select_Row (S, 1);
      Select_Column (S, 2);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Has_Fg (Style_At (Buf, 14, 1), Tui.Style.Red)
              and then Has_Bg (Style_At (Buf, 14, 1), Tui.Style.Blue),
              "column highlight preserves row foreground");

      --  Out-of-range row and column selections clamp to last.
      Reset (S);
      Select_Row (S, 99);
      Select_Column (S, 99);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Selected_Row (S) = 2 and then Selected_Column (S) = 2,
              "out-of-range row and column clamp to last");
      Assert (Has_Fg (Style_At (Buf, 14, 2), Tui.Style.Red),
              "clamped row is the highlighted row");
      Assert (Has_Bg (Style_At (Buf, 14, 2), Tui.Style.Blue),
              "clamped column is highlighted column");

      --  Empty data rows clear row selection and offset, keep column.
      Header_Only :=
        Set_Header
          (Make (Widths => [Tui.Layout.Length (4),
                            Tui.Layout.Length (4)],
                 Column_Highlight_Style =>
                   Make_Style (Bg => Named (Tui.Style.Blue))),
           Row_2 ("H1", "H2"));
      Reset (S);
      Set_Offset (S, 3);
      Select_Cell (S, 2, 5);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Header_Only, Area, Buf, S);
      Assert (not Has_Row_Selection (S) and then Offset (S) = 0,
              "header-only table clears row selection and offset");
      Assert (Has_Column_Selection (S) and then Selected_Column (S) = 1,
              "header-only table clamps column to header count");
      Assert (not Has_Bg (Style_At (Buf, 5, 0), Tui.Style.Blue),
              "no column highlight when there are no data rows");
   end Test_Highlights_And_Clamp;

   procedure Test_Highlight_Symbol_And_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Widths : constant Tui.Layout.Constraint_Array :=
        [Tui.Layout.Length (5), Tui.Layout.Length (5)];
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 14, Height => 3);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Tbl : Table;
      S : Table_State;
   begin
      V.Append (Row_2 ("AAAAA", "BBBBB"));
      V.Append (Row_2 ("CCCCC", "DDDDD"));
      V.Append (Row_2 ("EEEEE", "FFFFF"));
      Tbl :=
        Make (Rows => V, Widths => Widths, Column_Spacing => 1,
              Highlight_Symbol => ">>",
              Row_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Yellow)));

      --  When_Selected reserves gutter only with a selected row.
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "AAAAA BBBBB" & LF & "CCCCC DDDDD" & LF
                & "EEEEE FFFFF" & LF,
              "When_Selected without selection has no gutter");
      Select_Row (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "  AAAAA BBBBB" & LF & ">>CCCCC DDDDD" & LF
                & "  EEEEE FFFFF" & LF,
              "When_Selected draws symbol in gutter");
      Assert (Has_Fg (Style_At (Buf, 0, 1), Tui.Style.Yellow)
              and then Has_Fg (Style_At (Buf, 2, 1), Tui.Style.Yellow),
              "row highlight styles symbol and row cells");

      --  Never hides gutter and symbol, keeps row highlight.
      Tbl := Set_Highlight_Spacing (Tbl, Tui.Widgets.Never);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "AAAAA BBBBB" & LF & "CCCCC DDDDD" & LF
                & "EEEEE FFFFF" & LF,
              "Never spacing draws no symbol or gutter");
      Assert (Has_Fg (Style_At (Buf, 0, 1), Tui.Style.Yellow),
              "Never spacing still applies row highlight");

      --  Always without selection reserves gutter but draws no symbol.
      Tbl := Set_Highlight_Spacing (Tbl, Tui.Widgets.Always);
      Reset (S);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "  AAAAA BBBBB" & LF
                & "  CCCCC DDDDD" & LF
                & "  EEEEE FFFFF" & LF,
              "Always reserves gutter without drawing symbol");

      --  Symbol wider than content clips safely and consumes width.
      declare
         Small : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         V2 : Row_Vectors.Vector;
         Tiny : Table;
      begin
         V2.Append (Row_2 ("A", "B"));
         V2.Append (Row_2 ("C", "D"));
         Tiny :=
           Make (Rows => V2, Widths => Widths, Highlight_Symbol => ">>>>>>",
                 Row_Highlight_Style =>
                   Make_Style (Fg => Named (Tui.Style.Yellow)));
         Reset (S);
         Select_Row (S, 0);
         Buf := Tui.Buffer.Create (Small);
         Tui.Widgets.Draw (Tiny, Small, Buf, S);
         Assert (Tui.Testing.To_Text (Buf) = ">>>>" & LF & LF,
                 "oversized symbol clips to content width");
         Assert (Has_Fg (Style_At (Buf, 3, 0), Tui.Style.Yellow),
                 "clipped symbol is highlighted");
      end;

      --  Styled multi-line symbol draws each line in row height.
      declare
         Sym_Text : Tui.Text.Text := Tui.Text.Empty_Text;
         Sym_Line : Tui.Text.Line;
         Row_Text : Tui.Text.Text := Tui.Text.Empty_Text;
         V2 : Row_Vectors.Vector;
         Cells : Cell_Vectors.Vector;
         Row_Rect : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 2);
         Multi : Table;
      begin
         Sym_Line := Tui.Text.To_Line
           (">>", Style => Make_Style (Fg => Named (Tui.Style.Cyan)));
         Tui.Text.Push_Line (Sym_Text, Sym_Line);
         Sym_Line := Tui.Text.To_Line
           ("**", Style => Make_Style (Fg => Named (Tui.Style.Cyan)));
         Tui.Text.Push_Line (Sym_Text, Sym_Line);
         Row_Text := Tui.Text.To_Text ("X" & LF & "Y");
         Cells.Append (Make_Cell (Row_Text));
         V2.Append (Make_Row (Cells, Height => 2));
         Multi :=
           Make (Rows => V2, Widths => [Tui.Layout.Length (4)],
                 Column_Spacing => 0);
         Multi := Set_Highlight_Symbol (Multi, Sym_Text);
         Reset (S);
         Select_Row (S, 0);
         Buf := Tui.Buffer.Create (Row_Rect);
         Tui.Widgets.Draw (Multi, Row_Rect, Buf, S);
         Assert (Tui.Testing.To_Text (Buf)
                 = ">>X" & LF & "**Y" & LF,
                 "multi-line symbol renders on each row line");
         Assert (Has_Fg (Style_At (Buf, 0, 0), Tui.Style.Cyan)
                 and then Has_Fg (Style_At (Buf, 0, 1), Tui.Style.Cyan),
                 "styled symbol keeps its style without row highlight");
      end;
   end Test_Highlight_Symbol_And_Spacing;

   procedure Test_Row_Height_MultiLine_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 4);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Tbl : Table;
      S : Table_State;
   begin
      --  Row height clips extra lines.
      Cells.Append (Make_Cell (Tui.Text.To_Text ("A1" & LF & "A2")));
      Cells.Append (Make_Cell (Tui.Text.To_Text ("B1" & LF & "B2")));
      V.Append (Make_Row (Cells, Height => 2));
      Cells.Clear;
      Cells.Append (Make_Cell (Tui.Text.To_Text ("C1" & LF & "C2")));
      Cells.Append (Make_Cell (Tui.Text.To_Text ("D1" & LF & "D2")));
      V.Append (Make_Row (Cells, Height => 1));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (5), Tui.Layout.Length (5)],
              Column_Spacing => 0);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "A1   B1" & LF & "A2   B2" & LF & "C1   D1" & LF & LF,
              "row height clips cell content to row height");

      --  Row margins consume rows.
      V.Clear;
      V.Append (Row_2 ("R1", "S1", Height => 1, Bottom_Margin => 1));
      V.Append (Row_2 ("R2", "S2"));
      Tbl := Make (Rows => V,
                   Widths => [Tui.Layout.Length (2),
                              Tui.Layout.Length (2)],
                   Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 4, Height => 4);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "R1S1" & LF & LF & "R2S2" & LF & LF,
              "row bottom margin leaves blank row");

      V.Clear;
      V.Append (Row_2 ("R1", "S1", Top_Margin => 1));
      Tbl := Make (Rows => V,
                   Widths => [Tui.Layout.Length (2),
                              Tui.Layout.Length (2)],
                   Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 4, Height => 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = LF & "R1S1" & LF & LF,
              "row top margin leaves blank row");

      --  Alignment and long line truncation.
      V.Clear;
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("abc", Align => Tui.Text.Left))));
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("abc", Align => Tui.Text.Center))));
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("abc", Align => Tui.Text.Right))));
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("123456789", Align => Tui.Text.Left))));
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("123456789", Align => Tui.Text.Center))));
      V.Append (Row_Cell (Make_Cell
        (Tui.Text.To_Line ("123456789", Align => Tui.Text.Right))));
      Tbl :=
        Make (Rows => V, Widths => [Tui.Layout.Length (5)],
              Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 5, Height => 6);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "abc" & LF & " abc" & LF & "  abc" & LF
                & "12345" & LF & "34567" & LF & "56789" & LF,
              "cell line alignment and long-line left truncation");

      --  Text alignment fallback when line alignment is Left.
      declare
         Txt : Tui.Text.Text := Tui.Text.Empty_Text;
         L1 : constant Tui.Text.Line :=
           Tui.Text.To_Line ("abc", Align => Tui.Text.Left);
         L2 : constant Tui.Text.Line :=
           Tui.Text.To_Line ("abc", Align => Tui.Text.Right);
      begin
         Txt.Align := Tui.Text.Center;
         Tui.Text.Push_Line (Txt, L1);
         Tui.Text.Push_Line (Txt, L2);
         V.Clear;
         V.Append (Row_Cell (Make_Cell (Txt), Height => 2));
         Tbl :=
           Make (Rows => V, Widths => [Tui.Layout.Length (5)],
                 Column_Spacing => 0);
         Area := (X => 0, Y => 0, Width => 5, Height => 2);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Tbl, Area, Buf);
         Assert (Tui.Testing.To_Text (Buf)
                 = " abc" & LF & "  abc" & LF,
                 "cell text alignment beats Left line only");
      end;

      --  Partial last row is clipped to remaining rows area.
      V.Clear;
      V.Append (Row_Text (Tui.Text.To_Text ("A1" & LF & "A2"),
                          Height => 2));
      V.Append (Row_Text (Tui.Text.To_Text ("B1" & LF & "B2"),
                          Height => 2));
      Tbl :=
        Make (Rows => V, Widths => [Tui.Layout.Length (3)],
              Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 3, Height => 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "A1" & LF & "A2" & LF & "B1" & LF,
              "partial row is clipped to rows area");

      --  Single row taller than area is clipped when selected.
      V.Clear;
      V.Append (Row_Text
        (Tui.Text.To_Text ("L1" & LF & "L2" & LF & "L3" & LF
                           & "L4" & LF & "L5"), Height => 5));
      Tbl :=
        Make (Rows => V, Widths => [Tui.Layout.Length (3)],
              Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 3, Height => 3);
      Select_Row (S, 0);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "L1" & LF & "L2" & LF & "L3" & LF,
              "tall selected row clips to viewport");
      Assert (Offset (S) = 0,
              "tall selected row keeps offset inside table");
   end Test_Row_Height_MultiLine_Align;

   procedure Test_Wide_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Tbl : Table;
   begin
      --  Wide glyphs clipped at column edge, combining mark attaches.
      Cells.Append (Make_Cell (Wide & Wide & Wide));
      Cells.Append (Make_Cell ("e" & Combining_Acute & "z"));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (4),
                         Tui.Layout.Length (4)],
              Column_Spacing => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Sym_At (Buf, 0, 0) = Wide,
              "wide glyph occupies first cell");
      Assert (Tui.Buffer.Get (Buf, 1, 0).Skip,
              "wide glyph continuation cell is Skip");
      Assert (Sym_At (Buf, 2, 0) = Wide,
              "second wide glyph fits in width 4");
      Assert (Tui.Buffer.Get (Buf, 3, 0).Skip,
              "second wide continuation is Skip");
      Assert (Sym_At (Buf, 5, 0) = "e" & Combining_Acute
              and then Sym_At (Buf, 6, 0) = "z",
              "combining mark attaches to previous base cell");
      Assert (Sym_At (Buf, 3, 0) = " ",
              "wide continuation carries blank symbol");

      --  Wide glyph in width 1 column does not write.
      V.Clear;
      Cells.Clear;
      Cells.Append (Make_Cell (Wide));
      Cells.Append (Make_Cell ("abc"));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (1),
                         Tui.Layout.Length (3)],
              Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 4, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = " abc" & LF,
              "wide glyph too narrow for column is not written");

      --  Wide glyph at last cell of column is clipped, no orphan skip.
      V.Clear;
      Cells.Clear;
      Cells.Append (Make_Cell ("ab" & Wide));
      Cells.Append (Make_Cell (Wide));
      V.Append (Make_Row (Cells));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (3),
                         Tui.Layout.Length (2)],
              Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 5, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = "ab " & Wide & LF,
              "wide glyph fits exact two-cell column at edge");
      Assert (not Tui.Buffer.Get (Buf, 2, 0).Skip
              and then Tui.Buffer.Get (Buf, 4, 0).Skip,
              "wide glyph continuation pairs with base at edge");

      --  Leading combining mark is ignored.
      V.Clear;
      Cells.Clear;
      Cells.Append (Make_Cell (Combining_Acute & "x"));
      V.Append (Make_Row (Cells));
      Tbl := Make (Rows => V,
                   Widths => [Tui.Layout.Length (3)],
                   Column_Spacing => 0);
      Area := (X => 0, Y => 0, Width => 3, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Sym_At (Buf, 0, 0) = "x"
              and then Tui.Testing.To_Text (Buf) = "x" & LF,
              "leading combining mark is ignored");

      --  Minimal 1x1 area with header, rows and footer is safe.
      V.Clear;
      V.Append (Row_3 ("Cell1", "Cell2", "Cell3"));
      V.Append (Row_3 ("Cell4", "Cell5", "Cell6"));
      Tbl :=
        Set_Footer
          (Set_Header
             (Make (Rows => V,
                    Widths => [Tui.Layout.Length (10),
                               Tui.Layout.Length (10),
                               Tui.Layout.Length (10)]),
              Row_3 ("Header1", "Header2", "Header3")),
           Row_3 ("Footer1", "Footer2", "Footer3"));
      Area := (X => 0, Y => 0, Width => 1, Height => 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf) = LF_Str,
              "minimal 1x1 table clips safely");
   end Test_Wide_And_Clip;

   procedure Test_Scroll_And_Offset
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 5);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Tbl : Table;
      S : Table_State;
   begin
      for I in 0 .. 99 loop
         Cells.Clear;
         Cells.Append (Make_Cell (Img (I)));
         V.Append (Make_Row (Cells));
      end loop;
      Tbl := Make (Rows => V, Widths => [Tui.Layout.Length (2)]);

      --  No selection honors offset.
      Set_Offset (S, 50);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "50" & LF & "51" & LF & "52" & LF & "53" & LF & "54" & LF,
              "offset honored without selection");
      Assert (Offset (S) = 50, "offset unchanged without selection");

      --  Selection before, inside and after offset.
      declare
         type Case_Rec is record
            Selected      : Natural;
            Expect_Offset : Natural;
            First         : String (1 .. 2);
         end record;
         Cases : constant array (1 .. 6) of Case_Rec :=
           [(20, 20, "20"),
            (49, 49, "49"),
            (50, 50, "50"),
            (54, 50, "50"),
            (55, 51, "51"),
            (80, 76, "76")];
      begin
         for C of Cases loop
            Reset (S);
            Set_Offset (S, 50);
            Select_Row (S, C.Selected);
            Buf := Tui.Buffer.Create (Area);
            Tui.Widgets.Draw (Tbl, Area, Buf, S);
            Assert (Offset (S) = C.Expect_Offset,
                    "scroll offset matches selected row visibility");
            declare
               Txt : constant String := Tui.Testing.To_Text (Buf);
            begin
               Assert (Txt (Txt'First .. Txt'First + 1) = C.First,
                       "first visible row matches scroll offset");
            end;
         end loop;
      end;

      --  Offset past end clamps to last row.
      Reset (S);
      Set_Offset (S, 150);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "99" & LF & LF & LF & LF & LF,
              "offset past end clamps to last row");
      Assert (Offset (S) = 99, "clamped offset stored");

      --  Out-of-range selection clamps to last row and scrolls.
      V.Clear;
      for I in 0 .. 4 loop
         Cells.Clear;
         Cells.Append (Make_Cell ("R" & Img (I)));
         V.Append (Make_Row (Cells));
      end loop;
      Tbl := Make (Rows => V, Widths => [Tui.Layout.Length (2)]);
      Area := (X => 0, Y => 0, Width => 2, Height => 1);
      Reset (S);
      Select_Row (S, 99);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Selected_Row (S) = 4,
              "selection clamps to last row");
      Assert (Offset (S) = 4,
              "clamped selection scrolls into view");
      Assert (Tui.Testing.To_Text (Buf) = "R4" & LF,
              "clamped selected row is visible");

      --  Selection stays visible when already in viewport.
      Area := (X => 0, Y => 0, Width => 2, Height => 2);
      Reset (S);
      Set_Offset (S, 3);
      Select_Row (S, 99);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      Assert (Offset (S) = 3,
              "selection stays visible when already in viewport");
      Assert (Tui.Testing.To_Text (Buf) = "R3" & LF & "R4" & LF,
              "last two rows visible");
   end Test_Scroll_And_Offset;

   procedure Test_Block_And_Style_Layers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 9);
      Buf : Tui.Buffer.Buffer;
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Tbl : Table;
      Line_Style : Tui.Text.Line;
      Span_Style : constant Tui.Text.Span :=
        Tui.Text.To_Span ("Hi", Style => Make_Style (Bold => True));
      Text_Style : Tui.Text.Text := Tui.Text.Empty_Text;
   begin
      --  Build a line with line style and a span style.
      Line_Style := Tui.Text.To_Line ("Hi");
      Line_Style.Style := Make_Style (Underlined => True);
      Line_Style.Spans.Clear;
      Line_Style.Spans.Append (Span_Style);
      Tui.Text.Push_Line (Text_Style, Line_Style);
      Text_Style.Style := Make_Style (Bg => Named (Tui.Style.Green));

      Cells.Append (Make_Cell
        (Text_Style, Style => Make_Style
           (Fg => Named (Tui.Style.Red))));
      Cells.Append (Make_Cell ("ok"));
      V.Append (Make_Row (Cells, Height => 1, Bottom_Margin => 1,
                          Style => Make_Style (Dim => True)));
      Cells.Clear;
      Cells.Append (Make_Cell ("", Style => Make_Style
        (Fg => Named (Tui.Style.Magenta))));
      Cells.Append (Make_Cell ("end"));
      V.Append (Make_Row (Cells));

      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (6),
                         Tui.Layout.Length (6)],
              Column_Spacing => 1,
              Block => Tui.Widgets.Block.Make
                (Kind => Tui.Widgets.Block.Rounded,
                 Padding => (Horizontal => 1, Vertical => 1),
                 Style => Make_Style (Fg => Named (Tui.Style.White)),
                 Border_Style => Make_Style
                   (Fg => Named (Tui.Style.Light_Cyan)),
                 Title_Style => Make_Style
                   (Fg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Top_Title => "T",
                 Bottom_Title => "B",
                 Title_Align => Tui.Text.Center),
              Style => Make_Style (Bg => Named (Tui.Style.Blue)),
              Header_Style => Make_Style
                (Fg => Named (Tui.Style.Light_Green)),
              Footer_Style => Make_Style
                (Fg => Named (Tui.Style.Light_Magenta)));
      Tbl := Set_Header
        (Tbl, Row_2 ("H1", "H2", Style => Make_Style (Dim => True)));
      Tbl := Set_Footer (Tbl, Row_2 ("F1", "F2"));

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tbl, Area, Buf);
      Assert (Sym_At (Buf, 0, 0) = Rounded_TL
              and then Sym_At (Buf, 19, 0) = Rounded_TR,
              "block border drawn around table");
      Assert (Sym_At (Buf, 2, 2) = "H",
              "header starts at block inner origin");

      declare
         H : constant Tui.Style.Style := Style_At (Buf, 2, 2);
      begin
         Assert (Has_Fg (H, Tui.Style.Light_Green)
                 and then Has_Bg (H, Tui.Style.Blue)
                 and then Has_Mod (H, Tui.Style.Dim),
                 "header style layers over base and under row style");
      end;
      Assert (Has_Fg (Style_At (Buf, 16, 2), Tui.Style.Light_Green)
              and then Has_Bg (Style_At (Buf, 16, 2), Tui.Style.Blue),
              "header style fills trailing blank content area");

      declare
         S : constant Tui.Style.Style := Style_At (Buf, 2, 3);
      begin
         Assert (Has_Fg (S, Tui.Style.Red),
                 "cell style foreground layers");
         Assert (Has_Bg (S, Tui.Style.Green),
                 "text style background layers");
         Assert (Has_Mod (S, Tui.Style.Dim),
                 "row style modifier layers");
         Assert (Has_Mod (S, Tui.Style.Bold),
                 "span style modifier layers");
         Assert (Has_Mod (S, Tui.Style.Underlined),
                 "line style modifier layers");
      end;
      Assert (Has_Fg (Style_At (Buf, 0, 3), Tui.Style.Light_Cyan),
              "block border style is kept outside content");
      Assert (Has_Fg (Style_At (Buf, 1, 3), Tui.Style.White)
              and then not Style_At (Buf, 1, 3).Bg.Set,
              "block padding keeps block style only");
      Assert (Sym_At (Buf, 3, 4) = " ",
              "row bottom margin is blank");
      Assert (Has_Fg (Style_At (Buf, 3, 4), Tui.Style.White)
              and then Has_Bg (Style_At (Buf, 3, 4), Tui.Style.Blue)
              and then not Has_Mod (Style_At (Buf, 3, 4),
                                    Tui.Style.Dim),
              "row margin gets base style without row style");
      Assert (Has_Fg (Style_At (Buf, 2, 5), Tui.Style.Magenta),
              "empty cell still applies cell style");
      Assert (Has_Fg (Style_At (Buf, 2, 6), Tui.Style.Light_Magenta),
              "footer style applies in block");
   end Test_Block_And_Style_Layers;

   procedure Test_Wrong_State_And_Empty_Inner
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 6, Height => 2);
      V : Row_Vectors.Vector;
      Tbl : Table;
      Buf : Tui.Buffer.Buffer;
      Wrong : List_State;
      S : Table_State;
      Raised : Boolean := False;
   begin
      V.Append (Row_2 ("A", "B"));
      Tbl :=
        Set_Block
          (Make (Rows => V,
                 Widths => [Tui.Layout.Length (3),
                            Tui.Layout.Length (3)],
                 Column_Spacing => 0),
           Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.Plain));
      Buf := Tui.Buffer.Create (Area);
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZZZ");
      Set_Selected (Wrong, 1);
      Set_Offset (Wrong, 2);
      Raised := False;
      begin
         Tui.Widgets.Draw (Tbl, Area, Buf, Wrong);
      exception
         when E : Constraint_Error =>
            Raised := True;
            Assert (Ada.Strings.Fixed.Index
                    (Ada.Exceptions.Exception_Message (E),
                     "Table_State") > 0,
                    "wrong state error names Table_State");
      end;
      Assert (Raised, "wrong state raises Constraint_Error");
      Assert (Tui.Testing.To_Text (Buf)
              = "ZZZZZZ" & LF & "ZZZZZZ" & LF,
              "wrong state checked before block or table draws");
      Assert (Has_Selection (Wrong)
              and then Selected (Wrong) = 1
              and then Offset (Wrong) = 2,
              "wrong state object is untouched");

      --  Wrong state still raises on empty area.
      Raised := False;
      begin
         Tui.Widgets.Draw
           (Tbl, (X => 0, Y => 0, Width => 0, Height => 0),
            Buf, Wrong);
      exception
         when Constraint_Error =>
            Raised := True;
      end;
      Assert (Raised, "wrong state raises even for empty area");

      --  Good state draws block.
      Select_Row (S, 0);
      Tui.Widgets.Draw (Tbl, Area, Buf, S);
      declare
         Txt : constant String := Tui.Testing.To_Text (Buf);
      begin
         Assert (Txt
                 = Box_TL & Box_H & Box_H & Box_H & Box_H & Box_TR
                   & LF & Box_BL & Box_H & Box_H & Box_H & Box_H
                   & Box_BR & LF,
                 "valid table state draws block");
      end;

      --  Empty area leaves state and buffer untouched.
      V.Clear;
      V.Append (Row_2 ("A", "B"));
      Reset (S);
      Set_Offset (S, 2);
      Select_Cell (S, 3, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZZZ");
      Tui.Widgets.Draw
        (Make (Rows => V), (X => 0, Y => 0, Width => 0, Height => 0),
         Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "ZZZZZZ" & LF & "ZZZZZZ" & LF,
              "empty area leaves buffer untouched");
      Assert (Offset (S) = 2 and then Selected_Row (S) = 3
              and then Selected_Column (S) = 1,
              "empty area leaves table state untouched");

      --  Block padding larger than area leaves state untouched.
      declare
         Padded : constant Table :=
           Make (Rows => V,
                 Block => Tui.Widgets.Block.Make
                   (Kind => Tui.Widgets.Block.Plain,
                    Padding => (Horizontal => 2, Vertical => 2)));
      begin
         Area := (X => 0, Y => 0, Width => 3, Height => 3);
         Buf := Tui.Buffer.Create (Area);
         Tui.Widgets.Draw (Padded, Area, Buf, S);
         Assert (Offset (S) = 2 and then Selected_Row (S) = 3
                 and then Selected_Column (S) = 1,
                 "empty inner area leaves table state untouched");
         Assert (Sym_At (Buf, 0, 0) = Box_TL,
                 "block still draws when inner is empty");
      end;
   end Test_Wrong_State_And_Empty_Inner;

   --  Snapshots

   function Basic_Table return Table is
      V : Row_Vectors.Vector;
   begin
      V.Append (Row_3 ("Name", "Status", "Owner"));
      V.Append (Row_3 ("web", "running", "ops"));
      V.Append (Row_3 ("db", "stopped", "dba"));
      return
        Make (Rows => V,
              Widths => [Tui.Layout.Length (6),
                         Tui.Layout.Length (8),
                         Tui.Layout.Length (6)],
              Column_Spacing => 1,
              Style => Make_Style (Fg => Named (Tui.Style.White)));
   end Basic_Table;

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_Table, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   function Header_Footer_Table return Table is
      V : Row_Vectors.Vector;
      Tbl : Table;
   begin
      V.Append (Row_3 ("alpha", "ok", "1"));
      V.Append (Row_3 ("beta", "warn", "2"));
      V.Append (Row_3 ("gamma", "fail", "3"));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (8),
                         Tui.Layout.Length (8),
                         Tui.Layout.Length (6)],
              Column_Spacing => 1,
              Style => Make_Style (Fg => Named (Tui.Style.White)),
              Header_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Cyan),
                            Bold => True),
              Footer_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Green)));
      Tbl := Set_Header
        (Tbl, Row_3 ("Service", "State", "Count",
                     Style => Make_Style (Bold => True),
                     Bottom_Margin => 1));
      Tbl := Set_Footer
        (Tbl, Row_3 ("Total", "3", "rows", Top_Margin => 1));
      return Tbl;
   end Header_Footer_Table;

   procedure Draw_Header_Footer (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Header_Footer_Table, R, B);
   end Draw_Header_Footer;

   procedure Test_Snapshot_Header_Footer
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 26, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Header_Footer'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_header_footer.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_header_footer.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Header_Footer;

   function Widths_Flex_Table return Table is
      V : Row_Vectors.Vector;
      Tbl : Table;
   begin
      V.Append (Row_4 ("1", "web", "50%", "prod"));
      V.Append (Row_4 ("2", "db", "25%", "staging"));
      V.Append (Row_4 ("3", "cache", "25%", "dev"));
      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (4),
                         Tui.Layout.Percentage (20),
                         Tui.Layout.Ratio (1, 4),
                         Tui.Layout.Min (3)],
              Column_Spacing => 1,
              Flex_Mode => Tui.Layout.Space_Between,
              Style => Make_Style (Fg => Named (Tui.Style.White)),
              Header_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Yellow),
                            Bold => True));
      Tbl := Set_Header
        (Tbl, Row_4 ("ID", "Name", "Share", "Note",
                     Style => Make_Style (Bold => True)));
      return Tbl;
   end Widths_Flex_Table;

   procedure Draw_Widths_Flex (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Widths_Flex_Table, R, B);
   end Draw_Widths_Flex;

   procedure Test_Snapshot_Widths_Flex
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 36, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Widths_Flex'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_widths_flex.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_widths_flex.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Widths_Flex;

   function Highlights_Table return Table is
      V : Row_Vectors.Vector;
   begin
      V.Append (Row_3 ("Cell1", "Cell2", "Cell3"));
      V.Append (Row_3 ("Cell4", "Cell5", "Cell6"));
      V.Append (Row_3 ("Cell7", "Cell8", "Cell9"));
      return
        Make (Rows => V,
              Widths => [Tui.Layout.Length (5),
                         Tui.Layout.Length (5),
                         Tui.Layout.Length (5)],
              Column_Spacing => 1,
              Style => Make_Style (Fg => Named (Tui.Style.White)),
              Highlight_Symbol => ">>",
              Row_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Black),
                            Bg => Named (Tui.Style.Light_Red),
                            Bold => True),
              Column_Highlight_Style =>
                Make_Style (Bg => Named (Tui.Style.Blue)),
              Cell_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Black),
                            Bg => Named (Tui.Style.Light_Yellow),
                            Bold => True));
   end Highlights_Table;

   procedure Draw_Highlights (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : Table_State;
   begin
      Select_Cell (S, 1, 2);
      Tui.Widgets.Draw (Highlights_Table, R, B, S);
   end Draw_Highlights;

   procedure Test_Snapshot_Highlights
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Highlights'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_highlights.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_highlights.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Highlights;

   function Symbol_Table return Table is
      V : Row_Vectors.Vector;
   begin
      V.Append (Row_2 ("Service A", "running"));
      V.Append (Row_2 ("Service B", "degraded"));
      V.Append (Row_2 ("Service C", "stopped"));
      V.Append (Row_2 ("Service D", "starting"));
      return
        Make (Rows => V,
              Widths => [Tui.Layout.Length (8),
                         Tui.Layout.Length (8)],
              Column_Spacing => 2,
              Style => Make_Style (Fg => Named (Tui.Style.White)),
              Highlight_Symbol => "> ",
              Highlight_Spacing => Tui.Widgets.Always,
              Row_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Black),
                            Bg => Named (Tui.Style.Light_Cyan),
                            Bold => True));
   end Symbol_Table;

   procedure Draw_Highlight_Symbol (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : Table_State;
   begin
      Select_Row (S, 2);
      Tui.Widgets.Draw (Symbol_Table, R, B, S);
   end Draw_Highlight_Symbol;

   procedure Test_Snapshot_Highlight_Symbol
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Highlight_Symbol'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_highlight_symbol.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_highlight_symbol.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Highlight_Symbol;

   function Scrolled_Table return Table is
      V : Row_Vectors.Vector;
   begin
      for I in 0 .. 7 loop
         V.Append (Row_2 ("Item " & Img (I), "Value " & Img (I)));
      end loop;
      return
        Make (Rows => V,
              Widths => [Tui.Layout.Length (6),
                         Tui.Layout.Length (8)],
              Column_Spacing => 1,
              Style => Make_Style (Fg => Named (Tui.Style.White)),
              Highlight_Symbol => ">>",
              Row_Highlight_Style =>
                Make_Style (Fg => Named (Tui.Style.Black),
                            Bg => Named (Tui.Style.Light_Blue),
                            Bold => True));
   end Scrolled_Table;

   procedure Draw_Scrolled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : Table_State;
   begin
      Set_Offset (S, 2);
      Select_Row (S, 6);
      Tui.Widgets.Draw (Scrolled_Table, R, B, S);
   end Draw_Scrolled;

   procedure Test_Snapshot_Scrolled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 4);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Scrolled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_scrolled.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_scrolled.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Scrolled;

   function Styled_Table return Table is
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
      Ready_Text : Tui.Text.Text := Tui.Text.Empty_Text;
      Ready_Line : Tui.Text.Line;
      Tbl : Table;
   begin
      Ready_Line := Tui.Text.To_Line ("re");
      Ready_Line.Style := Make_Style (Underlined => True);
      Ready_Line.Spans.Clear;
      Ready_Line.Spans.Append
        (Tui.Text.To_Span
           ("re", Style => Make_Style
              (Fg => Named (Tui.Style.Light_Yellow))));
      Ready_Line.Spans.Append
        (Tui.Text.To_Span
           ("ady", Style => Make_Style
              (Fg => Named (Tui.Style.Light_Green), Bold => True)));
      Tui.Text.Push_Line (Ready_Text, Ready_Line);

      Cells.Append (Make_Cell ("alpha", Style => Make_Style
        (Fg => Named (Tui.Style.Light_Green))));
      Cells.Append (Make_Cell
        (Tui.Text.To_Line ("ok", Style => Make_Style
           (Fg => Named (Tui.Style.Light_Green)))));
      Cells.Append (Make_Cell
        (Ready_Text, Style => Make_Style
           (Fg => Named (Tui.Style.White))));
      V.Append (Make_Row (Cells, Style => Make_Style (Dim => True)));

      Cells.Clear;
      Cells.Append (Make_Cell
        ("merged summary", Column_Span => 2,
         Style => Make_Style (Fg => Named (Tui.Style.Light_Cyan))));
      Cells.Append (Make_Cell
        (Tui.Text.To_Line ("done", Style => Make_Style
           (Fg => Named (Tui.Style.Light_Green)))));
      V.Append (Make_Row (Cells));

      Cells.Clear;
      Cells.Append (Make_Cell ("empty", Style => Make_Style
        (Fg => Named (Tui.Style.Gray))));
      Cells.Append (Make_Cell ("", Style => Make_Style
        (Bg => Named (Tui.Style.Dark_Gray))));
      Cells.Append (Make_Cell
        (Tui.Text.To_Line ("warn", Style => Make_Style
           (Fg => Named (Tui.Style.Light_Red)),
           Align => Tui.Text.Right)));
      V.Append (Make_Row (Cells));

      Tbl :=
        Make (Rows => V,
              Widths => [Tui.Layout.Length (8),
                         Tui.Layout.Length (8),
                         Tui.Layout.Length (8)],
              Column_Spacing => 1,
              Block => Tui.Widgets.Block.Make
                (Kind => Tui.Widgets.Block.Rounded,
                 Padding => (Horizontal => 1, Vertical => 1),
                 Style => Make_Style (Bg => Named (Tui.Style.Black)),
                 Border_Style => Make_Style
                   (Fg => Named (Tui.Style.Light_Cyan)),
                 Title_Style => Make_Style
                   (Fg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Top_Title => "Table Demo",
                 Bottom_Title => "styles and block",
                 Title_Align => Tui.Text.Center),
              Style => Make_Style (Fg => Named (Tui.Style.White),
                                   Bg => Named (Tui.Style.Black)),
              Header_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Cyan),
                            Bold => True),
              Footer_Style =>
                Make_Style (Fg => Named (Tui.Style.Light_Yellow)));
      Tbl := Set_Header
        (Tbl, Row_3 ("Name", "State", "Note",
                     Style => Make_Style (Bold => True)));
      Tbl := Set_Footer
        (Tbl, Row_3 ("Total", "3 rows", "footer"));
      return Tbl;
   end Styled_Table;

   procedure Draw_Styles_Block (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Styled_Table, R, B);
   end Draw_Styles_Block;

   procedure Test_Snapshot_Styles_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 9);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styles_Block'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_styles_block.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_styles_block.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Styles_Block;

   function Wide_Table return Table is
      V : Row_Vectors.Vector;
      Cells : Cell_Vectors.Vector;
   begin
      Cells.Append (Make_Cell (Wide & Wide & Wide));
      Cells.Append (Make_Cell ("e" & Combining_Acute & "z"));
      Cells.Append (Make_Cell
        (Tui.Text.To_Line ("abcdef", Align => Tui.Text.Right)));
      V.Append (Make_Row (Cells));

      Cells.Clear;
      Cells.Append (Make_Cell (Wide & Wide & Wide & Wide));
      Cells.Append (Make_Cell ("abcdefgh"));
      Cells.Append (Make_Cell
        (Tui.Text.To_Line ("12345678", Align => Tui.Text.Right)));
      V.Append (Make_Row (Cells));

      Cells.Clear;
      Cells.Append (Make_Cell ("ab" & Wide));
      Cells.Append (Make_Cell (Wide & Wide & Wide));
      Cells.Append (Make_Cell ("ok"));
      V.Append (Make_Row (Cells));

      return
        Make (Rows => V,
              Widths => [Tui.Layout.Length (6),
                         Tui.Layout.Length (5),
                         Tui.Layout.Length (4)],
              Column_Spacing => 1,
              Style => Make_Style (Fg => Named (Tui.Style.White)));
   end Wide_Table;

   procedure Draw_Wide_Clip (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Wide_Table, R, B);
   end Draw_Wide_Clip;

   procedure Test_Snapshot_Wide_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 22, Height => 4);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Wide_Clip'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_wide_clip.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/table_wide_clip.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Wide_Clip;

end Test_Table;
