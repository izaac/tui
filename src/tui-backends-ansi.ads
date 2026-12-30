--  ANSI backend: escape-sequence output over Ada.Text_IO.Standard_Output.
--  Style_To_SGR, CUP and Move_To are pure and headless-testable.

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;

package Tui.Backends.ANSI is

   type ANSI_Backend is new Backend with null record;

   overriding procedure Size
     (B : in out ANSI_Backend;
      R : out Tui.Geometry.Rect);

   overriding procedure Draw
     (B       : in out ANSI_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector);

   overriding procedure Flush (B : in out ANSI_Backend);

   overriding procedure Clear (B : in out ANSI_Backend);

   overriding procedure Enter_Alternate_Screen
     (B : in out ANSI_Backend);

   overriding procedure Leave_Alternate_Screen
     (B : in out ANSI_Backend);

   overriding procedure Hide_Cursor (B : in out ANSI_Backend);

   overriding procedure Show_Cursor (B : in out ANSI_Backend);

   --  Full SGR sequence for S. Unset fields emit nothing; an explicit
   --  Reset emits the channel reset (39 fg, 49 bg, 59 underline). A style
   --  with nothing set returns the empty string (Draw emits the reset).
   --  Parameter order is modifiers (in Modifier declaration order), then
   --  fg, bg, underline.
   function Style_To_SGR (S : Tui.Style.Style) return String;

   --  1-based cursor positioning: ESC[<Row>;<Col>H.
   function CUP (Row, Col : Positive) return String;

   --  0-based buffer coordinates converted to CUP.
   function Move_To
     (X, Y : Tui.Geometry.Coordinate) return String;

end Tui.Backends.ANSI;