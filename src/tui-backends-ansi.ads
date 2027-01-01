--  ANSI backend: escape-sequence output over Ada.Text_IO.Standard_Output.
--  Style_To_SGR, CUP, Move_To and Clear_Region_Sequence are pure and
--  headless-testable. Cursor position is tracked in the backend record,
--  not queried from the terminal (DSR would block on input).

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;

package Tui.Backends.ANSI is

   type ANSI_Backend is new Backend with record
      Tracked_Cursor : Cursor_Position;
   end record;

   overriding procedure Size
     (B : in out ANSI_Backend;
      R : out Tui.Geometry.Rect);

   overriding procedure Draw
     (B       : in out ANSI_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector);

   overriding procedure Flush (B : in out ANSI_Backend);

   overriding procedure Clear (B : in out ANSI_Backend);

   overriding procedure Clear_Region
     (B    : in out ANSI_Backend;
      Kind : Clear_Type);

   overriding procedure Enter_Alternate_Screen
     (B : in out ANSI_Backend);

   overriding procedure Leave_Alternate_Screen
     (B : in out ANSI_Backend);

   overriding procedure Hide_Cursor (B : in out ANSI_Backend);

   overriding procedure Show_Cursor (B : in out ANSI_Backend);

   overriding procedure Set_Cursor_Position
     (B : in out ANSI_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);

   overriding procedure Get_Cursor_Position
     (B : in out ANSI_Backend;
      P : out Cursor_Position);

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

   --  DEC erase sequence for a Clear_Type region.
   function Clear_Region_Sequence (Kind : Clear_Type) return String;

end Tui.Backends.ANSI;
