--  Wrap: pure word and width wrapping for Tui.Text lines.
--  Wrapping uses Unicode display width. Words break at spaces when one fits
--  on the next line; a word longer than the width is split at display-width
--  boundaries without splitting a wide glyph or a base/combining cluster.
--  Trim drops leading whitespace at every output line start and trailing
--  whitespace at line ends, and collapses a space run at a wrap point into
--  the break. No_Trim preserves every space; spaces fill the line and a run
--  that overflows continues at the start of the next line. Span styles and
--  line style/alignment are preserved on every wrapped line.

with Tui.Text;

package Tui.Wrap is

   --  Wrapping mode for lines that exceed the target width.
   --  @enum None Do not wrap; return the line unchanged.
   --  @enum Trim Drop leading and trailing spaces around wrap points.
   --  @enum No_Trim Preserve every space.
   type Wrap_Mode is (None, Trim, No_Trim);

   --  Wraps one line to at most Max_Width display cells. Always returns at
   --  least one line (an empty line for empty input or Max_Width = 0). With
   --  None the line is returned unchanged as one element. A glyph wider than
   --  Max_Width is placed alone on its own line rather than split.
   --  @param L Line to wrap.
   --  @param Max_Width Maximum display width per output line.
   --  @param Mode Wrapping mode controlling whitespace handling.
   --  @return Vector of wrapped lines.
   function Wrap_Line
     (L         : Tui.Text.Line;
      Max_Width : Natural;
      Mode      : Wrap_Mode := Trim) return Tui.Text.Line_Vectors.Vector;

   --  Wraps every line of T and concatenates the results, preserving Text
   --  style and alignment on each output line.
   --  @param T Text to wrap.
   --  @param Max_Width Maximum display width per output line.
   --  @param Mode Wrapping mode controlling whitespace handling.
   --  @return Wrapped text.
   function Wrap_Text
     (T         : Tui.Text.Text;
      Max_Width : Natural;
      Mode      : Wrap_Mode := Trim) return Tui.Text.Text;

end Tui.Wrap;
