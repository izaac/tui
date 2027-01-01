--  Shared helpers for the AFL++ harnesses: bounded raw stdin input,
--  byte-derived styles, and styled text construction. No heap growth
--  loops and no terminal IO.

with Tui.Style;
with Tui.Text;

package Fuzz_Support is

   Max_Input : constant := 65_536;

   --  Reads at most Max_Input raw bytes from stdin, ignoring EOF and
   --  discarding anything past the cap.
   function Read_Stdin return String;

   --  Byte at Index (wrapping over S); Default when S is empty.
   function Byte_At
     (S       : String;
      Index   : Natural;
      Default : Natural := 0) return Natural;

   --  Length bytes starting at Start in S, wrapping cyclically.
   function Cyclic
     (S      : String;
      Start  : Natural;
      Length : Natural) return String;

   --  Deterministic style derived from one byte: fg/bg/underline color
   --  variants plus a subset of modifiers.
   function Style_From_Byte (B : Character) return Tui.Style.Style;

   --  Builds a line with 4-byte spans whose styles alternate by the
   --  first byte of each span.
   function Styled_Line
     (S     : String;
      Seed  : Natural;
      Align : Tui.Text.Alignment)
      return Tui.Text.Line;

   --  To_Text followed by per-line styled spans.
   function Styled_Text
     (S     : String;
      Align : Tui.Text.Alignment;
      Seed  : Natural) return Tui.Text.Text;

end Fuzz_Support;
