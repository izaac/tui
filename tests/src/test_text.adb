with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Tui.Text;

package body Test_Text is
   use AUnit.Assertions;
   use Tui.Text;
   use type Ada.Containers.Count_Type;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Lf_Split'Access, "To_Text splits on LF");
      Register_Routine
        (T, Test_Trailing_Lf'Access, "Trailing LF adds no empty line");
      Register_Routine
        (T, Test_Width'Access, "Line width and emptiness");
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
end Test_Text;
