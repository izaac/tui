--  Text: styled spans, lines, and multi-line text. User-facing strings are
--  unbounded; only buffer cells are bounded. Width is Unicode display width
--  (see Tui.Unicode): wide glyphs count 2 and combining marks count 0.
--  Style layering is Text, then Line, then Span; Patch_Style and
--  Reset_Style update the style field of the value they are called on.

with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with Tui.Style;

package Tui.Text is

   --  Horizontal alignment of a line or block of text.
   --  @enum Left Align at the left edge.
   --  @enum Center Center within the available width.
   --  @enum Right Align at the right edge.
   type Alignment is (Left, Center, Right);

   --  Contiguous run of text sharing one style.
   --  @field Content Unlimited text characters.
   --  @field Style Style applied to the span.
   type Span is record
      Content : Ada.Strings.Unbounded.Unbounded_String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Growable vector of spans.
   package Span_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Span);

   --  One row of styled spans with line-level alignment and style.
   --  @field Spans Spans laid out left to right.
   --  @field Align Line alignment used when the parent does not override.
   --  @field Style Line style layered between text and span styles.
   type Line is record
      Spans : Span_Vectors.Vector;
      Align : Alignment := Left;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Growable vector of lines.
   package Line_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Line);

   --  Multi-line text with default alignment and style.
   --  @field Lines Lines in display order.
   --  @field Align Default alignment for lines.
   --  @field Style Text style layered under line and span styles.
   type Text is record
      Lines : Line_Vectors.Vector;
      Align : Alignment := Left;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Empty multi-line text: no lines, left aligned, default style.
   Empty_Text : constant Text :=
     (Lines => Line_Vectors.Empty_Vector,
      Align => Left,
      Style => Tui.Style.Default_Style);

   --  Span holding S with Style.
   --  @param S Text content.
   --  @param Style Span style.
   --  @return New span.
   function To_Span
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Span;

   --  Single line holding S as one span.
   --  @param S Line text.
   --  @param Style Span style.
   --  @param Align Line alignment.
   --  @return New line with one span.
   function To_Line
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Align : Alignment := Left) return Line;

   --  Splits S on LF; a trailing LF does not produce an extra empty line.
   --  @param S Text to split.
   --  @param Align Alignment applied to text and every line.
   --  @return Multi-line text.
   function To_Text (S : String; Align : Alignment := Left) return Text;

   --  True when L has zero display width.
   --  @param L Line to test.
   --  @return True when Width (L) is zero.
   function Is_Empty (L : Line) return Boolean;

   --  Display width of a span, sum of span widths for a line, and maximum
   --  line width for a multi-line text. Non-ASCII cells use display width.
   --  @param S Span to measure.
   --  @return Display width of S.
   function Width (S : Span) return Natural;

   --  Display width of a line.
   --  @param L Line to measure.
   --  @return Sum of span widths in L.
   function Width (L : Line) return Natural;

   --  Maximum display width of a multi-line text.
   --  @param T Text to measure.
   --  @return Maximum line width in T.
   function Width (T : Text) return Natural;

   --  Alias of Width for a span. Retained public compatibility helper
   --  (covered by Test_Text in addition to Widget use).
   --  @param S Span to measure.
   --  @return Display width of S.
   function Display_Width (S : Span) return Natural;

   --  Alias of Width for a line.
   --  @param L Line to measure.
   --  @return Sum of span widths in L.
   function Display_Width (L : Line) return Natural;

   --  Alias of Width for multi-line text.
   --  @param T Text to measure.
   --  @return Maximum line width in T.
   function Display_Width (T : Text) return Natural;

   --  Number of lines in T.
   --  @param T Text to measure.
   --  @return Count of lines.
   function Height (T : Text) return Natural;

   --  Appends S to L / L to T.
   --  @param L Line to append to.
   --  @param S Span to append.
   procedure Push_Span (L : in out Line; S : Span);

   --  Appends L to T.
   --  @param T Text to append to.
   --  @param L Line to append.
   procedure Push_Line (T : in out Text; L : Line);

   --  Patches Style into the style field (set fields win, modifiers OR).
   --  @param S Span to restyle.
   --  @param Style Style fields to patch in.
   --  @return Restyled copy of S.
   function Patch_Style
     (S     : Span;
      Style : Tui.Style.Style) return Span;

   --  Patches Style into the line style field.
   --  @param L Line to restyle.
   --  @param Style Style fields to patch in.
   --  @return Restyled copy of L.
   function Patch_Style
     (L     : Line;
      Style : Tui.Style.Style) return Line;

   --  Patches Style into the text style field.
   --  @param T Text to restyle.
   --  @param Style Style fields to patch in.
   --  @return Restyled copy of T.
   function Patch_Style
     (T     : Text;
      Style : Tui.Style.Style) return Text;

   --  Clears the style field to Default_Style (content untouched).
   --  @param S Span to reset.
   --  @return Copy of S with default style.
   function Reset_Style (S : Span) return Span;

   --  Resets the line style field to Default_Style.
   --  @param L Line to reset.
   --  @return Copy of L with default style.
   function Reset_Style (L : Line) return Line;

   --  Resets the text style field to Default_Style.
   --  @param T Text to reset.
   --  @return Copy of T with default style.
   function Reset_Style (T : Text) return Text;

end Tui.Text;
