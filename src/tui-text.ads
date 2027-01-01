--  Text: styled spans, lines, and multi-line text. User-facing strings are
--  unbounded; only buffer cells are bounded. Width is Unicode display width
--  (see Tui.Unicode): wide glyphs count 2 and combining marks count 0.
--  Style layering is Text, then Line, then Span; Patch_Style and
--  Reset_Style update the style field of the value they are called on.

with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with Tui.Style;

package Tui.Text is

   type Alignment is (Left, Center, Right);

   type Span is record
      Content : Ada.Strings.Unbounded.Unbounded_String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   package Span_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Span);

   type Line is record
      Spans : Span_Vectors.Vector;
      Align : Alignment := Left;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   package Line_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Line);

   type Text is record
      Lines : Line_Vectors.Vector;
      Align : Alignment := Left;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   Empty_Text : constant Text :=
     (Lines => Line_Vectors.Empty_Vector,
      Align => Left,
      Style => Tui.Style.Default_Style);

   function To_Span
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Span;

   function To_Line
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Align : Alignment := Left) return Line;

   --  Splits S on LF; a trailing LF does not produce an extra empty line.
   function To_Text (S : String; Align : Alignment := Left) return Text;

   function Is_Empty (L : Line) return Boolean;

   --  Display width of a span, sum of span widths for a line, and maximum
   --  line width for a multi-line text. Non-ASCII cells use display width.
   function Width (S : Span) return Natural;
   function Width (L : Line) return Natural;
   function Width (T : Text) return Natural;

   function Display_Width (S : Span) return Natural;
   function Display_Width (L : Line) return Natural;
   function Display_Width (T : Text) return Natural;

   --  Number of lines in T.
   function Height (T : Text) return Natural;

   --  Appends S to L / L to T.
   procedure Push_Span (L : in out Line; S : Span);
   procedure Push_Line (T : in out Text; L : Line);

   --  Patches Style into the style field (set fields win, modifiers OR).
   function Patch_Style
     (S     : Span;
      Style : Tui.Style.Style) return Span;
   function Patch_Style
     (L     : Line;
      Style : Tui.Style.Style) return Line;
   function Patch_Style
     (T     : Text;
      Style : Tui.Style.Style) return Text;

   --  Clears the style field to Default_Style (content untouched).
   function Reset_Style (S : Span) return Span;
   function Reset_Style (L : Line) return Line;
   function Reset_Style (T : Text) return Text;

end Tui.Text;
