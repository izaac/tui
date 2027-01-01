--  Unicode: UTF-8 decoding and terminal display width.
--  Malformed bytes decode as a single byte of width 1. Combining marks,
--  zero-width joiners, variation selectors and zero-width spaces have width
--  0; East Asian wide/fullwidth ranges and common emoji blocks have width 2;
--  everything else has width 1. Compact range table, no heap.

package Tui.Unicode is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Unicode);

   --  UTF-8 length, decode, and display-width helpers.

   --  Bytes used by the UTF-8 sequence starting at S (I). A malformed lead
   --  byte or truncated sequence counts as one byte.
   --  @param S Source string.
   --  @param I Index of the sequence lead byte.
   --  @return Sequence length in bytes (1 .. 4).
   function UTF8_Length
     (S : String;
      I : Positive) return Natural with
      Pre  => I in S'Range,
      Post => UTF8_Length'Result in 1 .. 4;

   --  Code point decoded at S (I). Invalid sequences yield the raw byte
   --  value so callers can preserve malformed input without losing bytes.
   --  @param S Source string.
   --  @param I Index of the sequence lead byte.
   --  @return Decoded code point or raw byte value.
   function Decode_At
     (S : String;
      I : Positive) return Natural with
      Pre => I in S'Range;

   --  Terminal cell width of a code point: 0, 1 or 2.
   --  @param Code Unicode code point.
   --  @return Cell width (0, 1, or 2).
   function Code_Point_Width (Code : Natural) return Natural with
      Post => Code_Point_Width'Result <= 2;

   --  Sum of code point widths in S. Malformed bytes count as width 1.
   --  The length bound keeps the sum inside Natural for SPARK overflow
   --  freedom; all practical strings are far below it.
   --  @param S String to measure.
   --  @return Total terminal display width.
   function Display_Width (S : String) return Natural with
      Pre => S'Length <= Natural'Last / 2;

   --  Width of the first code point in S (0 for an empty string). A base
   --  followed by combining marks has the base width because marks add 0.
   --  @param S String whose first glyph is measured.
   --  @return Display width of the first glyph.
   function Glyph_Width (S : String) return Natural;

end Tui.Unicode;
