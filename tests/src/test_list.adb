with Ada.Characters.Latin_1;
with Ada.Strings;
with Ada.Strings.Fixed;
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
with Tui.Widgets.List;
with Tui.Widgets.State;

package body Test_List is
   use AUnit.Assertions;
   use Tui.Widgets.List;
   use Tui.Widgets.State;

   use type Tui.Geometry.Coordinate;
   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;

   LF : constant Character := Ada.Characters.Latin_1.LF;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Both));

   function Make_Style
     (Fg         : Tui.Style.Optional_Color :=
        Tui.Style.Default_Style.Fg;
      Bg         : Tui.Style.Optional_Color :=
        Tui.Style.Default_Style.Bg;
      Bold       : Boolean := False;
      Underlined : Boolean := False) return Tui.Style.Style
   is
      Mods : Tui.Style.Modifier_Set := Tui.Style.No_Modifiers;
   begin
      if Bold then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Bold);
      end if;
      if Underlined then
         Mods := Tui.Style.With_Modifier (Mods, Tui.Style.Underlined);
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

   function Sym (C : Tui.Buffer.Cell) return String is
     (Tui.Buffer.Symbol_Strings.To_String (C.Symbol));

   function Base_Style return Tui.Style.Style is
     (Make_Style
        (Fg => Named (Tui.Style.White),
         Bg => Named (Tui.Style.Blue)));

   function Seven_Items return List is
      L : List := Make;
   begin
      for I in 0 .. 6 loop
         L := Add_Item (L, "Item " & Img (I));
      end loop;
      return L;
   end Seven_Items;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Basic_And_Empty'Access,
         "List basics, builders and empty rendering");
      Register_Routine
        (T, Test_Selection_And_Clamp'Access,
         "List selection highlight, style and clamping");
      Register_Routine
        (T, Test_Highlight_Symbol_Spacing'Access,
         "List highlight symbol spacing and clipping");
      Register_Routine
        (T, Test_Multi_Line_And_Repeat'Access,
         "List multi-line items and symbol repeat");
      Register_Routine
        (T, Test_Scroll_And_Offset'Access,
         "List scroll offset and selection visibility");
      Register_Routine
        (T, Test_Direction_Bottom_Up'Access,
         "List bottom-to-top direction");
      Register_Routine
        (T, Test_Block_Styles_And_Align'Access,
         "List block, style layering and alignment");
      Register_Routine
        (T, Test_Wide_And_Clip'Access,
         "List wide glyphs, combining marks and clip");
      Register_Routine
        (T, Test_Wrong_State'Access,
         "List rejects the wrong state type safely");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "List basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Selected'Access,
         "List selected snapshot");
      Register_Routine
        (T, Test_Snapshot_Highlight_Symbol'Access,
         "List highlight symbol snapshot");
      Register_Routine
        (T, Test_Snapshot_Repeat_Highlight'Access,
         "List repeat highlight snapshot");
      Register_Routine
        (T, Test_Snapshot_Scrolled'Access,
         "List scrolled snapshot");
      Register_Routine
        (T, Test_Snapshot_Bottom_Up'Access,
         "List bottom-to-top snapshot");
      Register_Routine
        (T, Test_Snapshot_Block'Access,
         "List block and styles snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_List");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Basic_And_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Buf : Tui.Buffer.Buffer;
      L : List := Make;
      Item : ListItem;
      Txt : constant Tui.Text.Text :=
        Tui.Text.To_Text ("x" & LF & "yy");
      V : Item_Vectors.Vector;
      L2 : List;
      L3 : List;
      Empty_L : constant List := Make (Style => Base_Style);
      S : List_State;
   begin
      L := Add_Item (L, "Alpha");
      L := Add_Item (L, "Beta");
      Assert (Length (L) = 2 and then not Is_Empty (L),
              "Add_Item grows list");
      Assert (Length (Make) = 0 and then Is_Empty (Make),
              "default list is empty");

      Item := Make (Txt, Style => Base_Style);
      Assert (Height (Item) = 2 and then Width (Item) = 2,
              "ListItem height and width measure Text");
      Assert (Item.Style = Base_Style,
              "Make stores item style");
      Assert (Height (New_Item ("abc")) = 1
              and then Width (New_Item ("abc")) = 3,
              "New_Item String creates one line");
      Assert (Height (New_Item ("")) = 1,
              "empty String item has one empty line");
      Assert (Height (New_Item (Tui.Text.To_Line ("L"))) = 1,
              "New_Item Line creates one line");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = "Alpha" & LF & "Beta" & LF & LF,
              "stateless list draws items top to bottom");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "stateless list has no selection highlight");

      V.Append (New_Item ("One"));
      V.Append (New_Item ("Two"));
      L2 := Set_Items (L, V);
      Assert (Length (L2) = 2, "Set_Items replaces items");
      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 10, Height => 2));
      Tui.Widgets.Draw (L2, Tui.Buffer.Area (Buf), Buf);
      Assert (Tui.Testing.To_Text (Buf) = "One" & LF & "Two" & LF,
              "Set_Items renders new vector");

      L3 := Add_Item (Make, "One", Style => Base_Style);
      Buf := Tui.Buffer.Create ((X => 0, Y => 0, Width => 8, Height => 1));
      Tui.Widgets.Draw (L3, Tui.Buffer.Area (Buf), Buf);
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "Add_Item String applies item style");

      Buf := Tui.Buffer.Create (Area);
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 2, "ZZZZZZZZZZ");
      Tui.Widgets.Draw (Empty_L, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 9, 2)) = " ",
              "empty list clears content area");
      declare
         C : constant Tui.Buffer.Cell :=
           Tui.Buffer.Get (Buf, 0, 0);
      begin
         Assert (C.Style.Bg.Set
                 and then C.Style.Bg.Value.Name = Tui.Style.Blue
                 and then C.Style.Fg.Set
                 and then C.Style.Fg.Value.Name = Tui.Style.White,
                 "empty list applies base style");
      end;

      Set_Selected (S, 2);
      Set_Offset (S, 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Empty_L, Area, Buf, S);
      Assert (not Has_Selection (S) and then Offset (S) = 0,
              "empty list resets selection and offset");
   end Test_Basic_And_Empty;

   procedure Test_Selection_And_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 12, Height => 4);
      Buf : Tui.Buffer.Buffer;
      L : List :=
        Make
          (Style => Make_Style
             (Fg => Named (Tui.Style.White),
              Bg => Named (Tui.Style.Blue)),
           Highlight_Style => Make_Style
             (Fg => Named (Tui.Style.Black),
              Bg => Named (Tui.Style.Light_Yellow),
              Bold => True));
      S : List_State;
   begin
      L := Add_Item (L, "One");
      L := Add_Item (L, "Two");
      L := Add_Item (L, "Three");
      Set_Selected (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "One" & LF & "Two" & LF & "Three" & LF & LF,
              "selected list renders same text layout");
      Declare_Cells : declare
         Sel : constant Tui.Buffer.Cell := Tui.Buffer.Get (Buf, 0, 1);
         End_Row : constant Tui.Buffer.Cell :=
           Tui.Buffer.Get (Buf, 11, 1);
         Plain : constant Tui.Buffer.Cell := Tui.Buffer.Get (Buf, 0, 0);
      begin
         Assert (Sel.Style.Fg.Set
                 and then Sel.Style.Fg.Value.Name = Tui.Style.Black
                 and then Sel.Style.Bg.Value.Name
                   = Tui.Style.Light_Yellow
                 and then Tui.Style.Has
                   (Sel.Style.Modifiers, Tui.Style.Bold),
                 "selected row gets highlight style");
         Assert (End_Row.Style.Bg.Set
                 and then End_Row.Style.Bg.Value.Name
                   = Tui.Style.Light_Yellow,
                 "highlight patches full content width");
         Assert (Plain.Style.Fg.Set
                 and then Plain.Style.Fg.Value.Name = Tui.Style.White
                 and then Plain.Style.Bg.Value.Name = Tui.Style.Blue
                 and then not Tui.Style.Has
                   (Plain.Style.Modifiers, Tui.Style.Bold),
                 "unselected row keeps base style");
      end Declare_Cells;

      Set_Selected (S, 9);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Selected (S) = 2,
              "out of range selection clamps to last item");
      Assert (Tui.Buffer.Get (Buf, 0, 2).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 0, 2).Style.Bg.Value.Name
                = Tui.Style.Light_Yellow,
              "clamped selection highlights last item");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 0).Style.Modifiers,
                 Tui.Style.Bold),
              "first row not highlighted after clamp");

      Clear_Selection (S);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (not Has_Selection (S) and then Offset (S) = 0,
              "Clear_Selection keeps state cleared");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 2).Style.Modifiers,
                 Tui.Style.Bold),
              "cleared selection removes highlight");

      declare
         Area2 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         L_Def : constant List := Add_Item (Make, "A");
         S2 : List_State;
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area2);
      begin
         Set_Selected (S2, 0);
         Tui.Widgets.Draw (L_Def, Area2, B2, S2);
         Assert (Tui.Style.Has
                   (Tui.Buffer.Get (B2, 0, 0).Style.Modifiers,
                    Tui.Style.Reversed),
                 "default highlight style is reversed");
         Assert (not Tui.Style.Has
                   (Tui.Buffer.Get (B2, 0, 1).Style.Modifiers,
                    Tui.Style.Reversed),
                 "blank row not highlighted");
      end;
   end Test_Selection_And_Clamp;

   procedure Test_Highlight_Symbol_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      L : List := Make;
      Buf : Tui.Buffer.Buffer;
      S : List_State;
   begin
      L := Add_Item (L, "Item 0");
      L := Add_Item (L, "Item 1");
      L := Set_Highlight_Symbol (L, ">>");
      Set_Selected (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "  Item 0" & LF & ">>Item 1" & LF & LF,
              "highlight symbol occupies display width only");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = ">"
              and then Sym (Tui.Buffer.Get (Buf, 1, 1)) = ">"
              and then Sym (Tui.Buffer.Get (Buf, 2, 1)) = "I",
              "symbol directly precedes item without extra space");
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 1).Style.Modifiers,
                 Tui.Style.Reversed),
              "selected symbol gets highlight style");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = "I",
              "unselected rows reserve blank gutter");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "unselected gutter is not highlighted");

      declare
         Area2 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 2);
         S_None : List_State;
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area2);
         L_Always : constant List :=
           Set_Highlight_Spacing (L, Tui.Widgets.Always);
         L_Never : constant List :=
           Set_Highlight_Spacing (L, Tui.Widgets.Never);
         S_Sel : List_State;
      begin
         B2 := Tui.Buffer.Create (Area2);
         Tui.Widgets.Draw (L, Area2, B2, S_None);
         Assert (Tui.Testing.To_Text (B2)
                 = "Item 0" & LF & "Item 1" & LF,
                 "When_Selected without selection has no gutter");

         B2 := Tui.Buffer.Create (Area2);
         Tui.Widgets.Draw (L_Always, Area2, B2, S_None);
         Assert (Tui.Testing.To_Text (B2)
                 = "  Item 0" & LF & "  Item 1" & LF,
                 "Always reserves gutter without selection");

         Set_Selected (S_Sel, 1);
         B2 := Tui.Buffer.Create (Area2);
         Tui.Widgets.Draw (L_Never, Area2, B2, S_Sel);
         Assert (Tui.Testing.To_Text (B2)
                 = "Item 0" & LF & "Item 1" & LF,
                 "Never draws no gutter or symbol");
         Assert (Sym (Tui.Buffer.Get (B2, 0, 1)) = "I"
                 and then Tui.Style.Has
                   (Tui.Buffer.Get (B2, 0, 1).Style.Modifiers,
                    Tui.Style.Reversed),
                 "Never still highlights selected item");
      end;

      declare
         Area_Clip : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 6, Height => 1);
         Area_Narrow : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 1);
         L_Sym : List := Make;
         S_C : List_State;
         B3 : Tui.Buffer.Buffer;
      begin
         L_Sym := Add_Item (L_Sym, "Item");
         L_Sym := Set_Highlight_Symbol (L_Sym, ">>>>>>");
         Set_Selected (S_C, 0);
         B3 := Tui.Buffer.Create (Area_Clip);
         Tui.Widgets.Draw (L_Sym, Area_Clip, B3, S_C);
         Assert (Tui.Testing.To_Text (B3) = ">>>>>>" & LF,
                 "symbol equal to width fills row, item hidden");
         B3 := Tui.Buffer.Create (Area_Narrow);
         Tui.Widgets.Draw (L_Sym, Area_Narrow, B3, S_C);
         Assert (Tui.Testing.To_Text (B3) = ">>>>" & LF,
                 "oversized symbol clipped safely");

         declare
            L_Exact : List := Make;
            B4 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_Clip);
            S_E : List_State;
         begin
            L_Exact := Add_Item (L_Exact, "ABC");
            L_Exact := Set_Highlight_Symbol (L_Exact, ">>>");
            Set_Selected (S_E, 0);
            Tui.Widgets.Draw (L_Exact, Area_Clip, B4, S_E);
            Assert (Tui.Testing.To_Text (B4) = ">>>ABC" & LF,
                    "exact symbol width leaves room for item");
         end;
      end;

      declare
         Area_W : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 1);
         Wide_Sym : constant String := Tui.Symbols.UTF8 (16#4E16#);
         L_W : List := Make;
         S_W : List_State;
         B5 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_W);
      begin
         L_W := Add_Item (L_W, "X");
         L_W := Set_Highlight_Symbol (L_W, Wide_Sym);
         Set_Selected (S_W, 0);
         Tui.Widgets.Draw (L_W, Area_W, B5, S_W);
         Assert (Sym (Tui.Buffer.Get (B5, 0, 0)) = Wide_Sym,
                 "wide symbol written at start");
         Assert (Tui.Buffer.Get (B5, 1, 0).Skip,
                 "wide symbol continuation is skip");
         Assert (Sym (Tui.Buffer.Get (B5, 2, 0)) = "X",
                 "item starts after wide symbol display width");
      end;
   end Test_Highlight_Symbol_Spacing;

   procedure Test_Multi_Line_And_Repeat
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 5);
      L : List := Make (Highlight_Symbol => "> ");
      Buf : Tui.Buffer.Buffer;
      S : List_State;
   begin
      L := Add_Item
        (L, New_Item (Tui.Text.To_Text ("One" & LF & "Two")));
      L := Add_Item (L, "Three");
      Set_Selected (S, 0);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "> One" & LF & "  Two" & LF & "  Three"
                & LF & LF & LF,
              "multi-line item occupies two rows");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 1, 1)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 2, 1)) = "T",
              "symbol not repeated on second line by default");
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 1).Style.Modifiers,
                 Tui.Style.Reversed),
              "second line of selected item is highlighted");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 2).Style.Modifiers,
                 Tui.Style.Reversed),
              "following item not highlighted");

      declare
         L_Rep : constant List :=
           Set_Repeat_Highlight_Symbol (L, True);
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Tui.Widgets.Draw (L_Rep, Area, B2, S);
         Assert (Tui.Testing.To_Text (B2)
                 = "> One" & LF & "> Two" & LF & "  Three"
                   & LF & LF & LF,
                 "repeat symbol draws on every selected line");
         Assert (Sym (Tui.Buffer.Get (B2, 0, 1)) = ">"
                 and then Sym (Tui.Buffer.Get (B2, 1, 1)) = " "
                 and then Sym (Tui.Buffer.Get (B2, 2, 1)) = "T",
                 "repeated symbol aligned in gutter");
      end;

      declare
         S2 : List_State;
         B3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Set_Selected (S2, 1);
         Tui.Widgets.Draw (L, Area, B3, S2);
         Assert (Tui.Testing.To_Text (B3)
                 = "  One" & LF & "  Two" & LF & "> Three"
                   & LF & LF & LF,
                 "selection index counts items not rows");
         Assert (Sym (Tui.Buffer.Get (B3, 0, 2)) = ">"
                 and then Sym (Tui.Buffer.Get (B3, 2, 2)) = "T",
                 "selected second item symbol on its row");
      end;

      declare
         Area_Big : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 6, Height => 2);
         L_Big : List := Make;
         S3 : List_State;
         B4 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_Big);
      begin
         L_Big := Add_Item
           (L_Big,
            New_Item (Tui.Text.To_Text
                        ("111" & LF & "222" & LF & "333")));
         Set_Selected (S3, 0);
         Tui.Widgets.Draw (L_Big, Area_Big, B4, S3);
         Assert (Tui.Testing.To_Text (B4)
                 = "111" & LF & "222" & LF,
                 "oversized selected item clipped to viewport");
         Assert (Tui.Style.Has
                   (Tui.Buffer.Get (B4, 0, 0).Style.Modifiers,
                    Tui.Style.Reversed)
                 and then Tui.Style.Has
                   (Tui.Buffer.Get (B4, 0, 1).Style.Modifiers,
                    Tui.Style.Reversed),
                 "visible clipped rows stay highlighted");
      end;
   end Test_Multi_Line_And_Repeat;

   procedure Test_Scroll_And_Offset
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 3);
      Buf : Tui.Buffer.Buffer;
      S : List_State;
   begin
      Set_Offset (S, 3);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Seven_Items, Area, Buf, S);
      Assert (Tui.Testing.To_Text (Buf)
              = "Item 3" & LF & "Item 4" & LF & "Item 5" & LF,
              "offset shifts visible items");
      Assert (Offset (S) = 3, "offset honored without selection");

      declare
         S2 : List_State;
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Set_Selected (S2, 1);
         Set_Offset (S2, 3);
         Tui.Widgets.Draw (Seven_Items, Area, B2, S2);
         Assert (Tui.Testing.To_Text (B2)
                 = "Item 1" & LF & "Item 2" & LF & "Item 3" & LF,
                 "selected item before offset scrolls up");
         Assert (Offset (S2) = 1 and then Selected (S2) = 1,
                 "offset updated to selected item");
         Assert (Tui.Style.Has
                   (Tui.Buffer.Get (B2, 0, 0).Style.Modifiers,
                    Tui.Style.Reversed),
                 "scrolled selection highlighted");
      end;

      declare
         S3 : List_State;
         B3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Set_Selected (S3, 6);
         Set_Offset (S3, 3);
         Tui.Widgets.Draw (Seven_Items, Area, B3, S3);
         Assert (Tui.Testing.To_Text (B3)
                 = "Item 4" & LF & "Item 5" & LF & "Item 6" & LF,
                 "selected item after viewport scrolls down");
         Assert (Offset (S3) = 4, "offset updated to show selection");
         Assert (Tui.Style.Has
                   (Tui.Buffer.Get (B3, 0, 2).Style.Modifiers,
                    Tui.Style.Reversed)
                 and then not Tui.Style.Has
                   (Tui.Buffer.Get (B3, 0, 0).Style.Modifiers,
                    Tui.Style.Reversed),
                 "only last row highlighted");
      end;

      declare
         S4 : List_State;
         B4 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      begin
         Set_Selected (S4, 4);
         Set_Offset (S4, 2);
         Tui.Widgets.Draw (Seven_Items, Area, B4, S4);
         Assert (Tui.Testing.To_Text (B4)
                 = "Item 2" & LF & "Item 3" & LF & "Item 4" & LF,
                 "visible selection keeps offset");
         Assert (Offset (S4) = 2, "offset unchanged when selection fits");
      end;

      declare
         L_Small : constant List :=
           Add_Item (Add_Item (Add_Item (Make, "A"), "B"), "C");
         Area_Small : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         S5 : List_State;
         B5 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_Small);
      begin
         Set_Offset (S5, 99);
         Tui.Widgets.Draw (L_Small, Area_Small, B5, S5);
         Assert (Offset (S5) = 2,
                 "offset above item count clamps to last");
         Assert (Tui.Testing.To_Text (B5) = "C" & LF & LF,
                 "clamped offset shows last item");
      end;

      declare
         L_Block : constant List :=
           Set_Block
             (Make,
              Tui.Widgets.Block.Make
                (Kind => Tui.Widgets.Block.Rounded));
         Area_Block : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 6, Height => 2);
         S6 : List_State;
         B6 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_Block);
      begin
         Set_Selected (S6, 3);
         Set_Offset (S6, 2);
         Tui.Widgets.Draw (L_Block, Area_Block, B6, S6);
         Assert (Selected (S6) = 3
                 and then Has_Selection (S6)
                 and then Offset (S6) = 2,
                 "empty inner area leaves state untouched");
         Assert (Sym (Tui.Buffer.Get (B6, 0, 0))
                 = Tui.Symbols.Img
                   (Tui.Symbols.Border_Rounded.Top_Left),
                 "block border still drawn for tiny area");
      end;
   end Test_Scroll_And_Offset;

   procedure Test_Direction_Bottom_Up
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 4);
      L : List := Make (Direction => Bottom_To_Top);
      Buf : Tui.Buffer.Buffer;
      S : List_State;
   begin
      L := Add_Item (L, "Item 0");
      L := Add_Item (L, "Item 1");
      L := Add_Item (L, "Item 2");
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf);
      Assert (Tui.Testing.To_Text (Buf)
              = LF & "Item 2" & LF & "Item 1" & LF & "Item 0" & LF,
              "bottom-to-top stacks items upward from bottom");

      Set_Selected (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 2).Style.Modifiers,
                 Tui.Style.Reversed),
              "selection index stays item index in reverse direction");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 3).Style.Modifiers,
                 Tui.Style.Reversed)
              and then not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 1).Style.Modifiers,
                 Tui.Style.Reversed),
              "neighboring reverse rows not highlighted");

      declare
         Area3 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 8, Height => 3);
         S2 : List_State;
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area3);
      begin
         Set_Offset (S2, 1);
         Tui.Widgets.Draw
           (Set_Direction (Seven_Items, Bottom_To_Top),
            Area3, B2, S2);
         Assert (Tui.Testing.To_Text (B2)
                 = "Item 3" & LF & "Item 2" & LF & "Item 1" & LF,
                 "offset still selects first visible item upward");
         Assert (Offset (S2) = 1, "bottom-to-top keeps offset");
      end;

      declare
         Area_Big : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         L_Big : List := Make (Direction => Bottom_To_Top);
         B3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_Big);
      begin
         L_Big := Add_Item
           (L_Big,
            New_Item (Tui.Text.To_Text ("A" & LF & "B" & LF & "C")));
         Tui.Widgets.Draw (L_Big, Area_Big, B3);
         Assert (Tui.Testing.To_Text (B3) = "B" & LF & "C" & LF,
                 "oversized bottom-up item shows bottom lines");
      end;
   end Test_Direction_Bottom_Up;

   procedure Test_Block_Styles_And_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 14, Height => 8);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind => Tui.Widgets.Block.Rounded,
           Padding => (Horizontal => 1, Vertical => 1),
           Style => Make_Style (Bg => Named (Tui.Style.Blue)),
           Border_Style =>
             Make_Style (Fg => Named (Tui.Style.Light_Cyan)),
           Title_Style =>
             Make_Style
               (Fg => Named (Tui.Style.Light_Yellow),
                Bold => True),
           Top_Title => "List",
           Title_Align => Tui.Text.Center);
      L : List :=
        Make
          (Style => Make_Style (Fg => Named (Tui.Style.White)),
           Block => Blk,
           Highlight_Style => Make_Style
             (Fg => Named (Tui.Style.Black),
              Bg => Named (Tui.Style.Light_Yellow),
              Bold => True),
           Highlight_Symbol => "> ");
      S : List_State;
      Buf : Tui.Buffer.Buffer;
   begin
      L := Add_Item (L, "One");
      L := Add_Item (L, "Two");
      L := Add_Item
        (L, "Three",
         Style => Make_Style (Fg => Named (Tui.Style.Light_Green)));
      Set_Selected (S, 1);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf, S);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Top_Left),
              "block top-left border drawn");
      Assert (Sym (Tui.Buffer.Get (Buf, 13, 7))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Bottom_Right),
              "block bottom-right border preserved");
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 0)) = "L"
              and then Sym (Tui.Buffer.Get (Buf, 8, 0)) = "t",
              "title centered in top border");
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 1))
              = Tui.Symbols.Img
                (Tui.Symbols.Border_Rounded.Vertical_Left)
              and then Sym (Tui.Buffer.Get (Buf, 13, 1))
                = Tui.Symbols.Img
                  (Tui.Symbols.Border_Rounded.Vertical_Left),
              "top padding row has side borders");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 2)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 3, 2)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 4, 2)) = "O"
              and then Sym (Tui.Buffer.Get (Buf, 6, 2)) = "e"
              and then Sym (Tui.Buffer.Get (Buf, 11, 2)) = " "
              and then Sym (Tui.Buffer.Get (Buf, 13, 2))
                = Tui.Symbols.Img
                  (Tui.Symbols.Border_Rounded.Vertical_Left),
              "first item drawn inside padded inner area");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 3)) = ">"
              and then Sym (Tui.Buffer.Get (Buf, 4, 3)) = "T"
              and then Sym (Tui.Buffer.Get (Buf, 6, 3)) = "o",
              "selected item row has symbol and text");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 4)) = "T"
              and then Sym (Tui.Buffer.Get (Buf, 8, 4)) = "e",
              "third item text placed on next row");
      Assert (Tui.Buffer.Get (Buf, 2, 3).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 2, 3).Style.Bg.Value.Name
                = Tui.Style.Light_Yellow
              and then Tui.Style.Has
                (Tui.Buffer.Get (Buf, 2, 3).Style.Modifiers,
                 Tui.Style.Bold),
              "selected symbol gets highlight style");
      Assert (Tui.Buffer.Get (Buf, 11, 3).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 11, 3).Style.Bg.Value.Name
                = Tui.Style.Light_Yellow,
              "highlight fills trailing inner row cells");
      Assert (Tui.Buffer.Get (Buf, 4, 4).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 4, 4).Style.Fg.Value.Name
                = Tui.Style.Light_Green
              and then Tui.Buffer.Get (Buf, 4, 4).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "item style patches base and keeps block background");
      Assert (Tui.Buffer.Get (Buf, 2, 5).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 2, 5).Style.Bg.Value.Name
                = Tui.Style.Blue
              and then Tui.Buffer.Get (Buf, 2, 5).Style.Fg.Value.Name
                = Tui.Style.White,
              "blank inner row keeps base style");

      --  Style layering: base, item, text, line, span, highlight.
      declare
         Lay_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 8, Height => 1);
         Txt : Tui.Text.Text := Tui.Text.To_Text ("Hi");
         It : ListItem;
         L_Lay : List;
         S_Lay : List_State;
         B_Lay : Tui.Buffer.Buffer;
      begin
         Txt.Style := Make_Style (Fg => Named (Tui.Style.Light_Green));
         Txt.Lines (1).Style := Make_Style (Bold => True);
         Txt.Lines (1).Spans (1).Style :=
           Make_Style (Fg => Named (Tui.Style.Yellow));
         It := Make (Txt, Style => Make_Style (Bg => Named (Tui.Style.Black)));
         L_Lay := Make
           (Style => Make_Style
              (Fg => Named (Tui.Style.White),
               Bg => Named (Tui.Style.Blue)),
            Highlight_Style => Make_Style (Underlined => True));
         L_Lay := Add_Item (L_Lay, It);
         Set_Selected (S_Lay, 0);
         B_Lay := Tui.Buffer.Create (Lay_Area);
         Tui.Widgets.Draw (L_Lay, Lay_Area, B_Lay, S_Lay);
         declare
            C0 : constant Tui.Buffer.Cell :=
              Tui.Buffer.Get (B_Lay, 0, 0);
            C5 : constant Tui.Buffer.Cell :=
              Tui.Buffer.Get (B_Lay, 5, 0);
         begin
            Assert (C0.Style.Fg.Set
                    and then C0.Style.Fg.Value.Name = Tui.Style.Yellow
                    and then C0.Style.Bg.Set
                    and then C0.Style.Bg.Value.Name = Tui.Style.Black
                    and then Tui.Style.Has
                      (C0.Style.Modifiers, Tui.Style.Bold)
                    and then Tui.Style.Has
                      (C0.Style.Modifiers, Tui.Style.Underlined),
                    "span over text over item over base plus highlight");
            Assert (C5.Style.Fg.Set
                    and then C5.Style.Fg.Value.Name
                      = Tui.Style.Light_Green
                    and then C5.Style.Bg.Value.Name = Tui.Style.Black
                    and then Tui.Style.Has
                      (C5.Style.Modifiers, Tui.Style.Bold)
                    and then Tui.Style.Has
                      (C5.Style.Modifiers, Tui.Style.Underlined),
                    "trailing cells keep text, line and highlight styles");
         end;
      end;

      --  Alignment and left truncation of aligned long lines.
      declare
         V : Item_Vectors.Vector;
         Txt : Tui.Text.Text :=
           Tui.Text.To_Text ("Left" & LF & "Center" & LF & "Right");
         Area_Al : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 3);
         B_Al : Tui.Buffer.Buffer;
      begin
         Txt.Lines (2).Align := Tui.Text.Center;
         Txt.Lines (3).Align := Tui.Text.Right;
         V.Append (Make (Txt));
         B_Al := Tui.Buffer.Create (Area_Al);
         Tui.Widgets.Draw
           (Make (Items => V), Area_Al, B_Al);
         Assert (Tui.Testing.To_Text (B_Al)
                 = "Left" & LF & "  Center" & LF & "     Right" & LF,
                 "line alignment applies within item width");

         declare
            Line_R : Tui.Text.Text := Tui.Text.To_Text ("ABCDEFGH");
            Line_C : Tui.Text.Text := Tui.Text.To_Text ("ABCDEFGH");
            A_R : constant Tui.Geometry.Rect :=
              (X => 0, Y => 0, Width => 5, Height => 1);
            A_C : constant Tui.Geometry.Rect :=
              (X => 0, Y => 0, Width => 4, Height => 1);
            V_R : Item_Vectors.Vector;
            V_C : Item_Vectors.Vector;
            B_R : Tui.Buffer.Buffer := Tui.Buffer.Create (A_R);
            B_C : Tui.Buffer.Buffer := Tui.Buffer.Create (A_C);
         begin
            Line_R.Lines (1).Align := Tui.Text.Right;
            Line_C.Lines (1).Align := Tui.Text.Center;
            V_R.Append (Make (Line_R));
            V_C.Append (Make (Line_C));
            Tui.Widgets.Draw (Make (Items => V_R), A_R, B_R);
            Tui.Widgets.Draw (Make (Items => V_C), A_C, B_C);
            Assert (Tui.Testing.To_Text (B_R) = "DEFGH" & LF,
                    "right aligned long line truncates on the left");
            Assert (Tui.Testing.To_Text (B_C) = "CDEF" & LF,
                    "center aligned long line truncates on the left");
         end;
      end;

      declare
         Zero_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 0, Height => 1);
         B_Zero : Tui.Buffer.Buffer :=
           Tui.Buffer.Create ((X => 0, Y => 0, Width => 4, Height => 1));
      begin
         Tui.Buffer.Set_String (B_Zero, 0, 0, "ZZZZ");
         Tui.Widgets.Draw (L, Zero_Area, B_Zero);
         Assert (Sym (Tui.Buffer.Get (B_Zero, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (B_Zero, 3, 0)) = "Z",
                 "zero width area leaves buffer untouched");
      end;
   end Test_Block_Styles_And_Align;

   procedure Test_Wide_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Wide_Item : constant String :=
        Tui.Symbols.UTF8 (16#4E16#)
        & Tui.Symbols.UTF8 (16#754C#)
        & "e" & Tui.Symbols.UTF8 (16#0301#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 2);
      L : List := Make;
      Buf : Tui.Buffer.Buffer;
   begin
      L := Add_Item (L, Wide_Item);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (L, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0))
              = Tui.Symbols.UTF8 (16#4E16#),
              "wide glyph base written");
      Assert (Tui.Buffer.Get (Buf, 1, 0).Skip,
              "wide glyph occupies skip continuation");
      Assert (Sym (Tui.Buffer.Get (Buf, 2, 0))
              = Tui.Symbols.UTF8 (16#754C#),
              "second wide glyph written");
      Assert (Sym (Tui.Buffer.Get (Buf, 4, 0))
              = "e" & Tui.Symbols.UTF8 (16#0301#),
              "combining mark attaches to base cell");
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 0)) = " ",
              "cell after combining glyph is blank");

      declare
         Edge : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 2, Height => 1);
         L_Edge : List := Make;
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Edge);
      begin
         L_Edge := Add_Item
           (L_Edge, "A" & Tui.Symbols.UTF8 (16#4E16#));
         Tui.Widgets.Draw (L_Edge, Edge, B2);
         Assert (Sym (Tui.Buffer.Get (B2, 0, 0)) = "A",
                 "narrow row keeps leading ASCII");
         Assert (Sym (Tui.Buffer.Get (B2, 1, 0)) = " "
                 and then not Tui.Buffer.Get (B2, 1, 0).Skip,
                 "wide glyph not fitting at edge is skipped");
      end;

      declare
         Narrow : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 1);
         L_N : List := Make;
         B3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Narrow);
      begin
         L_N := Add_Item (L_N, "abcdef");
         Tui.Widgets.Draw (L_N, Narrow, B3);
         Assert (Tui.Testing.To_Text (B3) = "abcd" & LF,
                 "long ASCII line clipped to width");
      end;
   end Test_Wide_And_Clip;

   procedure Test_Wrong_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 2);
      W : constant List := Add_Item (Make, "A");
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Grown : Boolean := False;
      Wrong : Table_State;
      Good : List_State;
   begin
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZ");
      begin
         Tui.Widgets.Draw (W, Area, Buf, Wrong);
      exception
         when Constraint_Error =>
            Grown := True;
      end;
      Assert (Grown, "wrong state type raises Constraint_Error");
      Assert (Tui.Testing.To_Text (Buf)
              = "ZZZZ" & LF & "ZZZZ" & LF,
              "wrong state checked before any drawing");
      Assert (not Has_Row_Selection (Wrong),
              "wrong state object untouched");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (W, Area, Buf, Good);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = "A",
              "correct List_State renders list");
   end Test_Wrong_State;

   --  Snapshots

   Basic_List : constant List :=
     Set_Style
       (Add_Item
          (Add_Item
             (Add_Item
                (Make
                   (Style => Make_Style
                      (Fg => Named (Tui.Style.White))),
                "First item"),
             "Second item"),
          "Third item"),
       Make_Style (Fg => Named (Tui.Style.White)));

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_List, R, B);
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
        ("snapshots/tui/list_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   Selected_List : constant List :=
     Make
       (Style => Make_Style (Fg => Named (Tui.Style.White)),
        Highlight_Style => Make_Style
          (Fg => Named (Tui.Style.Black),
           Bg => Named (Tui.Style.Light_Cyan),
           Bold => True),
        Items => Item_Vectors.Empty_Vector);

   Selected_Items : constant List :=
     Add_Item
       (Add_Item
          (Add_Item
             (Add_Item (Selected_List, "Overview"), "Metrics"),
           "Logs"),
        "Settings");

   procedure Draw_Selected (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Selected (S, 2);
      Tui.Widgets.Draw (Selected_Items, R, B, S);
   end Draw_Selected;

   procedure Test_Snapshot_Selected
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Selected'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_selected.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_selected.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Selected;

   Symbol_List : constant List :=
     Add_Item
       (Add_Item
          (Add_Item
             (Make
                (Style => Make_Style
                   (Fg => Named (Tui.Style.White)),
                 Highlight_Style => Make_Style
                   (Fg => Named (Tui.Style.Black),
                    Bg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Highlight_Symbol => "> "),
              "Build"),
           "Test"),
        "Deploy");

   procedure Draw_Highlight_Symbol (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Selected (S, 1);
      Tui.Widgets.Draw (Symbol_List, R, B, S);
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
        ("snapshots/tui/list_highlight_symbol.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_highlight_symbol.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Highlight_Symbol;

   Repeat_List : constant List :=
     Add_Item
       (Add_Item
          (Add_Item
             (Make
                (Style => Make_Style
                   (Fg => Named (Tui.Style.White)),
                 Highlight_Style => Make_Style
                   (Fg => Named (Tui.Style.Black),
                    Bg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Highlight_Symbol => ">> ",
                 Repeat_Highlight_Symbol => True),
              New_Item (Tui.Text.To_Text ("Service A" & LF & "ready"))),
           New_Item (Tui.Text.To_Text ("Service B" & LF & "starting"))),
        New_Item (Tui.Text.To_Text ("Service C" & LF & "stopped")));

   procedure Draw_Repeat_Highlight (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Selected (S, 0);
      Tui.Widgets.Draw (Repeat_List, R, B, S);
   end Draw_Repeat_Highlight;

   procedure Test_Snapshot_Repeat_Highlight
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Repeat_Highlight'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_repeat_highlight.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_repeat_highlight.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Repeat_Highlight;

   Scrolled_List : constant List :=
     Set_Highlight_Symbol
       (Make
          (Style => Make_Style (Fg => Named (Tui.Style.White)),
           Highlight_Style => Make_Style
             (Fg => Named (Tui.Style.Black),
              Bg => Named (Tui.Style.Light_Cyan),
              Bold => True)),
        "> ");

   function Build_Scrolled return List is
      L : List := Set_Highlight_Symbol (Scrolled_List, "> ");
   begin
      for I in 0 .. 6 loop
         L := Add_Item (L, "Item " & Img (I));
      end loop;
      return L;
   end Build_Scrolled;

   procedure Draw_Scrolled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Offset (S, 1);
      Set_Selected (S, 5);
      Tui.Widgets.Draw (Build_Scrolled, R, B, S);
   end Draw_Scrolled;

   procedure Test_Snapshot_Scrolled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 4);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Scrolled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_scrolled.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_scrolled.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Scrolled;

   Bottom_List : constant List :=
     Add_Item
       (Add_Item
          (Add_Item
             (Make
                (Style => Make_Style
                   (Fg => Named (Tui.Style.White)),
                 Highlight_Style => Make_Style
                   (Fg => Named (Tui.Style.Black),
                    Bg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Highlight_Symbol => "> ",
                 Direction => Bottom_To_Top),
              "First"),
           "Second"),
        "Third");

   procedure Draw_Bottom_Up (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Selected (S, 0);
      Tui.Widgets.Draw (Bottom_List, R, B, S);
   end Draw_Bottom_Up;

   procedure Test_Snapshot_Bottom_Up
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Bottom_Up'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_bottom_up.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_bottom_up.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Bottom_Up;

   Block_List : constant List :=
     Add_Item
       (Add_Item
          (Add_Item
             (Make
                (Style => Make_Style
                   (Fg => Named (Tui.Style.White)),
                 Block => Tui.Widgets.Block.Make
                   (Kind => Tui.Widgets.Block.Rounded,
                    Padding => (Horizontal => 1, Vertical => 1),
                    Style => Make_Style
                      (Bg => Named (Tui.Style.Blue)),
                    Border_Style => Make_Style
                      (Fg => Named (Tui.Style.Light_Cyan)),
                    Title_Style => Make_Style
                      (Fg => Named (Tui.Style.Light_Yellow),
                       Bold => True),
                    Top_Title => "Services",
                    Title_Align => Tui.Text.Center),
                 Highlight_Style => Make_Style
                   (Fg => Named (Tui.Style.Black),
                    Bg => Named (Tui.Style.Light_Yellow),
                    Bold => True),
                 Highlight_Symbol => "> "),
              "Alpha"),
           "Beta",
           Style => Make_Style
             (Fg => Named (Tui.Style.Light_Green))),
        "Gamma");

   procedure Draw_Block (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      S : List_State;
   begin
      Set_Selected (S, 1);
      Tui.Widgets.Draw (Block_List, R, B, S);
   end Draw_Block;

   procedure Test_Snapshot_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 26, Height => 8);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Block'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_block.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/list_block.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Block;

end Test_List;
