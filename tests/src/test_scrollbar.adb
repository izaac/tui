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
with Tui.Widgets.Scrollbar;
with Tui.Widgets.State;

package body Test_Scrollbar is

   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Tui.Widgets.Scrollbar;
   use Tui.Widgets.State;

   use type Tui.Geometry.Coordinate;
   use type Tui.Style.Named_Color;

   function Make_Style
     (Fg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Fg;
      Bg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Bg)
      return Tui.Style.Style
   is
     ((Fg        => Fg,
       Bg        => Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   function Named
     (C : Tui.Style.Named_Color) return Tui.Style.Optional_Color
   is
     (Tui.Style.To_Optional (Tui.Style.Named (C)));

   function Blank_Buffer
     (Area : Tui.Geometry.Rect) return Tui.Buffer.Buffer
   is
      B : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Buffer.Fill
        (B,
         (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (" "),
          Style  => Tui.Style.Default_Style,
          Skip   => False));
      return B;
   end Blank_Buffer;

   function Sym
     (B : Tui.Buffer.Buffer;
      X : Natural;
      Y : Natural) return String
   is
     (Tui.Buffer.Symbol_Strings.To_String
        (Tui.Buffer.Get
           (B, Tui.Geometry.Coordinate (X),
            Tui.Geometry.Coordinate (Y)).Symbol));

   function Row_Text
     (B  : Tui.Buffer.Buffer;
      X0 : Natural;
      Y  : Natural;
      W  : Natural) return String
   is
      S : Unbounded_String;
   begin
      for I in 0 .. W - 1 loop
         Append (S, Sym (B, X0 + I, Y));
      end loop;
      return To_String (S);
   end Row_Text;

   function Col_Text
     (B  : Tui.Buffer.Buffer;
      X  : Natural;
      Y0 : Natural;
      H  : Natural) return String
   is
      S : Unbounded_String;
   begin
      for I in 0 .. H - 1 loop
         Append (S, Sym (B, X, Y0 + I));
      end loop;
      return To_String (S);
   end Col_Text;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Builders_And_Symbols'Access,
         "Scrollbar builders, orientation and symbol sets");
      Register_Routine
        (T, Test_Vertical_And_Horizontal'Access,
         "Scrollbar vertical and horizontal layout and clamps");
      Register_Routine
        (T, Test_Styles_And_Disabled_Symbols'Access,
         "Scrollbar styles and disabled symbols");
      Register_Routine
        (T, Test_Edges_And_Wrong_State'Access,
         "Scrollbar tiny areas, oversized state and wrong state");
      Register_Routine
        (T, Test_Snapshot_Vertical'Access,
         "Scrollbar vertical snapshot");
      Register_Routine
        (T, Test_Snapshot_Horizontal'Access,
         "Scrollbar horizontal snapshot");
      Register_Routine
        (T, Test_Snapshot_Double'Access,
         "Scrollbar double block snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Scrollbar");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Builders_And_Symbols
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      W : Scrollbar := Make;
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Buf : Tui.Buffer.Buffer;
      S : Scrollbar_State;
   begin
      Assert (Orientation_Of (W) = Vertical_Right,
              "default orientation is Vertical_Right");
      Assert (Orientation_Of (Make (Vertical)) = Vertical_Right
              and then Orientation_Of (Make (Horizontal))
                = Horizontal_Bottom,
              "Vertical and Horizontal convenience constants");
      Assert (Orientation_Of (Set_Orientation (W, Vertical_Left))
              = Vertical_Left,
              "Set_Orientation updates orientation");

      --  Custom ASCII symbols reproduce ratatui scrollbar cases.
      W := Make (Horizontal_Top);
      W := Set_Begin_Symbol (W, "<");
      W := Set_End_Symbol (W, ">");
      W := Set_Track_Symbol (W, "-");
      W := Set_Thumb_Symbol (W, "#");
      Set_Content_Length (S, 10);
      Set_Viewport_Length (S, 4);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "<###----->",
              "custom symbols at position 0");
      Set_Position (S, 2);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "<-###---->",
              "custom symbols at position 2");
      Set_Position (S, 9);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "<-----###>",
              "custom symbols at last position");
      Set_Position (S, 500);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "<-----###>",
              "oversized position clamps to end");

      --  Viewport equal to content fills the whole track.
      Set_Viewport_Length (S, 0);
      Set_Position (S, 5);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "<########>",
              "all content visible fills track");

      --  Multi-cell symbols clip to one cell and still count as one.
      declare
         W_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 8, Height => 1);
         WBuf : Tui.Buffer.Buffer := Blank_Buffer (W_Area);
         WS : Scrollbar_State;
         Wide : Scrollbar := Make (Horizontal_Top);
      begin
         Wide := Set_Begin_Symbol (Wide, "<<");
         Wide := Set_End_Symbol (Wide, ">>");
         Wide := Set_Track_Symbol (Wide, "-");
         Wide := Set_Thumb_Symbol (Wide, "#");
         Set_Content_Length (WS, 16);
         Tui.Widgets.Draw (Wide, W_Area, WBuf, WS);
         Assert (Row_Text (WBuf, 0, 0, 8) =
                 "<" & "###" & "---" & ">",
                 "wide begin and end symbols clip to one cell");
         Set_Position (WS, 15);
         WBuf := Blank_Buffer (W_Area);
         Tui.Widgets.Draw (Wide, W_Area, WBuf, WS);
         Assert (Row_Text (WBuf, 0, 0, 8) =
                 "<" & "---" & "###" & ">",
                 "wide symbols keep thumb aligned at end");
         Wide := Set_Begin_Symbol
           (Make (Horizontal_Top), Tui.Symbols.UTF8 (16#754C#));
         Wide := Set_End_Symbol
           (Wide, Tui.Symbols.UTF8 (16#754C#));
         Wide := Set_Track_Symbol (Wide, "-");
         Wide := Set_Thumb_Symbol (Wide, "#");
         Set_Position (WS, 0);
         WBuf := Blank_Buffer (W_Area);
         Tui.Widgets.Draw (Wide, W_Area, WBuf, WS);
         Assert (Sym (WBuf, 0, 0) = " " and then Sym (WBuf, 7, 0) = " "
                 and then Sym (WBuf, 1, 0) = "#"
                 and then Sym (WBuf, 6, 0) = "-",
                 "single wide glyph does not fit one cell and stays blank");
      end;

      --  Optional symbol overloads and clear builders.
      W := Set_Track_Symbol
        (Make (Horizontal_Top), Symbol ("."));
      W := Clear_Begin_Symbol (W);
      W := Set_End_Symbol (W, No_Symbol);
      W := Set_Thumb_Symbol (W, "o");
      Set_Position (S, 0);
      Set_Viewport_Length (S, 4);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Row_Text (Buf, 0, 0, 10) = "oooo......",
              "optional symbols and disabled arrows");
      Assert (Orientation_Of (Set_Track_Symbol (W, No_Symbol))
              = Orientation_Of (W),
              "optional symbol builder updates copy");

      --  Set_Symbols updates only present parts.
      W := Make (Vertical_Right);
      W := Clear_Begin_Symbol (W);
      W := Set_Symbols (W, Tui.Symbols.Scrollbar_Horizontal);
      declare
         V_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 6);
         VBuf : Tui.Buffer.Buffer := Blank_Buffer (V_Area);
         VS : Scrollbar_State;
      begin
         Set_Content_Length (VS, 10);
         Tui.Widgets.Draw (W, V_Area, VBuf, VS);
         Assert (Sym (VBuf, 0, 0) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Horizontal.Thumb),
                 "cleared begin shifts symbols like ratatui");
         Assert (Sym (VBuf, 0, 5) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Horizontal.End_Symbol),
                 "Set_Symbols updates present end symbol");
      end;

      W := Set_Orientation_And_Symbols
        (Make, Horizontal_Bottom, Tui.Symbols.Scrollbar_Horizontal);
      Assert (Orientation_Of (W) = Horizontal_Bottom,
              "orientation and symbols builder");
   end Test_Builders_And_Symbols;

   procedure Test_Vertical_And_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      V_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 8);
      VBuf : Tui.Buffer.Buffer;
      W : constant Scrollbar := Make;
      S : Scrollbar_State;
   begin
      Set_Content_Length (S, 10);
      VBuf := Blank_Buffer (V_Area);
      Tui.Widgets.Draw (W, V_Area, VBuf, S);
      Assert (Col_Text (VBuf, 0, 0, 8) =
              Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Begin_Symbol)
              & "████"
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Track)
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Track)
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.End_Symbol),
              "vertical double default at position 0");

      Set_Position (S, 9);
      VBuf := Blank_Buffer (V_Area);
      Tui.Widgets.Draw (W, V_Area, VBuf, S);
      Assert (Col_Text (VBuf, 0, 0, 8) =
              Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Begin_Symbol)
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Track)
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.Track)
              & "████"
              & Tui.Symbols.Img
                (Tui.Symbols.Scrollbar_Double_Vertical.End_Symbol),
              "vertical double thumbnail at end");

      --  Vertical_Left draws on left column only.
      declare
         L_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 3, Height => 6);
         LBuf : Tui.Buffer.Buffer := Blank_Buffer (L_Area);
         LS : Scrollbar_State;
         Left : constant Scrollbar :=
           Set_Orientation (Make, Vertical_Left);
      begin
         Set_Content_Length (LS, 12);
         Tui.Widgets.Draw (Left, L_Area, LBuf, LS);
         Assert (Sym (LBuf, 0, 0) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Vertical.Begin_Symbol)
                 and then Sym (LBuf, 0, 5) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Vertical.End_Symbol),
                 "Vertical_Left draws on left edge");
         Assert (Sym (LBuf, 1, 0) = " " and then Sym (LBuf, 2, 5) = " ",
                 "Vertical_Left leaves other columns blank");
      end;

      --  Horizontal_Bottom and Horizontal_Top draw on edge rows.
      declare
         H_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 3);
         HBuf : Tui.Buffer.Buffer := Blank_Buffer (H_Area);
         HS : Scrollbar_State;
         Bottom : constant Scrollbar := Make (Horizontal_Bottom);
         Top : constant Scrollbar := Make (Horizontal_Top);
      begin
         Set_Content_Length (HS, 10);
         Tui.Widgets.Draw (Bottom, H_Area, HBuf, HS);
         Assert (Sym (HBuf, 0, 2) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Horizontal.Begin_Symbol)
                 and then Sym (HBuf, 9, 2) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Horizontal.End_Symbol),
                 "Horizontal_Bottom draws on bottom row");
         Assert (Sym (HBuf, 0, 0) = " " and then Sym (HBuf, 0, 1) = " ",
                 "Horizontal_Bottom leaves top rows blank");
         HBuf := Blank_Buffer (H_Area);
         Tui.Widgets.Draw (Top, H_Area, HBuf, HS);
         Assert (Sym (HBuf, 0, 0) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Horizontal.Begin_Symbol)
                 and then Sym (HBuf, 0, 1) = " "
                 and then Sym (HBuf, 0, 2) = " ",
                 "Horizontal_Top draws on top row");
      end;

      --  Explicit viewport length and no-arrow cases.
      declare
         Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 1);
         Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
         No_Arrows : Scrollbar := Make (Horizontal_Top);
         S2 : Scrollbar_State;
      begin
         No_Arrows := Clear_Begin_Symbol (No_Arrows);
         No_Arrows := Clear_End_Symbol (No_Arrows);
         No_Arrows := Set_Track_Symbol (No_Arrows, "-");
         No_Arrows := Set_Thumb_Symbol (No_Arrows, "#");
         Set_Content_Length (S2, 10);
         Set_Viewport_Length (S2, 5);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "#####-----",
                 "explicit viewport length narrows thumb");
         Set_Position (S2, 9);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "-----#####",
                 "explicit viewport thumb at end");

         Set_Viewport_Length (S2, 0);
         Set_Position (S2, 0);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "##########",
                 "default viewport equal to content fills track");
         Set_Position (S2, 100);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "##########",
                 "all content visible ignores clamped position");

         No_Arrows := Clear_Track_Symbol (No_Arrows);
         Set_Viewport_Length (S2, 5);
         Set_Position (S2, 0);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "#####     ",
                 "no track leaves rest untouched and thumb at start");
         Set_Position (S2, 9);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw (No_Arrows, Area, Buf, S2);
         Assert (Row_Text (Buf, 0, 0, 10) = "     #####",
                 "no track places thumb at end");
      end;
   end Test_Vertical_And_Horizontal;

   procedure Test_Styles_And_Disabled_Symbols
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 8);
      Buf : Tui.Buffer.Buffer;
      W : Scrollbar := Make (Vertical_Right);
      S : Scrollbar_State;
      C : Tui.Buffer.Cell;
   begin
      W := Set_Thumb_Style
        (W, Make_Style (Fg => Named (Tui.Style.Light_Green)));
      W := Set_Track_Style
        (W, Make_Style (Fg => Named (Tui.Style.Blue)));
      W := Set_Begin_Style
        (W, Make_Style (Fg => Named (Tui.Style.Light_Red)));
      W := Set_End_Style
        (W, Make_Style (Fg => Named (Tui.Style.Light_Magenta)));
      Set_Content_Length (S, 10);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      C := Tui.Buffer.Get (Buf, 0, 0);
      Assert (C.Style.Fg.Set
              and then C.Style.Fg.Value.Name = Tui.Style.Light_Red,
              "begin arrow style applied");
      C := Tui.Buffer.Get (Buf, 0, 1);
      Assert (C.Style.Fg.Set
              and then C.Style.Fg.Value.Name = Tui.Style.Light_Green,
              "thumb style applied");
      C := Tui.Buffer.Get (Buf, 0, 5);
      Assert (C.Style.Fg.Set
              and then C.Style.Fg.Value.Name = Tui.Style.Blue,
              "track style applied");
      C := Tui.Buffer.Get (Buf, 0, 7);
      Assert (C.Style.Fg.Set
              and then C.Style.Fg.Value.Name = Tui.Style.Light_Magenta,
              "end arrow style applied");

      W := Set_Style (Make, Make_Style
                      (Fg => Named (Tui.Style.Yellow)));
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (W, Area, Buf, S);
      for Y in 0 .. 7 loop
         C := Tui.Buffer.Get (Buf, 0, Tui.Geometry.Coordinate (Y));
         Assert (C.Style.Fg.Set
                 and then C.Style.Fg.Value.Name = Tui.Style.Yellow,
                 "Set_Style applies to all parts");
      end loop;
   end Test_Styles_And_Disabled_Symbols;

   procedure Test_Edges_And_Wrong_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      W : constant Scrollbar := Make (Vertical_Right);
      S : Scrollbar_State;
      Wrong : Table_State;
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 1);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      Raised : Boolean := False;
   begin
      Set_Content_Length (S, 0);
      Tui.Buffer.Set (Buf, 0, 0,
        (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String ("Z"),
         Style => Tui.Style.Default_Style, Skip => False));
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (Sym (Buf, 0, 0) = "Z",
              "zero content leaves buffer untouched");

      --  Zero content renders no track or arrows even on a full line,
      --  matching ratatui 0.30.2 Scrollbar render early return.
      declare
         A6 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 5);
         B6 : Tui.Buffer.Buffer := Blank_Buffer (A6);
         S6 : Scrollbar_State;
      begin
         for Y in 0 .. 4 loop
            Tui.Buffer.Set_String
              (B6, 0, Tui.Geometry.Coordinate (Y), "Z");
         end loop;
         Set_Content_Length (S6, 0);
         Tui.Widgets.Draw (W, A6, B6, S6);
         for Y in 0 .. 4 loop
            Assert (Sym (B6, 0, Y) = "Z",
                    "zero content leaves track and arrows untouched");
         end loop;
      end;

      Set_Content_Length (S, 10);
      Tui.Widgets.Draw (W, (X => 0, Y => 0, Width => 1, Height => 0),
                        Buf, S);
      Tui.Widgets.Draw (W, (X => 0, Y => 0, Width => 0, Height => 1),
                        Buf, S);
      Assert (Sym (Buf, 0, 0) = "Z",
              "empty area leaves buffer untouched");

      declare
         A1 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 1);
         B1 : Tui.Buffer.Buffer := Tui.Buffer.Create (A1);
         S1 : Scrollbar_State;
      begin
         Set_Content_Length (S1, 10);
         Tui.Buffer.Set (B1, 0, 0,
           (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String ("Z"),
            Style => Tui.Style.Default_Style, Skip => False));
         Tui.Widgets.Draw (W, A1, B1, S1);
         Assert (Sym (B1, 0, 0) = "Z",
                 "area shorter than arrows renders nothing");
      end;

      declare
         A3 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 3);
         B3 : Tui.Buffer.Buffer := Blank_Buffer (A3);
         S3 : Scrollbar_State;
      begin
         Set_Content_Length (S3, 10);
         Tui.Widgets.Draw (W, A3, B3, S3);
         Assert (Col_Text (B3, 0, 0, 3) =
                 Tui.Symbols.Img
                   (Tui.Symbols.Scrollbar_Double_Vertical.Begin_Symbol)
                 & "█"
                 & Tui.Symbols.Img
                   (Tui.Symbols.Scrollbar_Double_Vertical.End_Symbol),
                 "height 3 renders single clamped thumb");
      end;

      declare
         A5 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 5);
         B5 : Tui.Buffer.Buffer := Blank_Buffer (A5);
         S5 : Scrollbar_State;
      begin
         Set_Content_Length (S5, Natural'Last);
         Set_Position (S5, Natural'Last);
         Set_Viewport_Length (S5, Natural'Last);
         Tui.Widgets.Draw (W, A5, B5, S5);
         Assert (Sym (B5, 0, 0) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Vertical.Begin_Symbol)
                 and then Sym (B5, 0, 4) = Tui.Symbols.Img
                 (Tui.Symbols.Scrollbar_Double_Vertical.End_Symbol),
                 "oversized saturating state renders safely");
      end;

      declare
         A2 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         B2 : Tui.Buffer.Buffer := Tui.Buffer.Create (A2);
      begin
         Tui.Buffer.Set_String (B2, 0, 0, "ZZZZ");
         Tui.Buffer.Set_String (B2, 0, 1, "ZZZZ");
         begin
            Tui.Widgets.Draw (W, A2, B2, Wrong);
         exception
            when Constraint_Error =>
               Raised := True;
         end;
         Assert (Raised, "wrong state raises Constraint_Error");
         Assert (Sym (B2, 0, 0) = "Z" and then Sym (B2, 3, 1) = "Z",
                 "wrong state leaves buffer untouched");
      end;
   end Test_Edges_And_Wrong_State;

   --  Snapshots

   function Named_Style
     (Fg : Tui.Style.Named_Color) return Tui.Style.Style
   is
     (Make_Style (Fg => Named (Fg)));

   procedure Draw_Vertical (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      W : Scrollbar := Make (Vertical_Right);
      S : Scrollbar_State;
   begin
      W := Set_Orientation_And_Symbols
        (W, Vertical_Right, Tui.Symbols.Scrollbar_Vertical);
      W := Set_Thumb_Style (W, Named_Style (Tui.Style.Light_Green));
      W := Set_Track_Style (W, Named_Style (Tui.Style.Dark_Gray));
      W := Set_Begin_Style (W, Named_Style (Tui.Style.Cyan));
      W := Set_End_Style (W, Named_Style (Tui.Style.Cyan));
      Set_Content_Length (S, 30);
      Set_Position (S, 7);
      Tui.Widgets.Draw (W, R, B, S);
   end Draw_Vertical;

   procedure Test_Snapshot_Vertical
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 12);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Vertical'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_vertical.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_vertical.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Vertical;

   procedure Draw_Horizontal (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      W : Scrollbar := Make (Horizontal_Bottom);
      S : Scrollbar_State;
   begin
      W := Set_Orientation_And_Symbols
        (W, Horizontal_Bottom, Tui.Symbols.Scrollbar_Horizontal);
      W := Set_Thumb_Style (W, Named_Style (Tui.Style.Light_Yellow));
      W := Set_Track_Style (W, Named_Style (Tui.Style.Dark_Gray));
      W := Set_Begin_Style (W, Named_Style (Tui.Style.Light_Cyan));
      W := Set_End_Style (W, Named_Style (Tui.Style.Light_Cyan));
      Set_Content_Length (S, 50);
      Set_Position (S, 20);
      Set_Viewport_Length (S, 10);
      Tui.Widgets.Draw (W, R, B, S);
   end Draw_Horizontal;

   procedure Test_Snapshot_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 1);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Horizontal'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_horizontal.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_horizontal.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Horizontal;

   procedure Draw_Double (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind      => Tui.Widgets.Block.Rounded,
           Padding   => (Horizontal => 1, Vertical => 1),
           Top_Title => "Scroll",
           Title_Align => Tui.Text.Center);
      Inner : constant Tui.Geometry.Rect :=
        Tui.Widgets.Block.Inner (Blk, R);
      V : constant Scrollbar := Make (Vertical_Right);
      H : constant Scrollbar := Make (Horizontal_Bottom);
      SV : Scrollbar_State;
      SH : Scrollbar_State;
   begin
      Tui.Widgets.Draw (Blk, R, B);
      Set_Content_Length (SV, 40);
      Set_Position (SV, 12);
      Tui.Widgets.Draw
        (V, (X => Inner.X, Y => Inner.Y, Width => Inner.Width,
             Height => Inner.Height - 1), B, SV);
      Set_Content_Length (SH, 40);
      Set_Position (SH, 15);
      Set_Viewport_Length (SH, 10);
      Tui.Widgets.Draw
        (H, (X => Inner.X, Y => Inner.Y + Inner.Height - 1,
             Width => Inner.Width, Height => 1), B, SH);
   end Draw_Double;

   procedure Test_Snapshot_Double
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 8);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Double'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_double.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/scrollbar_double.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Double;

end Test_Scrollbar;
