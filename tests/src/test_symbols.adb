with AUnit.Assertions;
with Tui.Symbols;

package body Test_Symbols is
   use AUnit.Assertions;
   use Tui.Symbols;

   function B3 (A, B, C : Natural) return String is
     ([Character'Val (A), Character'Val (B), Character'Val (C)]);

   function B2 (A, B : Natural) return String is
     ([Character'Val (A), Character'Val (B)]);

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_UTF8_Widths'Access,
         "UTF8 helper encodes 1 to 4 byte sequences");
      Register_Routine
        (T, Test_Border_Rounded_Bytes'Access,
         "Rounded border glyphs carry exact UTF-8 bytes");
      Register_Routine
        (T, Test_Bars_And_Lines'Access,
         "Bar and line sets expose expected glyphs");
      Register_Routine
        (T, Test_Scrollbar_Sets'Access,
         "Scrollbar sets expose exact ratatui glyphs");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Symbols");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_UTF8_Widths
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (UTF8 (Character'Pos ('A')) = "A",
              "ASCII letter encodes as one byte");
      Assert (UTF8 (Character'Pos ('A'))'Length = 1,
              "ASCII length is one");
      Assert (UTF8 (16#E9#) = B2 (16#C3#, 16#A9#),
              "e acute encodes as two bytes");
      Assert (UTF8 (16#2500#) = B3 (16#E2#, 16#94#, 16#80#),
              "box horizontal encodes as three bytes");
      Assert (UTF8 (16#28FF#) = B3 (16#E2#, 16#A3#, 16#BF#),
              "braille full cell encodes as three bytes");
      Assert (UTF8 (16#1F600#)
              = [Character'Val (16#F0#), Character'Val (16#9F#),
                 Character'Val (16#98#), Character'Val (16#80#)],
              "emoji encodes as four bytes");
   end Test_UTF8_Widths;

   procedure Test_Border_Rounded_Bytes
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Img (Border_Rounded.Top_Left)
              = B3 (16#E2#, 16#95#, 16#AD#),
              "rounded top-left is U+256D");
      Assert (Img (Border_Rounded.Top_Right)
              = B3 (16#E2#, 16#95#, 16#AE#),
              "rounded top-right is U+256E");
      Assert (Img (Border_Rounded.Bottom_Left)
              = B3 (16#E2#, 16#95#, 16#B0#),
              "rounded bottom-left is U+2570");
      Assert (Img (Border_Rounded.Bottom_Right)
              = B3 (16#E2#, 16#95#, 16#AF#),
              "rounded bottom-right is U+256F");
      Assert (Img (Border_Rounded.Horizontal)
              = B3 (16#E2#, 16#94#, 16#80#),
              "rounded horizontal is U+2500");
      Assert (Img (Border_Rounded.Vertical)
              = B3 (16#E2#, 16#94#, 16#82#),
              "rounded vertical is U+2502");
      Assert (Img (Border_Rounded.Top_Left)'Length = 3,
              "box glyph image exposes three bytes");
      Assert (Img (Bar_Empty) = " " and then Img (Bar_Empty)'Length = 1,
              "empty bar image exposes one space byte");
      Assert (Img (Line_Double.Cross) = B3 (16#E2#, 16#95#, 16#AC#),
              "double cross is U+256C");
      Assert (Img (Border_Thick.Vertical) = B3 (16#E2#, 16#94#, 16#83#),
              "thick vertical is U+2503");
      Assert (Img (Border_Plain.Top_Left) = B3 (16#E2#, 16#94#, 16#8C#),
              "plain top-left is U+250C");
   end Test_Border_Rounded_Bytes;

   procedure Test_Bars_And_Lines
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Img (Bar_Eighth (0)) = " ",
              "eighth bar level 0 is a space");
      Assert (Img (Bar_Eighth (8)) = B3 (16#E2#, 16#96#, 16#88#),
              "eighth bar level 8 is full block U+2588");
      Assert (Img (Bar_Eighth (1)) = B3 (16#E2#, 16#96#, 16#81#),
              "eighth bar level 1 is U+2581");
      Assert (Img (Bar_Half) = B3 (16#E2#, 16#96#, 16#8C#),
              "half bar is left half block U+258C");
      Assert (Img (Bar_Nine_Levels.Full) = Img (Bar_Eighth (8))
              and then Img (Bar_Nine_Levels.Empty) = " ",
              "nine-level set spans empty to full");
      Assert (Img (Bar_Three_Levels.Half) = Img (Bar_Half)
              and then Img (Bar_Three_Levels.Empty) = " ",
              "three-level set uses half and empty");
      Assert (Img (Line_Normal.Cross) = B3 (16#E2#, 16#94#, 16#BC#),
              "normal line cross is U+253C");
      Assert (Img (Line_Rounded.Top_Left)
              = Img (Border_Rounded.Top_Left),
              "rounded line set shares rounded corner");
      Assert (Img (Line_Double.Horizontal)
              = B3 (16#E2#, 16#95#, 16#90#),
              "double line horizontal is U+2550");
      Assert (Img (Line_Thick.Horizontal)
              = B3 (16#E2#, 16#94#, 16#81#),
              "thick line horizontal is U+2501");
   end Test_Bars_And_Lines;

   procedure Test_Scrollbar_Sets
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Img (Scrollbar_Vertical.Track)
              = B3 (16#E2#, 16#94#, 16#82#),
              "vertical track is U+2502");
      Assert (Img (Scrollbar_Vertical.Thumb)
              = B3 (16#E2#, 16#96#, 16#88#),
              "vertical thumb is full block U+2588");
      Assert (Img (Scrollbar_Vertical.Begin_Symbol)
              = B3 (16#E2#, 16#86#, 16#91#),
              "vertical begin is U+2191");
      Assert (Img (Scrollbar_Vertical.End_Symbol)
              = B3 (16#E2#, 16#86#, 16#93#),
              "vertical end is U+2193");
      Assert (Img (Scrollbar_Horizontal.Track)
              = B3 (16#E2#, 16#94#, 16#80#),
              "horizontal track is U+2500");
      Assert (Img (Scrollbar_Horizontal.Begin_Symbol)
              = B3 (16#E2#, 16#86#, 16#90#),
              "horizontal begin is U+2190");
      Assert (Img (Scrollbar_Horizontal.End_Symbol)
              = B3 (16#E2#, 16#86#, 16#92#),
              "horizontal end is U+2192");
      Assert (Img (Scrollbar_Double_Vertical.Track)
              = B3 (16#E2#, 16#95#, 16#91#),
              "double vertical track is U+2551");
      Assert (Img (Scrollbar_Double_Vertical.Begin_Symbol)
              = B3 (16#E2#, 16#96#, 16#B2#),
              "double vertical begin is U+25B2");
      Assert (Img (Scrollbar_Double_Vertical.End_Symbol)
              = B3 (16#E2#, 16#96#, 16#BC#),
              "double vertical end is U+25BC");
      Assert (Img (Scrollbar_Double_Horizontal.Track)
              = B3 (16#E2#, 16#95#, 16#90#),
              "double horizontal track is U+2550");
      Assert (Img (Scrollbar_Double_Horizontal.Begin_Symbol)
              = B3 (16#E2#, 16#97#, 16#84#),
              "double horizontal begin is U+25C4");
      Assert (Img (Scrollbar_Double_Horizontal.End_Symbol)
              = B3 (16#E2#, 16#96#, 16#BA#),
              "double horizontal end is U+25BA");
   end Test_Scrollbar_Sets;
end Test_Symbols;
