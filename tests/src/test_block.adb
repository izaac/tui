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
              = Tui.Symbols.Img (Expected.Horizontal),
              "top horizontal bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1))
              = Tui.Symbols.Img (Expected.Vertical),
              "left vertical bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 2))
              = Tui.Symbols.Img (Expected.Vertical),
              "right vertical bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 3))
              = Tui.Symbols.Img (Expected.Horizontal),
              "bottom horizontal bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 3))
              = Tui.Symbols.Img (Expected.Bottom_Left),
              "bottom-left corner bytes");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 3))
              = Tui.Symbols.Img (Expected.Bottom_Right),
              "bottom-right corner bytes");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 2, 1)),
              "interior stays empty");
      Assert (Tui.Symbols.Img (Expected.Horizontal)'Length = 3,
              "border glyph is three UTF-8 bytes");
   end Check_Borders;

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
        (T, Test_Styles'Access,
         "Block base, border and title styles");
      Register_Routine
        (T, Test_Snapshot'Access,
         "Block rounded card snapshot");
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
   end Test_Border_Sets;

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
              = Tui.Symbols.Img (P.Horizontal),
              "top-right has no corner when right disabled");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 3))
              = Tui.Symbols.Img (P.Vertical),
              "bottom-left has no corner when bottom disabled");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 4, 3)),
              "bottom-right blank when both sides disabled");
      Assert (Is_Empty (Tui.Buffer.Get (Buf, 2, 3)),
              "bottom row not drawn");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1))
              = Tui.Symbols.Img (P.Vertical),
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
      None_Block : Block := Make (Kind => None);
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
         Assert (Sym (Tui.Buffer.Get (Buf, Tui.Geometry.Coordinate (1 + I), 0))
                 = String'(1 => Expected (Expected'First + I)),
                 "oversized right title clips from span start");
      end loop;
      Assert (Sym (Tui.Buffer.Get (Buf, 7, 0))
              = Tui.Symbols.Img (P.Top_Right),
              "corner survives oversized right title");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 2)) = "X"
              and then Sym (Tui.Buffer.Get (Buf, 6, 2)) = "Z",
              "right-aligned bottom title ends at span end");
   end Test_Title_Clipping;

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
        Title_Align => Tui.Text.Center);

   procedure Draw_Block_Snapshot (F : in out Tui.Terminal.Frame) is
      B      : Tui.Buffer.Buffer renames F.B.all;
      R      : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      Inner  : constant Tui.Geometry.Rect :=
        Tui.Widgets.Block.Inner (Snapshot_Block, R);
      Fg     : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Green), Bold => True);
      Title_Style : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Yellow), Bold => True);
      Bottom : constant String := "bottom";
      --  Block has one alignment for both titles; the card shows a
      --  centered top title from Block plus a right-aligned bottom title
      --  drawn inside the border span with the buffer primitive.
      Bottom_X : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Right (R) - 1
        - Tui.Geometry.Coordinate (Bottom'Length);
   begin
      Tui.Widgets.Draw (Snapshot_Block, R, B);
      Tui.Buffer.Set_Line
        (B, Bottom_X, Tui.Geometry.Bottom (R) - 1,
         Tui.Text.To_Line (Bottom, Style => Title_Style),
         Max_Width => Bottom'Length);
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

end Test_Block;
