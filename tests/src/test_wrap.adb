with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;
with Tui.Wrap;

package body Test_Wrap is
   use AUnit.Assertions;
   use Tui.Wrap;
   use type Ada.Containers.Count_Type;
   use type Tui.Style.Style;
   use type Tui.Style.Named_Color;
   use type Tui.Text.Alignment;

   function Line_Text (L : Tui.Text.Line) return String is
      R : Ada.Strings.Unbounded.Unbounded_String;
   begin
      for S of L.Spans loop
         Ada.Strings.Unbounded.Append (R, S.Content);
      end loop;
      return Ada.Strings.Unbounded.To_String (R);
   end Line_Text;

   function Content
     (Lines : Tui.Text.Line_Vectors.Vector;
      Index : Positive) return String
   is
     (Line_Text (Lines (Index)));

   function Red_Style return Tui.Style.Style is
     ((Fg => Tui.Style.To_Optional
         (Tui.Style.Named (Tui.Style.Red)),
       Bg => Tui.Style.Default_Style.Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   function Blue_Style return Tui.Style.Style is
     ((Fg => Tui.Style.To_Optional
         (Tui.Style.Named (Tui.Style.Blue)),
       Bg => Tui.Style.Default_Style.Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Trim_Wrap'Access, "Trim word wrap breaks at spaces");
      Register_Routine
        (T, Test_No_Trim_Wrap'Access,
         "No_Trim wrap preserves spaces");
      Register_Routine
        (T, Test_Long_Word'Access,
         "Long words split at display width");
      Register_Routine
        (T, Test_Wide_And_Combining'Access,
         "Wrap never splits wide glyphs or combining marks");
      Register_Routine
        (T, Test_Styles'Access,
         "Wrap preserves span styles across lines");
      Register_Routine
        (T, Test_Empty_And_Zero'Access,
         "Empty lines and zero width wrap");
      Register_Routine
        (T, Test_No_Wrap'Access, "None mode leaves lines unchanged");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Wrap");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Trim_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      W5 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hello world"), 5, Trim);
      W11 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hello world"), 11, Trim);
      Lead : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("  hello"), 10, Trim);
      Trail : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hi   "), 10, Trim);
      Both : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("a  b"), 4, Trim);
      Tight : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("a  b"), 3, Trim);
   begin
      Assert (W5.Length = 2, "width 5 gives two lines");
      Assert (Content (W5, 1) = "hello", "first line hello");
      Assert (Content (W5, 2) = "world", "second line world");
      Assert (W11.Length = 1 and then Content (W11, 1) = "hello world",
              "fits on one line");
      Assert (Lead.Length = 1 and then Content (Lead, 1) = "hello",
              "leading whitespace trimmed");
      Assert (Trail.Length = 1 and then Content (Trail, 1) = "hi",
              "trailing whitespace trimmed");
      Assert (Both.Length = 1 and then Content (Both, 1) = "a  b",
              "interior space run preserved when it fits");
      Assert (Tight.Length = 2
              and then Content (Tight, 1) = "a"
              and then Content (Tight, 2) = "b",
              "space run at wrap drops as one break");
   end Test_Trim_Wrap;

   procedure Test_No_Trim_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Lead : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("  hello"), 20, No_Trim);
      W6 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hello world"), 6, No_Trim);
      W11 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hello world"), 11, No_Trim);
      W5 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hello world"), 5, No_Trim);
      Spaces : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("hi  "), 10, No_Trim);
   begin
      Assert (Lead.Length = 1 and then Content (Lead, 1) = "  hello",
              "No_Trim preserves leading spaces");
      Assert (W6.Length = 2 and then Content (W6, 1) = "hello ",
              "trailing space stays on first line");
      Assert (Content (W6, 2) = "world", "word starts next line");
      Assert (W11.Length = 1 and then Content (W11, 1) = "hello world",
              "fits with space preserved");
      Assert (W5.Length = 3
              and then Content (W5, 1) = "hello"
              and then Content (W5, 2) = " worl"
              and then Content (W5, 3) = "d",
              "No_Trim fills lines preserving the space");
      Assert (Spaces.Length = 1 and then Content (Spaces, 1) = "hi  ",
              "trailing spaces preserved");
   end Test_No_Trim_Wrap;

   procedure Test_Long_Word
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      W3 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abcdefgh"), 3, Trim);
      Fit : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abcdefgh"), 8, Trim);
      After : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("ab cdefgh"), 4, Trim);
      NoTrim : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abcdefgh"), 3, No_Trim);
   begin
      Assert (W3.Length = 3
              and then Content (W3, 1) = "abc"
              and then Content (W3, 2) = "def"
              and then Content (W3, 3) = "gh",
              "long word split at width 3");
      Assert (Fit.Length = 1 and then Content (Fit, 1) = "abcdefgh",
              "exact fit not split");
      Assert (After.Length = 3
              and then Content (After, 1) = "ab"
              and then Content (After, 2) = "cdef"
              and then Content (After, 3) = "gh",
              "long word breaks after earlier word");
      Assert (NoTrim.Length = 3 and then Content (NoTrim, 1) = "abc",
              "No_Trim splits long words too");
   end Test_Long_Word;

   procedure Test_Wide_And_Combining
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Jie   : constant String := Tui.Symbols.UTF8 (16#754C#);
      Acute : constant String := Tui.Symbols.UTF8 (16#0301#);
      W4 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line (Shi & Jie & Shi & Jie), 4, Trim);
      W3 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line (Shi & Jie & Shi), 3, Trim);
      W1 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line (Shi), 1, Trim);
      Mark : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("e" & Acute & "x"), 1, Trim);
      Mark2 : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("e" & Acute & "x"), 2, Trim);
   begin
      Assert (W4.Length = 2, "four wide glyphs wrap to two lines");
      Assert (Content (W4, 1) = Shi & Jie, "first wide pair intact");
      Assert (Content (W4, 2) = Shi & Jie, "second wide pair intact");
      Assert (W3.Length = 3,
              "width 3 fits one wide glyph per line");
      Assert (Content (W3, 1) = Shi and then Content (W3, 2) = Jie
              and then Content (W3, 3) = Shi,
              "wide glyphs not split at odd width");
      Assert (W1.Length = 1 and then Content (W1, 1) = Shi,
              "glyph wider than limit stays whole on its own line");
      Assert (Mark.Length = 2
              and then Content (Mark, 1) = "e" & Acute
              and then Content (Mark, 2) = "x",
              "combining mark stays with base glyph");
      Assert (Mark2.Length = 1 and then Content (Mark2, 1) = "e" & Acute & "x",
              "combining mark consumes no wrap width");
   end Test_Wide_And_Combining;

   procedure Test_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      L : Tui.Text.Line := Tui.Text.To_Line ("ab", Style => Red_Style);
      Red : constant Tui.Style.Style := Red_Style;
      Blue : constant Tui.Style.Style := Blue_Style;
      W : Tui.Text.Line_Vectors.Vector;
      One : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abcd", Style => Red_Style), 2, Trim);
      Plain : Tui.Text.Line := Tui.Text.To_Line ("ab");
   begin
      L.Spans.Append (Tui.Text.To_Span ("cd", Blue));
      W := Wrap_Line (L, 2, Trim);
      Assert (W.Length = 2, "two lines across spans");
      Assert (Content (W, 1) = "ab"
              and then W (1).Spans (1).Style = Red,
              "first line keeps red style");
      Assert (Content (W, 2) = "cd"
              and then W (2).Spans (1).Style = Blue,
              "second line keeps blue style");
      Assert (One.Length = 2
              and then One (1).Spans (1).Style = Red
              and then One (2).Spans (1).Style = Red,
              "style preserved when wrapping inside one span");
      Plain.Align := Tui.Text.Center;
      Plain.Style := Red;
      W := Wrap_Line (Plain, 1, Trim);
      Assert (W.Length = 2
              and then W (2).Align = Tui.Text.Center
              and then W (2).Style = Red,
              "line alignment and style copied to wrapped lines");
   end Test_Styles;

   procedure Test_Empty_And_Zero
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Empty : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line (""), 5, Trim);
      Zero : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abc"), 0, Trim);
      Txt : constant Tui.Text.Text :=
        Wrap_Text (Tui.Text.To_Text
                     ("ab" & ASCII.LF & "cd"), 1, Trim);
   begin
      Assert (Empty.Length = 1 and then Content (Empty, 1) = "",
              "empty line wraps to one empty line");
      Assert (Zero.Length = 1 and then Content (Zero, 1) = "",
              "width zero yields one empty line");
      Assert (Txt.Lines.Length = 4, "each line wraps separately");
      Assert (Content (Txt.Lines, 1) = "a"
              and then Content (Txt.Lines, 2) = "b"
              and then Content (Txt.Lines, 3) = "c"
              and then Content (Txt.Lines, 4) = "d",
              "wrapped text content");
   end Test_Empty_And_Zero;

   procedure Test_No_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      W : constant Tui.Text.Line_Vectors.Vector :=
        Wrap_Line (Tui.Text.To_Line ("abcdef"), 2, None);
      Txt : constant Tui.Text.Text :=
        Wrap_Text (Tui.Text.To_Text ("abcdef"), 2, None);
   begin
      Assert (W.Length = 1 and then Content (W, 1) = "abcdef",
              "None returns line unchanged");
      Assert (Txt.Lines.Length = 1
              and then Content (Txt.Lines, 1) = "abcdef",
              "Wrap_Text None leaves lines unchanged");
   end Test_No_Wrap;
end Test_Wrap;
