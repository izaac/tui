with AUnit.Assertions;
with Tui.Backends.ANSI;
with Tui.Geometry;
with Tui.Style;

package body Test_ANSI is
   use AUnit.Assertions;
   use Tui.Backends.ANSI;
   use Tui.Geometry;
   use Tui.Style;

   function Esc return String is
     (1 => Character'Val (27));

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Default_Style_SGR'Access,
         "Default style SGR is empty");
      Register_Routine
        (T, Test_Named_Colors_SGR'Access,
         "Named colors SGR codes");
      Register_Routine
        (T, Test_Indexed_Colors_SGR'Access,
         "Indexed colors SGR codes");
      Register_Routine
        (T, Test_Rgb_Colors_SGR'Access,
         "RGB colors SGR codes");
      Register_Routine
        (T, Test_Modifiers_SGR'Access,
         "Modifier SGR codes in declaration order");
      Register_Routine
        (T, Test_Unset_Vs_Reset_SGR'Access,
         "Unset inherits while explicit Reset emits reset code");
      Register_Routine
        (T, Test_Underline_Color_SGR'Access,
         "Underline color SGR codes");
      Register_Routine
        (T, Test_CUP_Format'Access,
         "CUP formats row and column");
      Register_Routine
        (T, Test_Move_To'Access,
         "Move_To converts 0-based coordinates");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_ANSI");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Default_Style_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Style_To_SGR (Default_Style) = "",
              "default style must encode as empty string");
   end Test_Default_Style_SGR;

   procedure Test_Named_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Fg := To_Optional (Named (Red));
      S.Bg := To_Optional (Named (Blue));
      Assert (Style_To_SGR (S) = Esc & "[31;44m",
              "Red fg and Blue bg must map to 31;44");

      S := Default_Style;
      S.Fg := To_Optional (Named (Dark_Gray));
      S.Bg := To_Optional (Named (Light_Cyan));
      Assert (Style_To_SGR (S) = Esc & "[90;106m",
              "bright colors must map to 90..97 and 100..107");
   end Test_Named_Colors_SGR;

   procedure Test_Indexed_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Fg := To_Optional (Indexed (200));
      S.Bg := To_Optional (Indexed (5));
      Assert (Style_To_SGR (S) = Esc & "[38;5;200;48;5;5m",
              "indexed colors must use 38;5;n and 48;5;n");
   end Test_Indexed_Colors_SGR;

   procedure Test_Rgb_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Fg := To_Optional (Rgb (1, 2, 3));
      S.Bg := To_Optional (Rgb (255, 0, 128));
      Assert (Style_To_SGR (S) =
                Esc & "[38;2;1;2;3;48;2;255;0;128m",
              "RGB colors must use 38;2;r;g;b and 48;2;r;g;b");
   end Test_Rgb_Colors_SGR;

   procedure Test_Modifiers_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Modifiers := With_Modifier (No_Modifiers, Bold);
      S.Modifiers := With_Modifier (S.Modifiers, Underlined);
      S.Modifiers := With_Modifier (S.Modifiers, Crossed_Out);
      Assert (Style_To_SGR (S) = Esc & "[1;4;9m",
              "modifiers must appear in declaration order");
   end Test_Modifiers_SGR;

   procedure Test_Unset_Vs_Reset_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Bg := To_Optional (Named (Red));
      Assert (Style_To_SGR (S) = Esc & "[41m",
              "unset Fg must emit no code");

      S.Fg := To_Optional (Reset_Color);
      Assert (Style_To_SGR (S) = Esc & "[39;41m",
              "explicit Reset Fg must emit 39");
   end Test_Unset_Vs_Reset_SGR;

   procedure Test_Underline_Color_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Style := Default_Style;
   begin
      S.Underline := To_Optional (Named (Green));
      Assert (Style_To_SGR (S) = Esc & "[58;5;2m",
              "named underline color must use 58;5;n");

      S.Underline := To_Optional (Rgb (10, 20, 30));
      Assert (Style_To_SGR (S) = Esc & "[58;2;10;20;30m",
              "RGB underline color must use 58;2;r;g;b");

      S.Underline := To_Optional (Reset_Color);
      Assert (Style_To_SGR (S) = Esc & "[59m",
              "explicit Reset underline must emit 59");
   end Test_Underline_Color_SGR;

   procedure Test_CUP_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (CUP (1, 1) = Esc & "[1;1H",
              "CUP(1,1) must be ESC[1;1H");
      Assert (CUP (12, 40) = Esc & "[12;40H",
              "CUP(12,40) must be ESC[12;40H");
   end Test_CUP_Format;

   procedure Test_Move_To
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Move_To (0, 0) = Esc & "[1;1H",
              "Move_To(0,0) must be ESC[1;1H");
      Assert (Move_To (4, 2) = Esc & "[3;5H",
              "Move_To(4,2) must be ESC[3;5H");
   end Test_Move_To;
end Test_ANSI;
