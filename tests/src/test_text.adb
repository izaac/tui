with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;

package body Test_Text is
   use AUnit.Assertions;
   use Tui.Text;
   use type Ada.Containers.Count_Type;
   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;

   function Red_Style return Tui.Style.Style is
     ((Fg => Tui.Style.To_Optional
         (Tui.Style.Named (Tui.Style.Red)),
       Bg => Tui.Style.Default_Style.Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Lf_Split'Access, "To_Text splits on LF");
      Register_Routine
        (T, Test_Trailing_Lf'Access, "Trailing LF adds no empty line");
      Register_Routine
        (T, Test_Width'Access, "Line width and emptiness");
      Register_Routine
        (T, Test_Style_Helpers'Access,
         "Line and Text style fields and helpers");
      Register_Routine
        (T, Test_Display_Width'Access,
         "Display width for spans, lines and text");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Text");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Lf_Split
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Txt : constant Text := To_Text
        ("ab" & ASCII.LF & "cd" & ASCII.LF & "ef");
      function Content (I : Positive) return String is
        (Ada.Strings.Unbounded.To_String
           (Txt.Lines (I).Spans (1).Content));
   begin
      Assert (Txt.Lines.Length = 3, "expected 3 lines");
      Assert (Content (1) = "ab", "line 1 content");
      Assert (Content (2) = "cd", "line 2 content");
      Assert (Content (3) = "ef", "line 3 content");
   end Test_Lf_Split;

   procedure Test_Trailing_Lf
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      One : constant Text := To_Text ("ab" & ASCII.LF);
      Two : constant Text := To_Text ("a" & ASCII.LF & ASCII.LF);
   begin
      Assert (One.Lines.Length = 1,
              "trailing LF must not add an empty line");
      Assert (Ada.Strings.Unbounded.To_String
                (One.Lines (1).Spans (1).Content) = "ab",
              "trailing LF line content");
      Assert (Two.Lines.Length = 2,
              "double trailing LF leaves one empty line");
      Assert (Width (Two.Lines (2)) = 0,
              "second line of double LF is empty");
   end Test_Trailing_Lf;

   procedure Test_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      L : Line := To_Line ("abc");
   begin
      Assert (Width (L) = 3, "single span width");
      Assert (not Is_Empty (L), "non-empty line");
      L.Spans.Append (To_Span ("de"));
      Assert (Width (L) = 5, "width sums span lengths");
      Assert (Width (To_Line ("")) = 0, "empty line width");
      Assert (Is_Empty (To_Line ("")), "empty line is empty");
   end Test_Width;

   procedure Test_Style_Helpers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Span : constant Tui.Text.Span := To_Span ("ab");
      Patched_Span : Tui.Text.Span;
      L : Line := To_Line ("ab");
      Txt : Text := To_Text ("a" & ASCII.LF & "bbb");
      L2 : Line;
   begin
      Patched_Span := Patch_Style (Span, Red_Style);
      Assert (Patched_Span.Style.Fg.Set
              and then Patched_Span.Style.Fg.Value.Name
                = Tui.Style.Red,
              "Span patch style sets foreground");
      Assert (Span.Style = Tui.Style.Default_Style,
              "Span patch returns a copy");
      Assert (Reset_Style (Patched_Span).Style
              = Tui.Style.Default_Style,
              "Span reset style clears style");

      L.Align := Center;
      L := Patch_Style (L, Red_Style);
      L := Patch_Style
        (L, Tui.Style.With_Modifier
              (Tui.Style.Default_Style, Tui.Style.Bold));
      Assert (L.Style.Fg.Set
              and then L.Style.Fg.Value.Name = Tui.Style.Red
              and then Tui.Style.Has (L.Style.Modifiers, Tui.Style.Bold),
              "Line patch style composes fields and modifiers");
      L2 := Reset_Style (L);
      Assert (L2.Style = Tui.Style.Default_Style,
              "Line reset style clears style");
      Assert (L2.Align = Center, "Line reset style keeps alignment");

      Push_Span (L, To_Span ("cd"));
      Assert (Width (L) = 4, "Push_Span appends content");

      Assert (Height (Txt) = 2, "Text height counts lines");
      Assert (Width (Txt) = 3, "Text width is max line width");
      Txt := Patch_Style (Txt, Red_Style);
      Assert (Txt.Style.Fg.Set
              and then Txt.Style.Fg.Value.Name = Tui.Style.Red,
              "Text patch style sets style field");
      Assert (Reset_Style (Txt).Style = Tui.Style.Default_Style,
              "Text reset style clears style");
      Push_Line (Txt, To_Line ("cccc"));
      Assert (Height (Txt) = 3, "Push_Line appends a line");
      Assert (Width (Txt) = 4, "Text width updates after Push_Line");
   end Test_Style_Helpers;

   procedure Test_Display_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Acute : constant String := Tui.Symbols.UTF8 (16#0301#);
      S     : constant Tui.Text.Span := To_Span ("a" & Shi);
      L     : constant Line := To_Line ("a" & Shi & "e" & Acute);
      Txt   : constant Text := To_Text ("abc" & ASCII.LF & "a" & Shi);
   begin
      Assert (Width (S) = 3, "Span display width");
      Assert (Display_Width (S) = 3, "Span Display_Width alias");
      Assert (Width (L) = 4, "Line display width with wide and mark");
      Assert (Display_Width (L) = 4, "Line Display_Width alias");
      Assert (Display_Width (Txt) = 3,
              "Text Display_Width uses max line width");
      Assert (Width (Txt) = 3, "Text width uses display width");
      Assert (Is_Empty (To_Line (Acute)),
              "combining-only line has zero width");
   end Test_Display_Width;
end Test_Text;
