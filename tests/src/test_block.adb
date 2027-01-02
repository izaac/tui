with Ada.Strings.Unbounded;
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
with Tui.Widgets.Clear;

package body Test_Block is
   use AUnit.Assertions;
   use Tui.Widgets.Block;

   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;
   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;

   function Make_Style
     (Fg   : Tui.Style.Optional_Color := Tui.Style.Default_Style.Fg;
      Bg   : Tui.Style.Optional_Color := Tui.Style.Default_Style.Bg;
      Bold : Boolean := False) return Tui.Style.Style
   is
      Mods : constant Tui.Style.Modifier_Set :=
        (if Bold
         then Tui.Style.With_Modifier (Tui.Style.No_Modifiers,
                                        Tui.Style.Bold)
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

   function Is_Clear (C : Tui.Buffer.Cell) return Boolean is
     (Sym (C) = " " and then C.Style = Tui.Style.Default_Style
      and then not C.Skip);

   function Is_Empty (C : Tui.Buffer.Cell) return Boolean is
     ((Sym (C) = "" or else Sym (C) = " ")
      and then C.Style = Tui.Style.Default_Style
      and then not C.Skip);

   procedure Check_Borders
     (T        : in out AUnit.Test_Cases.Test_Case'Class;
      Kind     : Border_Kind;
      Expected : Tui.Symbols.Border_Set)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 4);
      Blk : constant Block := Make (Kind => Kind);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (Expected.Top_Left),
              "top-left corner bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0))
              = Tui.Symbols.Img (Expected.Top_Right),
              "top-right corner bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 0))
              = Tui.Symbols.Img (Expected.Horizontal_Top),
              "top horizontal bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1))
              = Tui.Symbols.Img (Expected.Vertical_Left),
              "left vertical bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 2))
              = Tui.Symbols.Img (Expected.Vertical_Right),
              "right vertical bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 3))
              = Tui.Symbols.Img (Expected.Horizontal_Bottom),
              "bottom horizontal bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 3))
              = Tui.Symbols.Img (Expected.Bottom_Left),
              "bottom-left corner bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 3))
              = Tui.Symbols.Img (Expected.Bottom_Right),
              "bottom-right corner bytes");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 2, 1)),
              "interior stays empty");
      Assert (Tui.Symbols.Img (Expected.Horizontal_Top)'Length = 3,
              "border glyph is three UTF-8 bytes");
   end Check_Borders;

   procedure Check_Snapshot_Pair
     (Name  : String;
      Area  : Tui.Geometry.Rect;
      Draw  : not null access procedure
        (F : in out Tui.Terminal.Frame);
      T     : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/" & Name & ".txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/" & Name & ".svg", Tui.Testing.To_SVG (B));
   end Check_Snapshot_Pair;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Clear_Intersection'Access,
         "Clear resets only the buffer intersection");
      Register_Routine
        (T, Test_Border_Sets'Access,
         "Block border kinds draw exact UTF-8 border sets");
      Register_Routine
        (T, Test_New_Borders'Access,
         "Dashed, quadrant and custom borders render");
      Register_Routine
        (T, Test_Custom_Border_Set'Access,
         "Custom border sets support directional glyphs");
      Register_Routine
        (T, Test_Small_Areas'Access,
         "Borders are safe on zero, one and two cell areas");
      Register_Routine
        (T, Test_Disabled_Sides'Access,
         "Disabled sides and corners are not drawn");
      Register_Routine
        (T, Test_Inner'Access,
         "Block Inner accounts for drawn borders and padding");
      Register_Routine
        (T, Test_Titles_Align'Access,
         "Block titles align left, center and right");
      Register_Routine
        (T, Test_Title_Clipping'Access,
         "Block titles clip to the border span");
      Register_Routine
        (T, Test_Title_Overflow_Alignment'Access,
         "Oversized Block titles clip to the aligned fragment");
      Register_Routine
        (T, Test_Titles_Per_Side'Access,
         "Block titles align independently per side");
      Register_Routine
        (T, Test_Titles_Styled_UTF8'Access,
         "Styled titles layer styles and align by display width");
      Register_Routine
        (T, Test_Styles'Access,
         "Block base, border and title styles");
      Register_Routine
        (T, Test_Snapshot'Access,
         "Block rounded card snapshot");
      Register_Routine
        (T, Test_Snapshot_Variants'Access,
         "Block dashed, quadrant, custom and styled title snapshots");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Block");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Clear_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 3);
      Buf   : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Clear : Tui.Widgets.Clear.Clear;
      C     : Tui.Buffer.Cell;
   begin
      Tui.Buffer.Set_String (Buf, 0, 0, "abcde");
      Tui.Buffer.Set_String (Buf, 0, 1, "fghij");
      Tui.Buffer.Set_String (Buf, 0, 2, "klmno");
      C := Tui.Buffer.Get (Buf, 1, 0);
      C.Skip := True;
      Tui.Buffer.Set (Buf, 1, 0, C);
      C := Tui.Buffer.Get (Buf, 2, 1);
      C.Style := Make_Style (Fg => Named (Tui.Style.Red));
      Tui.Buffer.Set (Buf, 2, 1, C);

      Tui.Widgets.Draw
        (Clear, (X => 1, Y => 0, Width => 2, Height => 2), Buf);

      Assert (Is_Clear (Tui.Buffer.Get (Buf, 1, 0)),
              "cleared Skip cell reset");
      Assert (Is_Clear (Tui.Buffer.Get (Buf, 2, 0)),
              "cleared top cell reset");
      Assert (Is_Clear (Tui.Buffer.Get (Buf, 2, 1)),
              "cleared styled cell reset");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "a",
              "left outside cell preserved");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 0)) = "d",
              "right outside cell preserved");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 2)) = "o",
              "bottom-right outside cell preserved");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = "f",
              "row outside column preserved");
   end Test_Clear_Intersection;

   procedure Test_Border_Sets
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
   begin
      Check_Borders (T, Plain, Tui.Symbols.Border_Plain);
      Check_Borders (T, Rounded, Tui.Symbols.Border_Rounded);
      Check_Borders (T, Double, Tui.Symbols.Border_Double);
      Check_Borders (T, Thick, Tui.Symbols.Border_Thick);
      Check_Borders
        (T, Light_Double_Dashed, Tui.Symbols.Border_Light_Double_Dashed);
      Check_Borders
        (T, Heavy_Double_Dashed, Tui.Symbols.Border_Heavy_Double_Dashed);
      Check_Borders
        (T, Light_Triple_Dashed, Tui.Symbols.Border_Light_Triple_Dashed);
      Check_Borders
        (T, Heavy_Triple_Dashed, Tui.Symbols.Border_Heavy_Triple_Dashed);
      Check_Borders
        (T, Light_Quadruple_Dashed,
         Tui.Symbols.Border_Light_Quadruple_Dashed);
      Check_Borders
        (T, Heavy_Quadruple_Dashed,
         Tui.Symbols.Border_Heavy_Quadruple_Dashed);
      Check_Borders (T, Quadrant_Inside, Tui.Symbols.Border_Quadrant_Inside);
      Check_Borders
        (T, Quadrant_Outside, Tui.Symbols.Border_Quadrant_Outside);
   end Test_Border_Sets;

   function Render_To_Text
     (Blk  : Block;
      Area : Tui.Geometry.Rect) return String
   is
      Buf    : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Result : Ada.Strings.Unbounded.Unbounded_String;
   begin
      Tui.Widgets.Draw (Blk, Area, Buf);
      for Row in 0 .. Natural (Area.Height) - 1 loop
         for Col in 0 .. Natural (Area.Width) - 1 loop
            declare
               S : constant String :=
                 Sym (Tui.Buffer.Get
                   (Buf,
                    Area.X + Tui.Geometry.Coordinate (Col),
                    Area.Y + Tui.Geometry.Coordinate (Row)));
            begin
               Ada.Strings.Unbounded.Append
                 (Result, (if S'Length > 0 then S else " "));
            end;
         end loop;
      end loop;
      return Ada.Strings.Unbounded.To_String (Result);
   end Render_To_Text;

   procedure Test_New_Borders
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area10 : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Inside_Expected : constant String :=
        "▗▄▄▄▄▄▄▄▄▖"
        & "▐        ▌"
        & "▝▀▀▀▀▀▀▀▀▘";
      Outside_Expected : constant String :=
        "▛▀▀▀▀▀▀▀▀▜"
        & "▌        ▐"
        & "▙▄▄▄▄▄▄▄▄▟";
      Dashed_Expected : constant String :=
        "┌╌╌╌╌╌╌╌╌┐"
        & "╎        ╎"
        & "└╌╌╌╌╌╌╌╌┘";
      Heavy_Triple_Expected : constant String :=
        "┏┅┅┅┅┅┅┅┅┓"
        & "┇        ┇"
        & "┗┅┅┅┅┅┅┅┅┛";
      Light_Quad_Expected : constant String :=
        "┌┈┈┈┈┈┈┈┈┐"
        & "┊        ┊"
        & "└┈┈┈┈┈┈┈┈┘";
   begin
      Assert (Render_To_Text (Make (Kind => Quadrant_Inside), Area10)
              = Inside_Expected,
              "quadrant inside matches ratatui 10x3 card");
      Assert (Render_To_Text (Make (Kind => Quadrant_Outside), Area10)
              = Outside_Expected,
              "quadrant outside matches ratatui 10x3 card");
      Assert (Render_To_Text (Make (Kind => Light_Double_Dashed), Area10)
              = Dashed_Expected,
              "light double dashed matches ratatui 10x3 card");
      Assert
        (Render_To_Text (Make (Kind => Heavy_Triple_Dashed), Area10)
         = Heavy_Triple_Expected,
         "heavy triple dashed uses ┅ sides and ┇ verticals");
      Assert
        (Render_To_Text (Make (Kind => Light_Quadruple_Dashed), Area10)
         = Light_Quad_Expected,
         "light quadruple dashed uses ┈ and ┊");
   end Test_New_Borders;

   procedure Test_Custom_Border_Set
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area10 : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Chars : constant Tui.Symbols.Border_Set :=
        (Top_Left => Tui.Symbols.Glyph_Of ("1"),
         Top_Right => Tui.Symbols.Glyph_Of ("2"),
         Bottom_Left => Tui.Symbols.Glyph_Of ("3"),
         Bottom_Right => Tui.Symbols.Glyph_Of ("4"),
         Vertical_Left => Tui.Symbols.Glyph_Of ("L"),
         Vertical_Right => Tui.Symbols.Glyph_Of ("R"),
         Horizontal_Top => Tui.Symbols.Glyph_Of ("T"),
         Horizontal_Bottom => Tui.Symbols.Glyph_Of ("B"));
      Expected : constant String :=
        "1TTTTTTTT2"
        & "L        R"
        & "3BBBBBBBB4";
      Blk : Block := Make (Kind => Custom, Border_Set => Chars);
   begin
      Assert (Render_To_Text (Blk, Area10) = Expected,
              "custom set renders ASCII corners and directional sides");
      Assert (Has_Border (Blk), "custom kind has a border");
      Blk := Set_Border_Set (Make (Kind => None), Chars);
      Assert (Has_Border (Blk), "Set_Border_Set switches to Custom");
      Assert (Render_To_Text (Blk, Area10) = Expected,
              "Set_Border_Set glyphs draw");
      Assert
        (Render_To_Text (Set_Kind (Blk, Rounded), Area10)
         = "╭────────╮"
           & "│        │"
           & "╰────────╯",
         "Set_Kind after custom switches border set");
   end Test_Custom_Border_Set;

   procedure Test_Small_Areas
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      function Cell_At
        (Blk  : Block;
         Area : Tui.Geometry.Rect;
         X, Y : Tui.Geometry.Coordinate) return String
      is
         Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw (Blk, Area, Buf);
         return Sym (Tui.Buffer.Get (Buf, X, Y));
      end Cell_At;
      One : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 1);
      Col : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 3);
      Row : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 3, Height => 1);
      Two : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 2);
      Empty : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 0, Height => 0);
      P : constant Tui.Symbols.Border_Set := Tui.Symbols.Border_Plain;
      Blk : constant Block := Make (Kind => Plain);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Empty);
   begin
      Tui.Widgets.Draw (Blk, Empty, Buf);
      Assert (Cell_At (Blk, One, 0, 0) = Tui.Symbols.Img (P.Bottom_Right),
              "1x1 area resolves deterministically to bottom-right");
      Assert (Cell_At (Blk, Col, 0, 0) = Tui.Symbols.Img (P.Top_Right)
              and then Cell_At (Blk, Col, 0, 1)
                = Tui.Symbols.Img (P.Vertical_Right)
              and then Cell_At (Blk, Col, 0, 2)
                = Tui.Symbols.Img (P.Bottom_Right),
              "1x3 column resolves corners and right vertical");
      Assert (Cell_At (Blk, Row, 0, 0) = Tui.Symbols.Img (P.Bottom_Left)
              and then Cell_At (Blk, Row, 1, 0)
                = Tui.Symbols.Img (P.Horizontal_Bottom)
              and then Cell_At (Blk, Row, 2, 0)
                = Tui.Symbols.Img (P.Bottom_Right),
              "3x1 row resolves corners and horizontal");
      Assert (Cell_At (Blk, Two, 0, 0) = Tui.Symbols.Img (P.Top_Left)
              and then Cell_At (Blk, Two, 1, 0)
                = Tui.Symbols.Img (P.Top_Right)
              and then Cell_At (Blk, Two, 0, 1)
                = Tui.Symbols.Img (P.Bottom_Left)
              and then Cell_At (Blk, Two, 1, 1)
                = Tui.Symbols.Img (P.Bottom_Right),
              "2x2 area draws four corners");
      --  Area larger than and offset from the buffer clips safely.
      declare
         Small_Buf : Tui.Buffer.Buffer :=
           Tui.Buffer.Create ((X => 2, Y => 0, Width => 3, Height => 2));
      begin
         Tui.Widgets.Draw
           (Make (Kind => Thick, Top_Title => "wide title"),
            (X => 0, Y => 0, Width => 5, Height => 3), Small_Buf);
         Assert (Sym (Tui.Buffer.Get (Small_Buf, 4, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Border_Thick.Top_Right),
                 "clipped area keeps visible top-right corner");
         Assert (Sym (Tui.Buffer.Get (Small_Buf, 2, 0)) = "i",
                 "title skips cells left of the buffer");
         Assert (Is_Empty (Tui.Buffer.Get (Small_Buf, 3, 1)),
                 "interior stays blank inside clipped buffer");
      end;
   end Test_Small_Areas;

   procedure Test_Disabled_Sides
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 4);
      P : constant Tui.Symbols.Border_Set := Tui.Symbols.Border_Plain;
      Blk : constant Block :=
        Make (Kind => Plain,
              Sides => (Top => True, Bottom => False,
                        Left => True, Right => False));
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      None_Blk : constant Block :=
        Make (Kind => None, Top_Title => "x",
              Style => Make_Style (Bg => Named (Tui.Style.Blue)));
      Styled : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img (P.Top_Left),
              "top-left corner drawn when top and left enabled");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0))
              = Tui.Symbols.Img (P.Horizontal_Top),
              "top-right has no corner when right disabled");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 3))
              = Tui.Symbols.Img (P.Vertical_Left),
              "bottom-left has no corner when bottom disabled");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 4, 3)),
              "bottom-right blank when both sides disabled");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 2, 3)),
              "bottom row not drawn");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1))
              = Tui.Symbols.Img (P.Vertical_Left),
              "left side drawn");

      Tui.Widgets.Draw (None_Blk, Area, Styled);
      Assert (Sym (Tui.Buffer.Get (Styled, 0, 0)) = ""
              or else Sym (Tui.Buffer.Get (Styled, 0, 0)) = " ",
              "kind None draws no border");
      Assert (Sym (Tui.Buffer.Get (Styled, 2, 0)) = ""
              or else Sym (Tui.Buffer.Get (Styled, 2, 0)) = " ",
              "kind None draws no title");
      Assert (Tui.Buffer.Get (Styled, 2, 1).Style.Bg.Set
              and then Tui.Buffer.Get (Styled, 2, 1).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "kind None still applies base style");
   end Test_Disabled_Sides;

   procedure Test_Inner
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 2, Y => 3, Width => 10, Height => 6);
      Padded : constant Block :=
        Make (Kind => Plain,
              Padding => (Horizontal => 1, Vertical => 1));
      Top_Only : constant Block :=
        Make (Kind => Plain,
              Sides => (Top => True, Bottom => False,
                        Left => False, Right => False));
      M : constant Tui.Geometry.Margin :=
        (Horizontal => 1, Vertical => 2);
      None_Block : constant Block := Make (Kind => None);
      Small : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 1);
      Tiny : constant Block :=
        Make (Kind => Plain,
              Padding => (Horizontal => 2, Vertical => 2));
      Built : Block := Make;
   begin
      Assert (Inner (Padded, Area) = (X => 4, Y => 5, Width => 6, Height => 2),
              "borders plus padding shrink inner area");
      Assert (Inner (Top_Only, Area) = (X => 2, Y => 4, Width => 10, Height => 5),
              "only drawn sides count");
      Assert (Inner (None_Block, Area) = Area,
              "kind None with no padding leaves area unchanged");

      Built := Set_Padding (Set_Kind (Built, None), M);
      Assert (Inner (Built, Area) = Tui.Geometry.Inner (Area, M),
              "kind None reduces to Geometry.Inner with padding");

      Assert (Inner (Tiny, Small) = (X => 3, Y => 3, Width => 0, Height => 0),
              "inner area saturates at zero size");
   end Test_Inner;

   procedure Test_Titles_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 4);
      Title_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Yellow), Bold => True);
      Border_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red));

      procedure Check
        (Align : Tui.Text.Alignment;
         Top_X : Tui.Geometry.Coordinate;
         Bottom_X : Tui.Geometry.Coordinate)
      is
         Blk : constant Block :=
           Make (Kind => Plain,
                 Top_Title => "Hi",
                 Bottom_Title => "b",
                 Title_Align => Align,
                 Border_Style => Border_Style,
                 Title_Style => Title_Style);
         Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw (Blk, Area, Buf);
         Assert (Sym (Tui.Buffer.Get (Buf, Top_X, 0)) = "H"
                 and then Sym (Tui.Buffer.Get (Buf, Top_X + 1, 0)) = "i",
                 "top title at expected columns");
         Assert (Sym (Tui.Buffer.Get (Buf, Bottom_X, 3)) = "b",
                 "bottom title at expected column");
         Assert (Tui.Buffer.Get (Buf, Top_X, 0).Style = Title_Style,
                 "title styled with Title_Style");
         Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
                 = Tui.Symbols.Img (Tui.Symbols.Border_Plain.Top_Left),
                 "corner preserved");
         Assert (Tui.Buffer.Get (Buf, 0, 0).Style = Border_Style,
                 "corner keeps Border_Style");
      end Check;
   begin
      Check (Tui.Text.Left, 1, 1);
      Check (Tui.Text.Center, 5, 5);
      Check (Tui.Text.Right, 9, 10);
   end Test_Titles_Align;

   procedure Test_Title_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 3);
      P : constant Tui.Symbols.Border_Set := Tui.Symbols.Border_Plain;
      Left_Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "ABCDEFGHIJ",
              Bottom_Title => "XYZ",
              Title_Align => Tui.Text.Left);
      Right_Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "ABCDEFGHIJ",
              Bottom_Title => "XYZ",
              Title_Align => Tui.Text.Right);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Expected : constant String := "ABCDEF";
      Right_Expected : constant String := "EFGHIJ";
   begin
      Tui.Widgets.Draw (Left_Blk, Area, Buf);
      for I in 0 .. 5 loop
         Assert (Sym (Tui.Buffer.Get (Buf, Tui.Geometry.Coordinate (1 + I), 0))
                 = String'(1 => Expected (Expected'First + I)),
                 "left title clipped to span");
      end loop;
      Assert (Sym (Tui.Buffer.Get (Buf, 7, 0))
              = Tui.Symbols.Img (P.Top_Right),
              "right corner survives clipped title");
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 2)) = "X"
              and then Sym (Tui.Buffer.Get (Buf, 3, 2)) = "Z",
              "left-aligned bottom title starts at span start");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Right_Blk, Area, Buf);
      for I in 0 .. 5 loop
         Assert
           (Sym (Tui.Buffer.Get
                   (Buf, Tui.Geometry.Coordinate (1 + I), 0))
            = String'(1 => Right_Expected (Right_Expected'First + I)),
            "oversized right title clips to trailing fragment");
      end loop;
      Assert (Sym (Tui.Buffer.Get (Buf, 7, 0))
              = Tui.Symbols.Img (P.Top_Right),
              "corner survives oversized right title");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 2)) = "X"
              and then Sym (Tui.Buffer.Get (Buf, 6, 2)) = "Z",
              "right-aligned bottom title ends at span end");
   end Test_Title_Clipping;

   procedure Test_Titles_Per_Side
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 4);
      function Top_X_Of (Blk : Block) return Tui.Geometry.Coordinate is
         Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw (Blk, Area, Buf);
         for X in 0 .. 11 loop
            if Sym (Tui.Buffer.Get
                      (Buf, Tui.Geometry.Coordinate (X), 0)) = "T"
            then
               return Tui.Geometry.Coordinate (X);
            end if;
         end loop;
         return 0;
      end Top_X_Of;
      function Bottom_X_Of (Blk : Block) return Tui.Geometry.Coordinate is
         Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw (Blk, Area, Buf);
         for X in 0 .. 11 loop
            if Sym (Tui.Buffer.Get
                      (Buf, Tui.Geometry.Coordinate (X), 3)) = "B"
            then
               return Tui.Geometry.Coordinate (X);
            end if;
         end loop;
         return 0;
      end Bottom_X_Of;
      Base : constant Block :=
        Make (Kind => Plain, Top_Title => "T", Bottom_Title => "B");
      Blk : Block;
   begin
      Assert (Top_X_Of (Make (Kind => Plain, Top_Title => "T",
                              Bottom_Title => "B",
                              Title_Align => Tui.Text.Center)) = 5
              and then Bottom_X_Of
                (Make (Kind => Plain, Top_Title => "T",
                       Bottom_Title => "B",
                       Title_Align => Tui.Text.Center)) = 5,
              "Title_Align sets both sides");
      Assert (Top_X_Of
                (Make (Kind => Plain, Top_Title => "T",
                       Bottom_Title => "B",
                       Title_Align => Tui.Text.Center,
                       Top_Title_Align => Tui.Text.Right)) = 10
              and then Bottom_X_Of
                (Make (Kind => Plain, Top_Title => "T",
                       Bottom_Title => "B",
                       Title_Align => Tui.Text.Center,
                       Top_Title_Align => Tui.Text.Right)) = 5,
              "Make per-title align overrides Title_Align when not Left");
      Blk := Set_Top_Title_Align (Base, Tui.Text.Right);
      Assert (Top_X_Of (Blk) = 10 and then Bottom_X_Of (Blk) = 1,
              "Set_Top_Title_Align changes top only");
      Blk := Set_Bottom_Title_Align (Blk, Tui.Text.Center);
      Assert (Top_X_Of (Blk) = 10 and then Bottom_X_Of (Blk) = 5,
              "Set_Bottom_Title_Align changes bottom only");
      Blk := Set_Title_Align (Blk, Tui.Text.Right);
      Assert (Top_X_Of (Blk) = 10 and then Bottom_X_Of (Blk) = 10,
              "Set_Title_Align resets both sides");
      Blk := Set_Top_Title (Blk, "T");
      Assert (Top_X_Of (Blk) = 10,
              "Set_Top_Title String keeps alignment");
   end Test_Titles_Per_Side;

   procedure Test_Titles_Styled_UTF8
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 4);
      Title_Base : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Line_Style : constant Tui.Style.Style :=
        Make_Style (Bold => True);
      Span_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red));
      Line : Tui.Text.Line := Tui.Text.To_Line ("");
      Blk  : Block;
      Buf  : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Expected : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Style.Patch (Title_Base, Line_Style), Span_Style);
   begin
      Line.Spans.Clear;
      Line.Style := Line_Style;
      Tui.Text.Push_Span (Line, Tui.Text.To_Span ("AB", Span_Style));
      Tui.Text.Push_Span
        (Line, Tui.Text.To_Span ("CD", Make_Style
          (Fg => Named (Tui.Style.Light_Green))));
      Blk :=
        Set_Top_Title
          (Make (Kind => Plain, Title_Style => Title_Base,
                 Top_Title_Align => Tui.Text.Left), Line);
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = "A"
              and then Sym (Tui.Buffer.Get (Buf, 4, 0)) = "D",
              "styled title draws all spans");
      Assert (Tui.Buffer.Get (Buf, 1, 0).Style = Expected,
              "Title_Style patched by line then span style");
      Assert (Tui.Buffer.Get (Buf, 3, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 3, 0).Style.Bg.Value.Name
                = Tui.Style.Blue
              and then Tui.Buffer.Get (Buf, 3, 0).Style.Fg.Value.Name
                = Tui.Style.Light_Green,
              "second span keeps Title_Style background");

      --  Wide and combining titles use display width for alignment.
      Buf := Tui.Buffer.Create (Area);
      Blk :=
        Set_Bottom_Title
          (Make (Kind => Plain, Bottom_Title_Align => Tui.Text.Center),
           Tui.Text.To_Line ("界"));
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 3)) = "界"
              and then Tui.Buffer.Get (Buf, 6, 3).Skip
              and then Sym (Tui.Buffer.Get (Buf, 4, 3)) = "─",
              "wide title centers by display width with skip cell");

      Buf := Tui.Buffer.Create (Area);
      Blk :=
        Set_Top_Title
          (Make (Kind => Plain, Top_Title_Align => Tui.Text.Right),
           Tui.Text.To_Line
             ("e" & [Character'Val (16#CC#), Character'Val (16#81#)]));
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 10, 0))
              = "e" & [Character'Val (16#CC#), Character'Val (16#81#)],
              "combining mark attaches and width is one");
      Assert (Sym (Tui.Buffer.Get (Buf, 11, 0))
              = Tui.Symbols.Img (Tui.Symbols.Border_Plain.Top_Right),
              "right corner remains after combining title");

      --  Wide glyph that does not fit at the clip edge is not written.
      Buf := Tui.Buffer.Create
        ((X => 0, Y => 0, Width => 4, Height => 3));
      Blk :=
        Set_Top_Title
          (Make (Kind => Plain, Top_Title_Align => Tui.Text.Left),
           Tui.Text.To_Line ("a界"));
      Tui.Widgets.Draw (Blk, (X => 0, Y => 0, Width => 4, Height => 3), Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = "─"
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "┐",
              "wide title clips whole glyph at span edge");

      --  Padding does not move titles; only borders inset the title span.
      Buf := Tui.Buffer.Create (Area);
      Blk :=
        Make (Kind => Plain, Top_Title => "T",
              Padding => (Horizontal => 2, Vertical => 1),
              Title_Align => Tui.Text.Center);
      Tui.Widgets.Draw (Blk, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 0)) = "T",
              "title centers on full border span ignoring padding");

      --  Kind None and disabled top side suppress titles.
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Make (Kind => None, Top_Title => "T", Bottom_Title => "B",
               Style => Make_Style (Bg => Named (Tui.Style.Blue))),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) /= "T"
              and then Sym (Tui.Buffer.Get (Buf, 1, 3)) /= "B",
              "Kind None draws no titles");
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw
        (Make (Kind => Plain, Top_Title => "T", Bottom_Title => "B",
               Sides => (Top => False, Bottom => True,
                         Left => True, Right => True)),
         Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) /= "T"
              and then Sym (Tui.Buffer.Get (Buf, 1, 3)) = "B",
              "disabled top side suppresses top title only");
   end Test_Titles_Styled_UTF8;

   procedure Test_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 1, Y => 1, Width => 6, Height => 3);
      Base : constant Tui.Style.Style :=
        Make_Style (Bg => Named (Tui.Style.Blue));
      Border_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Red));
      Title_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Yellow), Bold => True);
      Pre_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Green));
      Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "T",
              Style => Base,
              Border_Style => Border_Style,
              Title_Style => Title_Style);
      Buf : Tui.Buffer.Buffer :=
        Tui.Buffer.Create ((X => 0, Y => 0, Width => 8, Height => 5));
      Inner_Cell : Tui.Buffer.Cell;
   begin
      Inner_Cell := Tui.Buffer.Get (Buf, 3, 2);
      Inner_Cell.Symbol :=
        Tui.Buffer.Symbol_Strings.To_Bounded_String ("g");
      Inner_Cell.Style := Pre_Style;
      Tui.Buffer.Set (Buf, 3, 2, Inner_Cell);

      Tui.Widgets.Draw (Blk, Area, Buf);

      Assert (Tui.Buffer.Get (Buf, 2, 2).Style = Base,
              "inner area receives base style");
      Assert (Tui.Buffer.Get (Buf, 3, 2).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 3, 2).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "base style patches existing background");
      Assert (Tui.Buffer.Get (Buf, 3, 2).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 3, 2).Style.Fg.Value.Name
                = Tui.Style.Green,
              "base style patch keeps existing foreground");
      Assert (Sym (Tui.Buffer.Get (Buf, 3, 2)) = "g",
              "base style keeps existing symbol");
      Assert (Tui.Buffer.Get (Buf, 1, 1).Style = Border_Style,
              "corner uses Border_Style");
      Assert (Tui.Buffer.Get (Buf, 3, 1).Style = Border_Style,
              "non-title border uses Border_Style");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 1)) = "T"
              and then Tui.Buffer.Get (Buf, 2, 1).Style = Title_Style,
              "title uses Title_Style");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 0, 0))
              and then Is_Empty (Tui.Buffer.Get (Buf, 7, 4)),
              "cells outside Area untouched");
   end Test_Styles;

   Snapshot_Block : constant Block :=
     Make
       (Kind => Rounded,
        Padding => (Horizontal => 1, Vertical => 1),
        Style => Make_Style (Bg => Named (Tui.Style.Blue)),
        Border_Style => Make_Style (Fg => Named (Tui.Style.Light_Cyan)),
        Title_Style =>
          Make_Style (Fg => Named (Tui.Style.Light_Yellow), Bold => True),
        Top_Title => "Status",
        Bottom_Title => "bottom",
        Title_Align => Tui.Text.Center,
        Bottom_Title_Align => Tui.Text.Right);

   procedure Draw_Block_Snapshot (F : in out Tui.Terminal.Frame) is
      B     : Tui.Buffer.Buffer renames F.B.all;
      R     : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      Inner : constant Tui.Geometry.Rect :=
        Tui.Widgets.Block.Inner (Snapshot_Block, R);
      Fg    : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Green), Bold => True);
   begin
      Tui.Widgets.Draw (Snapshot_Block, R, B);
      Tui.Buffer.Set_String (B, Inner.X, Inner.Y, "inner content", Fg);
   end Draw_Block_Snapshot;

   procedure Test_Snapshot
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 10);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Block_Snapshot'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/block.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/block.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot;

   Custom_Ascii : constant Tui.Symbols.Border_Set :=
     (Top_Left => Tui.Symbols.Glyph_Of ("+"),
      Top_Right => Tui.Symbols.Glyph_Of ("+"),
      Bottom_Left => Tui.Symbols.Glyph_Of ("+"),
      Bottom_Right => Tui.Symbols.Glyph_Of ("+"),
      Vertical_Left => Tui.Symbols.Glyph_Of ("|"),
      Vertical_Right => Tui.Symbols.Glyph_Of ("|"),
      Horizontal_Top => Tui.Symbols.Glyph_Of ("-"),
      Horizontal_Bottom => Tui.Symbols.Glyph_Of ("="));

   Dashed_Card : constant Block :=
     Make
       (Kind => Light_Double_Dashed,
        Border_Style => Make_Style (Fg => Named (Tui.Style.Light_Cyan)),
        Top_Title => "dashed",
        Title_Align => Tui.Text.Center);

   Quadrant_Card : constant Block :=
     Make
       (Kind => Quadrant_Outside,
        Border_Style => Make_Style (Fg => Named (Tui.Style.Light_Magenta)),
        Top_Title => "quad",
        Bottom_Title => "out",
        Title_Align => Tui.Text.Left);

   Custom_Card : constant Block :=
     Make
       (Kind => Custom,
        Border_Set => Custom_Ascii,
        Border_Style => Make_Style (Fg => Named (Tui.Style.Light_Green)),
        Top_Title => "custom",
        Bottom_Title => "user",
        Top_Title_Align => Tui.Text.Right,
        Bottom_Title_Align => Tui.Text.Center,
        Title_Style =>
          Make_Style (Fg => Named (Tui.Style.Light_Yellow), Bold => True));

   Titles_Card : constant Block :=
     Make
       (Kind => Rounded,
        Border_Style => Make_Style (Fg => Named (Tui.Style.Light_Cyan)),
        Top_Title_Align => Tui.Text.Right,
        Bottom_Title_Align => Tui.Text.Center,
        Title_Style =>
          Make_Style (Fg => Named (Tui.Style.Light_Yellow), Bold => True));

   function Styled_Title_Line return Tui.Text.Line is
      L : Tui.Text.Line;
   begin
      L.Style := Make_Style (Bold => True);
      Tui.Text.Push_Span
        (L, Tui.Text.To_Span
          ("Bold", Make_Style (Fg => Named (Tui.Style.Light_Red))));
      Tui.Text.Push_Span
        (L, Tui.Text.To_Span
          (" title", Make_Style (Fg => Named (Tui.Style.Light_Cyan))));
      return L;
   end Styled_Title_Line;

   procedure Draw_Dashed_Card (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Dashed_Card, R, B);
      Tui.Buffer.Set_String (B, 2, 2, "dashed border");
   end Draw_Dashed_Card;

   procedure Draw_Quadrant_Card (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Quadrant_Card, R, B);
      Tui.Buffer.Set_String (B, 2, 2, "quadrant border");
   end Draw_Quadrant_Card;

   procedure Draw_Custom_Card (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Custom_Card, R, B);
      Tui.Buffer.Set_String (B, 2, 2, "custom set");
   end Draw_Custom_Card;

   procedure Draw_Titles_Card (F : in out Tui.Terminal.Frame) is
      B  : Tui.Buffer.Buffer renames F.B.all;
      R  : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      Bl : Block := Set_Top_Title (Titles_Card, Styled_Title_Line);
   begin
      Bl := Set_Bottom_Title
        (Bl, Tui.Text.To_Line
          ("bottom", Style => Make_Style (Fg => Named (Tui.Style.Light_Green))));
      Tui.Widgets.Draw (Bl, R, B);
      Tui.Buffer.Set_String (B, 2, 2, "styled titles");
   end Draw_Titles_Card;

   procedure Test_Snapshot_Variants
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 28, Height => 6);
   begin
      Check_Snapshot_Pair ("block_dashed", Area, Draw_Dashed_Card'Access, T);
      Check_Snapshot_Pair
        ("block_quadrant", Area, Draw_Quadrant_Card'Access, T);
      Check_Snapshot_Pair ("block_custom", Area, Draw_Custom_Card'Access, T);
      Check_Snapshot_Pair
        ("block_titles_styled", Area, Draw_Titles_Card'Access, T);
   end Test_Snapshot_Variants;

   procedure Test_Title_Overflow_Alignment
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 3);
      P : constant Tui.Symbols.Border_Set := Tui.Symbols.Border_Plain;
      Left_Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "ABCDEFGHIJ",
              Bottom_Title => "abcdefghij",
              Title_Align => Tui.Text.Left);
      Center_Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "ABCDEFGHIJ",
              Bottom_Title => "abcdefghij",
              Title_Align => Tui.Text.Center);
      Right_Blk : constant Block :=
        Make (Kind => Plain,
              Top_Title => "ABCDEFGHIJ",
              Bottom_Title => "abcdefghij",
              Title_Align => Tui.Text.Right);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);

      procedure Check_Row
        (Row      : Natural;
         Expected : String;
         Message  : String)
      is
      begin
         for I in 0 .. 5 loop
            Assert
              (Sym (Tui.Buffer.Get
                      (Buf, Tui.Geometry.Coordinate (I + 1),
                       Tui.Geometry.Coordinate (Row)))
               = String'(1 => Expected (Expected'First + I)),
               Message);
         end loop;
      end Check_Row;

      procedure Check_Corners (Message : String) is
      begin
         Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
                 = Tui.Symbols.Img (P.Top_Left)
                 and then Sym (Tui.Buffer.Get (Buf, 7, 0))
                   = Tui.Symbols.Img (P.Top_Right),
                 Message);
      end Check_Corners;
   begin
      Tui.Widgets.Draw (Left_Blk, Area, Buf);
      Check_Row (0, "ABCDEF", "left oversized top keeps leading fragment");
      Check_Row (2, "abcdef", "left oversized bottom keeps leading fragment");
      Check_Corners ("left oversized title keeps corners");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Center_Blk, Area, Buf);
      Check_Row (0, "CDEFGH", "center oversized top skips leading cells");
      Check_Row (2, "cdefgh", "center oversized bottom skips leading cells");
      Check_Corners ("center oversized title keeps corners");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Right_Blk, Area, Buf);
      Check_Row (0, "EFGHIJ", "right oversized top keeps trailing fragment");
      Check_Row (2, "efghij", "right oversized bottom keeps trailing fragment");
      Check_Corners ("right oversized title keeps corners");
   end Test_Title_Overflow_Alignment;

end Test_Block;
