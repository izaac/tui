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
        (T, Test_Border_Variants'Access,
         "Dashed, quadrant, proportional, empty and full border sets");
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
      Assert (Img (Border_Rounded.Horizontal_Top)
              = B3 (16#E2#, 16#94#, 16#80#),
              "rounded horizontal is U+2500");
      Assert (Img (Border_Rounded.Vertical_Left)
              = B3 (16#E2#, 16#94#, 16#82#),
              "rounded vertical is U+2502");
      Assert (Img (Border_Rounded.Top_Left)'Length = 3,
              "box glyph image exposes three bytes");
      Assert (Img (Bar_Empty) = " " and then Img (Bar_Empty)'Length = 1,
              "empty bar image exposes one space byte");
      Assert (Img (Line_Double.Cross) = B3 (16#E2#, 16#95#, 16#AC#),
              "double cross is U+256C");
      Assert (Img (Border_Thick.Vertical_Left) = B3 (16#E2#, 16#94#, 16#83#),
              "thick vertical is U+2503");
      Assert (Img (Border_Plain.Top_Left) = B3 (16#E2#, 16#94#, 16#8C#),
              "plain top-left is U+250C");
   end Test_Border_Rounded_Bytes;

   procedure Test_Border_Variants
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Img (Border_Light_Double_Dashed.Horizontal_Top)
              = B3 (16#E2#, 16#95#, 16#8C#),
              "light double dashed horizontal is U+254C");
      Assert (Img (Border_Light_Double_Dashed.Vertical_Right)
              = B3 (16#E2#, 16#95#, 16#8E#),
              "light double dashed vertical is U+254E");
      Assert (Img (Border_Heavy_Double_Dashed.Horizontal_Bottom)
              = B3 (16#E2#, 16#95#, 16#8D#),
              "heavy double dashed horizontal is U+254D");
      Assert (Img (Border_Heavy_Double_Dashed.Vertical_Left)
              = B3 (16#E2#, 16#95#, 16#8F#),
              "heavy double dashed vertical is U+254F");
      Assert (Img (Border_Light_Triple_Dashed.Horizontal_Top)
              = B3 (16#E2#, 16#94#, 16#84#)
              and then Img (Border_Light_Triple_Dashed.Vertical_Left)
                = B3 (16#E2#, 16#94#, 16#86#),
              "light triple dashed uses U+2504 and U+2506");
      Assert (Img (Border_Heavy_Triple_Dashed.Horizontal_Top)
              = B3 (16#E2#, 16#94#, 16#85#)
              and then Img (Border_Heavy_Triple_Dashed.Vertical_Left)
                = B3 (16#E2#, 16#94#, 16#87#),
              "heavy triple dashed uses U+2505 and U+2507");
      Assert (Img (Border_Light_Quadruple_Dashed.Horizontal_Top)
              = B3 (16#E2#, 16#94#, 16#88#)
              and then Img (Border_Light_Quadruple_Dashed.Vertical_Left)
                = B3 (16#E2#, 16#94#, 16#8A#),
              "light quadruple dashed uses U+2508 and U+250A");
      Assert (Img (Border_Heavy_Quadruple_Dashed.Horizontal_Top)
              = B3 (16#E2#, 16#94#, 16#89#)
              and then Img (Border_Heavy_Quadruple_Dashed.Vertical_Left)
                = B3 (16#E2#, 16#94#, 16#8B#),
              "heavy quadruple dashed uses U+2509 and U+250B");
      Assert (Img (Border_Quadrant_Inside.Top_Left)
              = B3 (16#E2#, 16#96#, 16#97#)
              and then Img (Border_Quadrant_Inside.Top_Right)
                = B3 (16#E2#, 16#96#, 16#96#)
              and then Img (Border_Quadrant_Inside.Bottom_Left)
                = B3 (16#E2#, 16#96#, 16#9D#)
              and then Img (Border_Quadrant_Inside.Bottom_Right)
                = B3 (16#E2#, 16#96#, 16#98#),
              "quadrant inside corners are ▗ ▖ ▝ ▘");
      Assert (Img (Border_Quadrant_Inside.Vertical_Left)
              = B3 (16#E2#, 16#96#, 16#90#)
              and then Img (Border_Quadrant_Inside.Vertical_Right)
                = B3 (16#E2#, 16#96#, 16#8C#)
              and then Img (Border_Quadrant_Inside.Horizontal_Top)
                = B3 (16#E2#, 16#96#, 16#84#)
              and then Img (Border_Quadrant_Inside.Horizontal_Bottom)
                = B3 (16#E2#, 16#96#, 16#80#),
              "quadrant inside sides are ▌ ▐ ▀ ▄ reversed");
      Assert (Img (Border_Quadrant_Outside.Top_Left)
              = B3 (16#E2#, 16#96#, 16#9B#)
              and then Img (Border_Quadrant_Outside.Top_Right)
                = B3 (16#E2#, 16#96#, 16#9C#)
              and then Img (Border_Quadrant_Outside.Bottom_Left)
                = B3 (16#E2#, 16#96#, 16#99#)
              and then Img (Border_Quadrant_Outside.Bottom_Right)
                = B3 (16#E2#, 16#96#, 16#9F#),
              "quadrant outside corners are ▛ ▜ ▙ ▟");
      Assert (Img (Border_Quadrant_Outside.Vertical_Left)
              = B3 (16#E2#, 16#96#, 16#8C#)
              and then Img (Border_Quadrant_Outside.Vertical_Right)
                = B3 (16#E2#, 16#96#, 16#90#)
              and then Img (Border_Quadrant_Outside.Horizontal_Top)
                = B3 (16#E2#, 16#96#, 16#80#)
              and then Img (Border_Quadrant_Outside.Horizontal_Bottom)
                = B3 (16#E2#, 16#96#, 16#84#),
              "quadrant outside sides are ▌ ▐ ▀ ▄");
      Assert (Img (Border_One_Eighth_Wide.Horizontal_Top)
              = B3 (16#E2#, 16#96#, 16#81#)
              and then Img (Border_One_Eighth_Tall.Horizontal_Bottom)
                = B3 (16#E2#, 16#96#, 16#81#),
              "one-eighth borders use lower/upper eighth blocks");
      Assert (Img (Border_Proportional_Wide.Vertical_Left)
              = B3 (16#E2#, 16#96#, 16#88#)
              and then Img (Border_Proportional_Tall.Horizontal_Top)
                = B3 (16#E2#, 16#96#, 16#80#),
              "proportional borders use full and half blocks");
      Assert (Img (Border_Full.Horizontal_Bottom)
              = B3 (16#E2#, 16#96#, 16#88#),
              "full border uses U+2588");
      Assert (Img (Border_Empty.Top_Left) = " "
              and then Img (Border_Empty.Vertical_Right) = " ",
              "empty border uses spaces");
      Assert (Img (Line_Light_Double_Dashed.Horizontal)
              = B3 (16#E2#, 16#95#, 16#8C#)
              and then Img (Line_Heavy_Quadruple_Dashed.Cross)
                = B3 (16#E2#, 16#95#, 16#8B#),
              "dashed line sets expose dashed segments and thick corners");
      Assert (Img (Block_Full) = B3 (16#E2#, 16#96#, 16#88#)
              and then Img (Block_Half) = B3 (16#E2#, 16#96#, 16#8C#)
              and then Img (Block_One_Eighth) = B3 (16#E2#, 16#96#, 16#8F#),
              "named block glyphs match ratatui symbols::block");
      Assert (Img (Block_Seven_Eighths) = B3 (16#E2#, 16#96#, 16#89#)
              and then Img (Block_Three_Quarters)
                = B3 (16#E2#, 16#96#, 16#8A#)
              and then Img (Block_Five_Eighths)
                = B3 (16#E2#, 16#96#, 16#8B#)
              and then Img (Block_Three_Eighths)
                = B3 (16#E2#, 16#96#, 16#8D#)
              and then Img (Block_One_Quarter)
                = B3 (16#E2#, 16#96#, 16#8E#),
              "reserved block glyph constants keep ratatui codepoints");
      Assert (Img (Line_Heavy_Double_Dashed.Horizontal)
              = B3 (16#E2#, 16#95#, 16#8D#)
              and then Img (Line_Light_Triple_Dashed.Horizontal)
                = B3 (16#E2#, 16#94#, 16#84#)
              and then Img (Line_Heavy_Triple_Dashed.Horizontal)
                = B3 (16#E2#, 16#94#, 16#85#)
              and then Img (Line_Light_Quadruple_Dashed.Horizontal)
                = B3 (16#E2#, 16#94#, 16#88#),
              "reserved dashed line sets keep ratatui codepoints");
   end Test_Border_Variants;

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
      Assert (Img (Bar_Half) = B3 (16#E2#, 16#96#, 16#84#),
              "half bar is lower half block U+2584");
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
