--  Text: styled spans, lines, and multi-line text. User-facing strings are
--  unbounded; only buffer cells are bounded. M1 measures width in characters
--  (ASCII assumption); display width for wide/combining characters is M4.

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
   end record;

   package Line_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Line);

   type Text is record
      Lines : Line_Vectors.Vector;
      Align : Alignment := Left;
   end record;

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

   --  Sum of span content lengths (character count, see M4 note above).
   function Width (L : Line) return Natural;

end Tui.Text;