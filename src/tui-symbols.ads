--  Symbols: UTF-8 glyph helpers and common box, border, line, and bar
--  symbol sets (ratatui symbols module equivalents). Preelaborate pure
--  constants; no IO and no body.

package Tui.Symbols is

   pragma Preelaborate (Tui.Symbols);

   --  Glyph helpers and box, line, and bar symbol tables.

   --  UTF-8 encoding of Code_Point (valid range U+0000 .. U+10FFFF).
   --  Returns 1 to 4 bytes.
   --  @param Code_Point Unicode code point.
   --  @return UTF-8 encoded bytes.
   function UTF8 (Code_Point : Natural) return String is
     (if Code_Point <= 16#7F# then
        [1 => Character'Val (Code_Point)]
      elsif Code_Point <= 16#7FF# then
        [Character'Val (16#C0# + Code_Point / 64),
         Character'Val (16#80# + Code_Point mod 64)]
      elsif Code_Point <= 16#FFFF# then
        [Character'Val (16#E0# + Code_Point / 4096),
         Character'Val (16#80# + (Code_Point / 64) mod 64),
         Character'Val (16#80# + Code_Point mod 64)]
      else
        [Character'Val (16#F0# + Code_Point / 262144),
         Character'Val (16#80# + (Code_Point / 4096) mod 64),
         Character'Val (16#80# + (Code_Point / 64) mod 64),
         Character'Val (16#80# + Code_Point mod 64)]);

   --  One display cell glyph: up to 3 UTF-8 bytes, padded with spaces.
   --  @field Text UTF-8 bytes padded to three characters.
   --  @field Len Number of valid bytes (1 .. 3).
   type Glyph is record
      Text : String (1 .. 3) := [others => ' '];
      Len  : Natural range 1 .. 3 := 1;
   end record;

   --  Packs the UTF-8 bytes of S (1 to 3 bytes) into a cell glyph.
   --  @param S Encoded glyph bytes.
   --  @return Cell glyph.
   function Glyph_Of (S : String) return Glyph is
     ((Text => S & String'(1 .. 3 - S'Length => ' '),
       Len  => S'Length)) with
     Pre => S'Length in 1 .. 3;

   --  Valid bytes of G without padding.
   --  @param G Glyph to read.
   --  @return Glyph text.
   function Img (G : Glyph) return String is (G.Text (1 .. G.Len));

   --  Empty glyph: a single space byte.
   Empty_Glyph : constant Glyph := (Text => "   ", Len => 1);

   --  Glyphs for drawing a rectangular block border. Directional side
   --  fields mirror ratatui symbols::border::Set so asymmetric sets such
   --  as quadrants and custom sets are represented exactly.
   --  @field Top_Left Top-left corner glyph.
   --  @field Top_Right Top-right corner glyph.
   --  @field Bottom_Left Bottom-left corner glyph.
   --  @field Bottom_Right Bottom-right corner glyph.
   --  @field Vertical_Left Left vertical side glyph.
   --  @field Vertical_Right Right vertical side glyph.
   --  @field Horizontal_Top Top horizontal side glyph.
   --  @field Horizontal_Bottom Bottom horizontal side glyph.
   type Border_Set is record
      Top_Left          : Glyph;
      Top_Right         : Glyph;
      Bottom_Left       : Glyph;
      Bottom_Right      : Glyph;
      Vertical_Left     : Glyph;
      Vertical_Right    : Glyph;
      Horizontal_Top    : Glyph;
      Horizontal_Bottom : Glyph;
   end record;

   --  Plain light box-drawing border set.
   Border_Plain : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#98#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Horizontal_Top => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3),
      Horizontal_Bottom => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3));

   --  Rounded-corner box-drawing border set.
   Border_Rounded : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AD#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AE#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#B0#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AF#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Horizontal_Top => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3),
      Horizontal_Bottom => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3));

   --  Double-line box-drawing border set.
   Border_Double : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#94#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#97#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#9A#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#9D#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#91#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#91#)], Len => 3),
      Horizontal_Top => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#90#)], Len => 3),
      Horizontal_Bottom => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#90#)], Len => 3));

   --  Heavy box-drawing border set.
   Border_Thick : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#9B#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#83#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#83#)], Len => 3),
      Horizontal_Top => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#81#)], Len => 3),
      Horizontal_Bottom => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#81#)], Len => 3));

   --  Light double-dashed border set (plain corners, ╌ sides, ╎ verticals).
   Border_Light_Double_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8E#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8E#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8C#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8C#)], Len => 3));

   --  Heavy double-dashed border set (thick corners, ╍ sides, ╏ verticals).
   Border_Heavy_Double_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8F#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8F#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8D#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8D#)], Len => 3));

   --  Light triple-dashed border set (plain corners, ┄ sides, ┆ verticals).
   Border_Light_Triple_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#86#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#86#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#84#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#84#)], Len => 3));

   --  Heavy triple-dashed border set (thick corners, ┅ sides, ┇ verticals).
   Border_Heavy_Triple_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#87#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#87#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#85#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#85#)], Len => 3));

   --  Light quadruple-dashed border set (plain corners, ┈ sides, ┊ verticals).
   Border_Light_Quadruple_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8A#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8A#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#88#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#88#)], Len => 3));

   --  Heavy quadruple-dashed border set (thick corners, ┉ sides, ┋ verticals).
   Border_Heavy_Quadruple_Dashed : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8B#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8B#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#89#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#89#)], Len => 3));

   --  Quadrant border drawn on the inside of a half block (ratatui
   --  BorderType::QuadrantInside): ▗▄▖ corners, bottom half top/bottom.
   Border_Quadrant_Inside : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#97#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#96#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#9D#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#90#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8C#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#84#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3));

   --  Quadrant border drawn on the outside of a half block (ratatui
   --  BorderType::QuadrantOutside): ▛▀▜ corners, top half top, outer halves.
   Border_Quadrant_Outside : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#9B#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#9C#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#99#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#9F#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8C#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#90#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#84#)], Len => 3));

   --  Wide border using one-eighth blocks (ratatui ONE_EIGHTH_WIDE).
   Border_One_Eighth_Wide : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#81#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#81#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#94#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8F#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#95#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#81#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#94#)], Len => 3));

   --  Tall border using one-eighth blocks (ratatui ONE_EIGHTH_TALL).
   Border_One_Eighth_Tall : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#95#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8F#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#95#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8F#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#95#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#8F#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#94#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#81#)], Len => 3));

   --  Wide proportional quadrant border set (ratatui PROPORTIONAL_WIDE).
   Border_Proportional_Wide : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#84#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#84#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3));

   --  Tall proportional quadrant border set (ratatui PROPORTIONAL_TALL).
   Border_Proportional_Tall : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#80#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#84#)], Len => 3));

   --  Solid full-block border set (█ full block on every side).
   Border_Full : constant Border_Set :=
     (Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Horizontal_Top => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3),
      Horizontal_Bottom => (Text =>
         [Character'Val (16#E2#), Character'Val (16#96#),
          Character'Val (16#88#)], Len => 3));

   --  Empty blank border set: spaces keep the border geometry and style.
   Border_Empty : constant Border_Set :=
     (Top_Left => (Text => "   ", Len => 1),
      Top_Right => (Text => "   ", Len => 1),
      Bottom_Left => (Text => "   ", Len => 1),
      Bottom_Right => (Text => "   ", Len => 1),
      Vertical_Left => (Text => "   ", Len => 1),
      Vertical_Right => (Text => "   ", Len => 1),
      Horizontal_Top => (Text => "   ", Len => 1),
      Horizontal_Bottom => (Text => "   ", Len => 1));

   --  Glyphs for drawing straight lines and junctions.
   --  @field Horizontal Horizontal line glyph.
   --  @field Vertical Vertical line glyph.
   --  @field Top_Left Top-left corner glyph.
   --  @field Top_Right Top-right corner glyph.
   --  @field Bottom_Left Bottom-left corner glyph.
   --  @field Bottom_Right Bottom-right corner glyph.
   --  @field Vertical_Right Right-facing tee glyph.
   --  @field Vertical_Left Left-facing tee glyph.
   --  @field Horizontal_Down Down-facing tee glyph.
   --  @field Horizontal_Up Up-facing tee glyph.
   --  @field Cross Four-way crossing glyph.
   type Line_Set is record
      Horizontal      : Glyph;
      Vertical        : Glyph;
      Top_Left        : Glyph;
      Top_Right       : Glyph;
      Bottom_Left     : Glyph;
      Bottom_Right    : Glyph;
      Vertical_Right  : Glyph;
      Vertical_Left   : Glyph;
      Horizontal_Down : Glyph;
      Horizontal_Up   : Glyph;
      Cross           : Glyph;
   end record;

   --  Plain line-drawing set.
   Line_Normal : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3),
      Vertical => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#98#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#9C#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#A4#)], Len => 3),
      Horizontal_Down => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#AC#)], Len => 3),
      Horizontal_Up => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#B4#)], Len => 3),
      Cross => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#BC#)], Len => 3));

   --  Rounded-corner line-drawing set.
   Line_Rounded : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3),
      Vertical => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AD#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AE#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#B0#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AF#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#9C#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#A4#)], Len => 3),
      Horizontal_Down => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#AC#)], Len => 3),
      Horizontal_Up => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#B4#)], Len => 3),
      Cross => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#BC#)], Len => 3));

   --  Double-line drawing set.
   Line_Double : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#90#)], Len => 3),
      Vertical => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#91#)], Len => 3),
      Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#94#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#97#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#9A#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#9D#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#A0#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#A3#)], Len => 3),
      Horizontal_Down => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#A6#)], Len => 3),
      Horizontal_Up => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#A9#)], Len => 3),
      Cross => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#AC#)], Len => 3));

   --  Heavy line-drawing set.
   Line_Thick : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#81#)], Len => 3),
      Vertical => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#83#)], Len => 3),
      Top_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#9B#)], Len => 3),
      Vertical_Right => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#A3#)], Len => 3),
      Vertical_Left => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#AB#)], Len => 3),
      Horizontal_Down => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#B3#)], Len => 3),
      Horizontal_Up => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#BB#)], Len => 3),
      Cross => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#8B#)], Len => 3));

   --  Dashed line sets below (including heavy/triple/quadruple variants)
   --  are reserved public ratatui-parity surface even when widgets do not
   --  reference them; Test_Symbols covers every value.
   --  Light double-dashed line set: normal corners and junctions with
   --  ╌ horizontal and ╎ vertical segments.
   Line_Light_Double_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#8C#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8E#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9C#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A4#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AC#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B4#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BC#)], Len => 3));

   --  Heavy double-dashed line set: thick corners and junctions with
   --  ╍ horizontal and ╏ vertical segments.
   Line_Heavy_Double_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#8D#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8F#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A3#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AB#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B3#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BB#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8B#)], Len => 3));

   --  Light triple-dashed line set: normal corners and junctions with
   --  ┄ horizontal and ┆ vertical segments.
   Line_Light_Triple_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#84#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#86#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9C#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A4#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AC#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B4#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BC#)], Len => 3));

   --  Heavy triple-dashed line set: thick corners and junctions with
   --  ┅ horizontal and ┇ vertical segments.
   Line_Heavy_Triple_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#85#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#87#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A3#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AB#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B3#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BB#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8B#)], Len => 3));

   --  Light quadruple-dashed line set: normal corners and junctions with
   --  ┈ horizontal and ┊ vertical segments.
   Line_Light_Quadruple_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#88#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8A#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8C#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#90#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#94#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#98#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9C#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A4#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AC#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B4#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BC#)], Len => 3));

   --  Heavy quadruple-dashed line set: thick corners and junctions with
   --  ┉ horizontal and ┋ vertical segments.
   Line_Heavy_Quadruple_Dashed : constant Line_Set :=
     (Horizontal => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#89#)], Len => 3),
      Vertical => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8B#)], Len => 3),
      Top_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#8F#)], Len => 3),
      Top_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#93#)], Len => 3),
      Bottom_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#97#)], Len => 3),
      Bottom_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#9B#)], Len => 3),
      Vertical_Right => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#A3#)], Len => 3),
      Vertical_Left => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#AB#)], Len => 3),
      Horizontal_Down => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#B3#)], Len => 3),
      Horizontal_Up => (Text =>
         [Character'Val (16#E2#), Character'Val (16#94#),
          Character'Val (16#BB#)], Len => 3),
      Cross => (Text =>
         [Character'Val (16#E2#), Character'Val (16#95#),
          Character'Val (16#8B#)], Len => 3));

   --  Full block bar glyph.
   Bar_Full : constant Glyph :=
     (Text => [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#88#)], Len => 3);
   --  Empty bar glyph (space).
   Bar_Empty : constant Glyph := (Text => "   ", Len => 1);
   --  Half block bar glyph (lower half block, ratatui bar::HALF).
   Bar_Half : constant Glyph :=
     (Text => [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#84#)], Len => 3);

   --  Eighth-level bars: index 0 is empty, index 8 is full.
   type Bar_Array is array (0 .. 8) of Glyph;

   --  Nine-level bar glyph table.
   Bar_Eighth : constant Bar_Array :=
     [0 => (Text => "   ", Len => 1),
      1 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#81#)], Len => 3),
      2 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#82#)], Len => 3),
      3 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#83#)], Len => 3),
      4 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      5 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#85#)], Len => 3),
      6 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#86#)], Len => 3),
      7 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#87#)], Len => 3),
      8 => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3)];

   --  Named bar glyphs from full to empty.
   --  @field Full Full block glyph.
   --  @field Seven_Eighth Seven-eighths glyph.
   --  @field Three_Quarter Three-quarter glyph.
   --  @field Five_Eighth Five-eighths glyph.
   --  @field Half Half block glyph.
   --  @field Three_Eighth Three-eighths glyph.
   --  @field Quarter Quarter block glyph.
   --  @field Eighth One-eighth block glyph.
   --  @field Empty Empty bar glyph.
   type Bar_Set is record
      Full          : Glyph;
      Seven_Eighth  : Glyph;
      Three_Quarter : Glyph;
      Five_Eighth   : Glyph;
      Half          : Glyph;
      Three_Eighth  : Glyph;
      Quarter       : Glyph;
      Eighth        : Glyph;
      Empty         : Glyph;
   end record;

   --  Nine distinct bar levels.
   Bar_Nine_Levels : constant Bar_Set :=
     (Full => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Seven_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#87#)], Len => 3),
      Three_Quarter => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#86#)], Len => 3),
      Five_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#85#)], Len => 3),
      Half => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Three_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#83#)], Len => 3),
      Quarter => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#82#)], Len => 3),
      Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#81#)], Len => 3),
      Empty => (Text => "   ", Len => 1));

   --  Three bar levels matching ratatui bar::THREE_LEVELS: full and
   --  seven-eighths slots use full block, quarter slots use lower half,
   --  one-eighth and empty slots are blank.
   Bar_Three_Levels : constant Bar_Set :=
     (Full => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Seven_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Three_Quarter => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Five_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Half => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Three_Eighth => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Quarter => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#84#)], Len => 3),
      Eighth => (Text => "   ", Len => 1),
      Empty => (Text => "   ", Len => 1));

   --  Named block glyphs from full to one-eighth left block, matching
   --  ratatui symbols::block constants. All named block constants,
   --  including those not referenced by widgets, are reserved public
   --  parity surface and covered by Test_Symbols.
   Block_Full : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#88#)], Len => 3);
   --  Seven-eighths left block glyph.
   Block_Seven_Eighths : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#89#)], Len => 3);
   --  Three-quarters left block glyph.
   Block_Three_Quarters : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8A#)], Len => 3);
   --  Five-eighths left block glyph.
   Block_Five_Eighths : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8B#)], Len => 3);
   --  Left half block glyph.
   Block_Half : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8C#)], Len => 3);
   --  Three-eighths left block glyph.
   Block_Three_Eighths : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8D#)], Len => 3);
   --  One-quarter left block glyph.
   Block_One_Quarter : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8E#)], Len => 3);
   --  One-eighth left block glyph.
   Block_One_Eighth : constant Glyph := (Text =>
      [Character'Val (16#E2#), Character'Val (16#96#),
       Character'Val (16#8F#)], Len => 3);

   --  Glyphs for a scrollbar: track, thumb, begin and end arrows. Matches
   --  ratatui symbols::scrollbar::Set.
   --  @field Track Track glyph drawn between thumb and ends.
   --  @field Thumb Thumb glyph drawn for the current viewport.
   --  @field Begin_Symbol Begin arrow glyph (top or left end).
   --  @field End_Symbol End arrow glyph (bottom or right end).
   type Scrollbar_Set is record
      Track        : Glyph;
      Thumb        : Glyph;
      Begin_Symbol : Glyph;
      End_Symbol   : Glyph;
   end record;

   --  Single-line vertical scrollbar set (ratatui VERTICAL): track │,
   --  thumb █, begin ↑, end ↓.
   Scrollbar_Vertical : constant Scrollbar_Set :=
     (Track => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#82#)], Len => 3),
      Thumb => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Begin_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#86#),
         Character'Val (16#91#)], Len => 3),
      End_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#86#),
         Character'Val (16#93#)], Len => 3));

   --  Single-line horizontal scrollbar set (ratatui HORIZONTAL): track ─,
   --  thumb █, begin ←, end →.
   Scrollbar_Horizontal : constant Scrollbar_Set :=
     (Track => (Text =>
        [Character'Val (16#E2#), Character'Val (16#94#),
         Character'Val (16#80#)], Len => 3),
      Thumb => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Begin_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#86#),
         Character'Val (16#90#)], Len => 3),
      End_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#86#),
         Character'Val (16#92#)], Len => 3));

   --  Double-line vertical scrollbar set (ratatui DOUBLE_VERTICAL): track ║,
   --  thumb █, begin ▲, end ▼.
   Scrollbar_Double_Vertical : constant Scrollbar_Set :=
     (Track => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#91#)], Len => 3),
      Thumb => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Begin_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#B2#)], Len => 3),
      End_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#BC#)], Len => 3));

   --  Double-line horizontal scrollbar set (ratatui DOUBLE_HORIZONTAL):
   --  track ═, thumb █, begin ◄, end ►.
   Scrollbar_Double_Horizontal : constant Scrollbar_Set :=
     (Track => (Text =>
        [Character'Val (16#E2#), Character'Val (16#95#),
         Character'Val (16#90#)], Len => 3),
      Thumb => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#88#)], Len => 3),
      Begin_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#97#),
         Character'Val (16#84#)], Len => 3),
      End_Symbol => (Text =>
        [Character'Val (16#E2#), Character'Val (16#96#),
         Character'Val (16#BA#)], Len => 3));

end Tui.Symbols;
