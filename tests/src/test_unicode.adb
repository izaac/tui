with AUnit.Assertions;
with Tui.Symbols;
with Tui.Unicode;

package body Test_Unicode is
   use AUnit.Assertions;
   use Tui.Unicode;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Ascii'Access, "Display width for ASCII and empty");
      Register_Routine
        (T, Test_Wide'Access, "Display width for CJK and emoji");
      Register_Routine
        (T, Test_Zero_Width'Access,
         "Combining marks and zero-width controls");
      Register_Routine
        (T, Test_Malformed'Access,
         "Malformed UTF-8 counts one per byte");
      Register_Routine
        (T, Test_Decode'Access, "UTF-8 decode lengths and code points");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Unicode");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Ascii
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Display_Width ("") = 0, "empty string width");
      Assert (Glyph_Width ("") = 0, "empty glyph width");
      Assert (Display_Width ("hello") = 5, "ascii width");
      Assert (Glyph_Width ("abc") = 1, "first ascii glyph width");
      Assert (Display_Width (" ") = 1, "space width");
      Assert (Code_Point_Width (Character'Pos ('Z')) = 1,
              "direct ASCII code point width");
   end Test_Ascii;

   procedure Test_Wide
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Jie   : constant String := Tui.Symbols.UTF8 (16#754C#);
      A     : constant String := Tui.Symbols.UTF8 (16#3042#);
      Ka    : constant String := Tui.Symbols.UTF8 (16#30AB#);
      Ga    : constant String := Tui.Symbols.UTF8 (16#AC00#);
      Full  : constant String := Tui.Symbols.UTF8 (16#FF21#);
      Stop  : constant String := Tui.Symbols.UTF8 (16#3002#);
      Grin  : constant String := Tui.Symbols.UTF8 (16#1F600#);
      Rocket : constant String := Tui.Symbols.UTF8 (16#1F680#);
      Mahjong : constant String := Tui.Symbols.UTF8 (16#1F004#);
      Middle : constant String := Tui.Symbols.UTF8 (16#00B7#);
   begin
      Assert (Display_Width (Shi) = 2, "CJK ideograph is wide");
      Assert (Display_Width (Jie) = 2, "second CJK ideograph is wide");
      Assert (Display_Width (A) = 2, "hiragana is wide");
      Assert (Display_Width (Ka) = 2, "katakana is wide");
      Assert (Display_Width (Ga) = 2, "Hangul syllable is wide");
      Assert (Display_Width (Full) = 2, "fullwidth letter is wide");
      Assert (Display_Width (Stop) = 2, "CJK punctuation is wide");
      Assert (Display_Width (Grin) = 2, "grinning emoji is wide");
      Assert (Display_Width (Rocket) = 2, "rocket emoji is wide");
      Assert (Display_Width (Mahjong) = 2, "mahjong emoji is wide");
      Assert (Display_Width (Middle) = 1, "ambiguous middle dot is 1");
      Assert (Display_Width ("a" & Shi & "b") = 4,
              "mixed ASCII and wide text width");
      Assert (Display_Width (Shi & Jie) = 4, "two wide glyphs width 4");
      Assert (Glyph_Width (Shi & "abc") = 2,
              "first wide glyph width");
      Assert (Glyph_Width ("a" & Shi) = 1,
              "first narrow glyph width");
   end Test_Wide;

   procedure Test_Zero_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Acute : constant String := Tui.Symbols.UTF8 (16#0301#);
      Circ  : constant String := Tui.Symbols.UTF8 (16#20DD#);
      Vsel  : constant String := Tui.Symbols.UTF8 (16#FE0F#);
      Zwj   : constant String := Tui.Symbols.UTF8 (16#200D#);
      Zwnj  : constant String := Tui.Symbols.UTF8 (16#200C#);
      Zwsp  : constant String := Tui.Symbols.UTF8 (16#200B#);
      Hebrew : constant String := Tui.Symbols.UTF8 (16#05B0#);
      Thai  : constant String := Tui.Symbols.UTF8 (16#0E31#);
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
   begin
      Assert (Display_Width (Acute) = 0, "combining acute width 0");
      Assert (Glyph_Width (Acute) = 0, "leading combining glyph width 0");
      Assert (Display_Width ("e" & Acute) = 1,
              "base plus combining width is base");
      Assert (Display_Width ("e" & Acute & "x") = 2,
              "combining mark does not advance width");
      Assert (Display_Width (Circ) = 0, "enclosing mark width 0");
      Assert (Display_Width (Vsel) = 0,
              "variation selector width 0");
      Assert (Display_Width (Zwj) = 0, "zero-width joiner width 0");
      Assert (Display_Width (Zwnj) = 0, "zero-width non-joiner width 0");
      Assert (Display_Width (Zwsp) = 0, "zero-width space width 0");
      Assert (Display_Width (Hebrew) = 0, "Hebrew point width 0");
      Assert (Display_Width (Thai) = 0, "Thai vowel mark width 0");
      Assert (Display_Width (Shi & Acute) = 2,
              "combining mark after wide glyph keeps width 2");
      Assert (Display_Width ("a" & Zwj & "b") = 2,
              "ZWJ adds no width between bases");
      Assert (Display_Width (Shi & Vsel) = 2,
              "variation selector after wide glyph adds none");
   end Test_Zero_Width;

   procedure Test_Malformed
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Lone    : constant String := [1 => Character'Val (16#FF#)];
      Cont    : constant String := [1 => Character'Val (16#80#)];
      Trunc   : constant String :=
        [Character'Val (16#E2#), Character'Val (16#82#)];
      Overlong : constant String :=
        [Character'Val (16#C0#), Character'Val (16#AF#)];
      BadCont : constant String :=
        [Character'Val (16#E2#), Character'Val (16#28#),
         Character'Val (16#A1#)];
      Surrogate : constant String :=
        [Character'Val (16#ED#), Character'Val (16#A0#),
         Character'Val (16#80#)];
   begin
      Assert (Display_Width (Lone) = 1, "0xFF is width 1");
      Assert (Display_Width (Cont) = 1, "lone continuation is width 1");
      Assert (Display_Width (Trunc) = 2, "truncated bytes each width 1");
      Assert (Display_Width (Overlong) = 2,
              "overlong encoding bytes each width 1");
      Assert (Display_Width (BadCont) = 3,
              "bad continuation bytes each width 1");
      Assert (Display_Width (Surrogate) = 3,
              "surrogate sequence bytes each width 1");
      Assert (Display_Width ("a" & Lone & "b") = 3,
              "malformed byte between ASCII counts 1");
   end Test_Malformed;

   procedure Test_Decode
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E_Acute : constant String := Tui.Symbols.UTF8 (16#00E9#);
      Shi     : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Grin    : constant String := Tui.Symbols.UTF8 (16#1F600#);
      Bad     : constant String :=
        [Character'Val (16#F0#), Character'Val (16#9F#)];
   begin
      Assert (UTF8_Length (E_Acute, 1) = 2, "two-byte length");
      Assert (Decode_At (E_Acute, 1) = 16#00E9#, "two-byte decode");
      Assert (UTF8_Length (Shi, 1) = 3, "three-byte length");
      Assert (Decode_At (Shi, 1) = 16#4E16#, "three-byte decode");
      Assert (UTF8_Length (Grin, 1) = 4, "four-byte length");
      Assert (Decode_At (Grin, 1) = 16#1F600#, "four-byte decode");
      Assert (UTF8_Length (Bad, 1) = 1, "truncated four-byte lead length 1");
      Assert (Decode_At (Bad, 1) = 16#F0#, "malformed decode yields byte");
      Assert (Code_Point_Width (16#4E16#) = 2, "wide code point width");
      Assert (Code_Point_Width (16#0301#) = 0, "mark code point width");
      Assert (Code_Point_Width (16#0041#) = 1, "ASCII code point width");
   end Test_Decode;
end Test_Unicode;
