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
with Tui.Widgets.Tabs;

package body Test_Tabs is
   use AUnit.Assertions;
   use Tui.Widgets.Tabs;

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

   function Base_Style return Tui.Style.Style is
     (Make_Style (Fg => Named (Tui.Style.White),
                  Bg => Named (Tui.Style.Blue)));

   function Highlight return Tui.Style.Style is
     (Make_Style (Fg => Named (Tui.Style.Black),
                  Bg => Named (Tui.Style.Light_Yellow), Bold => True));

   function Three_Tabs return Tabs is
      T : Tabs := Make;
   begin
      T := Add_Title (T, "Tab1");
      T := Add_Title (T, "Tab2");
      T := Add_Title (T, "Tab3");
      return T;
   end Three_Tabs;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Basic_Selection'Access,
         "Tabs renders padding, titles, divider and selection");
      Register_Routine
        (T, Test_Empty_And_Clip'Access,
         "Tabs handles empty titles, zero size and clipping");
      Register_Routine
        (T, Test_Styles_Block_Custom'Access,
         "Tabs styles, block and custom divider and padding");
      Register_Routine
        (T, Test_Highlight_Patch_Layering'Access,
         "Tabs highlight patches over base and title styles");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Tabs basic snapshot");
      Register_Routine
        (T, Test_Snapshot_Styled'Access,
         "Tabs block and style snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Tabs");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Basic_Selection
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 1);
      Buf : Tui.Buffer.Buffer;
      Tabs_W : constant Tabs := Three_Tabs;
   begin
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Tabs_W, Area, Buf);

      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " ",
              "left padding before first title");
      Assert (Sym (Tui.Buffer.Get (Buf, 1, 0)) = "T"
              and then Sym (Tui.Buffer.Get (Buf, 2, 0)) = "a"
              and then Sym (Tui.Buffer.Get (Buf, 3, 0)) = "b"
              and then Sym (Tui.Buffer.Get (Buf, 4, 0)) = "1",
              "first title written");
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 0)) = " ",
              "right padding after first title");
      Assert (Sym (Tui.Buffer.Get (Buf, 6, 0))
              = Tui.Symbols.UTF8 (16#2502#),
              "default divider is vertical line");
      Assert (Sym (Tui.Buffer.Get (Buf, 8, 0)) = "T"
              and then Sym (Tui.Buffer.Get (Buf, 15, 0)) = "T",
              "second and third titles placed");
      Assert (Sym (Tui.Buffer.Get (Buf, 19, 0)) = " ",
              "right padding after last title");
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 1, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "selected title highlighted with reversed default");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 0, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "padding not highlighted");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 8, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "unselected title not highlighted");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Set_Selected (Tabs_W, 1), Area, Buf);
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 1, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "first title loses highlight");
      Assert (Tui.Style.Has
                (Tui.Buffer.Get (Buf, 8, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "second title gains highlight");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Clear_Selection (Tabs_W), Area, Buf);
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 1, 0).Style.Modifiers,
                 Tui.Style.Reversed)
              and then not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 8, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "cleared selection highlights no tab");

      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Set_Selected (Tabs_W, 9), Area, Buf);
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 1, 0).Style.Modifiers,
                 Tui.Style.Reversed),
              "out of range selection highlights no tab");
   end Test_Basic_Selection;

   procedure Test_Empty_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 6, Height => 2);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Empty : constant Tabs := Make (Style => Base_Style);
      Zero_A : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      Zero_Draw : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 0, Height => 1);
      Narrow : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 1);
      Wide : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      Wide_Title : constant String :=
        Tui.Symbols.UTF8 (16#4E16#) & Tui.Symbols.UTF8 (16#754C#);
      Wide_Tabs : constant Tabs :=
        Set_Selected (Add_Title (Make, Wide_Title), 0);
   begin
      Tui.Buffer.Set_String (Buf, 0, 0, "ZZZZZZ");
      Tui.Buffer.Set_String (Buf, 0, 1, "ZZZZZZ");
      Tui.Widgets.Draw (Empty, Area, Buf);
      Assert (Sym (Tui.Buffer.Get (Buf, 0, 0)) = " "
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "empty titles clear content area with base style");
      Assert (Sym (Tui.Buffer.Get (Buf, 5, 1)) = " ",
              "second row cleared when no titles");

      declare
         Buf2 : Tui.Buffer.Buffer := Tui.Buffer.Create (Zero_A);
      begin
         Tui.Buffer.Set_String (Buf2, 0, 0, "ZZZZ");
         Tui.Widgets.Draw (Three_Tabs, Zero_Draw, Buf2);
         Assert (Sym (Tui.Buffer.Get (Buf2, 0, 0)) = "Z"
                 and then Sym (Tui.Buffer.Get (Buf2, 3, 0)) = "Z",
                 "zero width area leaves buffer untouched");
      end;

      declare
         Buf3 : Tui.Buffer.Buffer := Tui.Buffer.Create (Narrow);
      begin
         Tui.Widgets.Draw (Three_Tabs, Narrow, Buf3);
         Assert (Sym (Tui.Buffer.Get (Buf3, 0, 0)) = " "
                 and then Sym (Tui.Buffer.Get (Buf3, 4, 0)) = "1",
                 "narrow area clips after first title");
      end;

      declare
         Buf4 : Tui.Buffer.Buffer := Tui.Buffer.Create (Wide);
      begin
         Tui.Widgets.Draw (Wide_Tabs, Wide, Buf4);
         Assert (Sym (Tui.Buffer.Get (Buf4, 1, 0))
                 = Tui.Symbols.UTF8 (16#4E16#),
                 "wide title base glyph written");
         Assert (Tui.Buffer.Get (Buf4, 2, 0).Skip,
                 "wide glyph continuation cell marked skip");
         Assert (Sym (Tui.Buffer.Get (Buf4, 3, 0)) = " ",
                 "wide glyph not fitting at edge is skipped");
      end;
   end Test_Empty_And_Clip;

   procedure Test_Styles_Block_Custom
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 30, Height => 1);
      Buf : Tui.Buffer.Buffer;
      Green_Title : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Green), Bold => True);
      Styled : Tabs :=
        Make (Style => Base_Style, Highlight_Style => Highlight);
   begin
      Styled := Add_Title (Styled, "One");
      Styled := Add_Title (Styled, "Two", Style => Green_Title);
      Buf := Tui.Buffer.Create (Area);
      Tui.Widgets.Draw (Styled, Area, Buf);
      Assert (Tui.Buffer.Get (Buf, 1, 0).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 1, 0).Style.Fg.Value.Name
                = Tui.Style.Black
              and then Tui.Buffer.Get (Buf, 1, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 1, 0).Style.Bg.Value.Name
                = Tui.Style.Light_Yellow
              and then Tui.Style.Has
                (Tui.Buffer.Get (Buf, 1, 0).Style.Modifiers,
                 Tui.Style.Bold),
              "highlight style patches over base on selected title");
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Value.Name
                = Tui.Style.White
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "padding keeps base style");
      Assert (Tui.Buffer.Get (Buf, 7, 0).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 7, 0).Style.Fg.Value.Name
                = Tui.Style.Light_Green
              and then Tui.Buffer.Get (Buf, 7, 0).Style.Bg.Value.Name
                = Tui.Style.Blue,
              "per-title style patches over base style");

      declare
         Custom_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 1);
         Custom : Tabs := Make;
         CBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Custom_Area);
      begin
         Custom := Add_Title (Custom, "A");
         Custom := Add_Title (Custom, "B");
         Custom := Set_Padding (Custom, "", "");
         Custom := Set_Divider (Custom, "--");
         Tui.Widgets.Draw (Custom, Custom_Area, CBuf);
         Assert (Sym (Tui.Buffer.Get (CBuf, 0, 0)) = "A"
                 and then Sym (Tui.Buffer.Get (CBuf, 1, 0)) = "-"
                 and then Sym (Tui.Buffer.Get (CBuf, 2, 0)) = "-"
                 and then Sym (Tui.Buffer.Get (CBuf, 3, 0)) = "B",
                 "custom divider and empty padding");
      end;

      declare
         Blk_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 12, Height => 3);
         Blk : constant Tui.Widgets.Block.Block :=
           Tui.Widgets.Block.Make
             (Kind => Tui.Widgets.Block.Rounded,
              Padding => (Horizontal => 1, Vertical => 0));
         T2 : Tabs := Make;
         BBuf : Tui.Buffer.Buffer := Tui.Buffer.Create (Blk_Area);
      begin
         T2 := Add_Title (T2, "A");
         T2 := Add_Title (T2, "B");
         T2 := Set_Block (T2, Blk);
         Tui.Widgets.Draw (T2, Blk_Area, BBuf);
         Assert (Sym (Tui.Buffer.Get (BBuf, 0, 0))
                 = Tui.Symbols.Img
                   (Tui.Symbols.Border_Rounded.Top_Left),
                 "block border drawn around tabs");
         Assert (Sym (Tui.Buffer.Get (BBuf, 3, 1)) = "A"
                 and then Sym (Tui.Buffer.Get (BBuf, 5, 1))
                   = Tui.Symbols.UTF8 (16#2502#)
                 and then Sym (Tui.Buffer.Get (BBuf, 7, 1)) = "B",
                 "tabs drawn inside block padding and borders");
         Assert (Sym (Tui.Buffer.Get (BBuf, 11, 2))
                 = Tui.Symbols.Img
                   (Tui.Symbols.Border_Rounded.Bottom_Right),
                 "bottom-right border preserved");
      end;
   end Test_Styles_Block_Custom;

   procedure Test_Highlight_Patch_Layering
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 20, Height => 1);
      Base : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.White),
                    Bg => Named (Tui.Style.Blue));
      Title_St : constant Tui.Style.Style :=
        Make_Style (Fg => Named (Tui.Style.Light_Green), Bold => True);
      Highlight : constant Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Underlined);
      Tabs_W : Tabs := Make (Style => Base, Highlight_Style => Highlight);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Cell : Tui.Buffer.Cell;
   begin
      Tabs_W := Add_Title (Tabs_W, "One", Style => Title_St);
      Tabs_W := Add_Title (Tabs_W, "Two");
      Tui.Widgets.Draw (Tabs_W, Area, Buf);
      Cell := Tui.Buffer.Get (Buf, 1, 0);
      Assert (Cell.Style.Fg.Set
              and then Cell.Style.Fg.Value.Name = Tui.Style.Light_Green,
              "highlight patch preserves title foreground");
      Assert (Cell.Style.Bg.Set
              and then Cell.Style.Bg.Value.Name = Tui.Style.Blue,
              "highlight patch preserves base background");
      Assert (Tui.Style.Has (Cell.Style.Modifiers, Tui.Style.Bold)
              and then Tui.Style.Has
                (Cell.Style.Modifiers, Tui.Style.Underlined),
              "highlight patch adds modifier without clearing title bold");
      Assert (not Tui.Style.Has
                (Tui.Buffer.Get (Buf, 8, 0).Style.Modifiers,
                 Tui.Style.Underlined),
              "unselected title does not gain highlight modifier");
   end Test_Highlight_Patch_Layering;

   --  Snapshots

   Basic_Tabs : constant Tabs :=
     Set_Selected
       (Add_Title
          (Add_Title
             (Add_Title
                (Make
                   (Style => Make_Style
                      (Fg => Named (Tui.Style.White)),
                    Highlight_Style =>
                      Make_Style
                        (Fg => Named (Tui.Style.Black),
                         Bg => Named (Tui.Style.Light_Cyan),
                         Bold => True)),
                "Overview"),
             "Metrics"),
          "Logs"),
       1);

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Basic_Tabs, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 34, Height => 1);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/tabs_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/tabs_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   Styled_Tabs : constant Tabs :=
     Set_Selected
       (Set_Block
          (Add_Title
             (Add_Title
                (Add_Title
                   (Make
                      (Style => Make_Style
                         (Fg => Named (Tui.Style.White),
                          Bg => Named (Tui.Style.Black)),
                       Highlight_Style =>
                         Make_Style
                           (Fg => Named (Tui.Style.Black),
                            Bg => Named (Tui.Style.Light_Yellow),
                            Bold => True)),
                   "Home"),
                "Profile",
                Style => Make_Style
                  (Fg => Named (Tui.Style.Light_Cyan),
                   Bold => True)),
             "Settings"),
          Tui.Widgets.Block.Make
            (Kind => Tui.Widgets.Block.Rounded,
             Padding => (Horizontal => 1, Vertical => 1),
             Style => Make_Style
               (Bg => Named (Tui.Style.Blue)),
             Border_Style => Make_Style
               (Fg => Named (Tui.Style.Light_Cyan)),
             Title_Style =>
               Make_Style
                 (Fg => Named (Tui.Style.Light_Yellow),
                  Bold => True),
             Top_Title => "Tabs",
             Title_Align => Tui.Text.Center)),
       2);

   procedure Draw_Styled (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Styled_Tabs, R, B);
   end Draw_Styled;

   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 34, Height => 5);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Styled'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/tabs_styled.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/tabs_styled.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Styled;

end Test_Tabs;
