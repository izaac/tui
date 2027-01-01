--  ANSI backend: escape-sequence output over Ada.Text_IO.Standard_Output.
--  Style_To_SGR, CUP, Move_To and Clear_Region_Sequence are pure and
--  headless-testable. Cursor position is tracked in the backend record,
--  not queried from the terminal (DSR would block on input).

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;

package Tui.Backends.ANSI is

   --  ANSI escape-sequence backend writing to standard output.
   --  @field Tracked_Cursor Last cursor position set through the backend.
   type ANSI_Backend is new Backend with record
      Tracked_Cursor : Cursor_Position;
   end record;

   --  Queries the terminal window size.
   --  @param B Backend instance.
   --  @param R Receives the window rectangle.
   overriding procedure Size
     (B : in out ANSI_Backend;
      R : out Tui.Geometry.Rect);

   --  Writes changed cells using SGR and cursor moves.
   --  @param B Backend instance.
   --  @param Changes Cells to redraw.
   overriding procedure Draw
     (B       : in out ANSI_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector);

   --  Flushes standard output.
   --  @param B Backend instance.
   overriding procedure Flush (B : in out ANSI_Backend);

   --  Clears the whole screen and resets tracked cursor.
   --  @param B Backend instance.
   overriding procedure Clear (B : in out ANSI_Backend);

   --  Emits the DEC erase sequence for Kind.
   --  @param B Backend instance.
   --  @param Kind Region to clear.
   overriding procedure Clear_Region
     (B    : in out ANSI_Backend;
      Kind : Clear_Type);

   --  Enters the alternate screen.
   --  @param B Backend instance.
   overriding procedure Enter_Alternate_Screen
     (B : in out ANSI_Backend);

   --  Leaves the alternate screen.
   --  @param B Backend instance.
   overriding procedure Leave_Alternate_Screen
     (B : in out ANSI_Backend);

   --  Hides the cursor.
   --  @param B Backend instance.
   overriding procedure Hide_Cursor (B : in out ANSI_Backend);

   --  Shows the cursor.
   --  @param B Backend instance.
   overriding procedure Show_Cursor (B : in out ANSI_Backend);

   --  Moves the cursor and records the tracked position.
   --  @param B Backend instance.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   overriding procedure Set_Cursor_Position
     (B : in out ANSI_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);

   --  Reads the tracked cursor position.
   --  @param B Backend instance.
   --  @param P Receives the tracked position.
   overriding procedure Get_Cursor_Position
     (B : in out ANSI_Backend;
      P : out Cursor_Position);

   --  Full SGR sequence for S. Unset fields emit nothing; an explicit
   --  Reset emits the channel reset (39 fg, 49 bg, 59 underline). A style
   --  with nothing set returns the empty string (Draw emits the reset).
   --  Parameter order is modifiers (in Modifier declaration order), then
   --  fg, bg, underline.
   --  @param S Style to encode.
   --  @return SGR escape sequence or empty string.
   function Style_To_SGR (S : Tui.Style.Style) return String;

   --  1-based cursor positioning: ESC[<Row>;<Col>H.
   --  @param Row Row number (1-based).
   --  @param Col Column number (1-based).
   --  @return CUP escape sequence.
   function CUP (Row, Col : Positive) return String;

   --  0-based buffer coordinates converted to CUP.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   --  @return CUP escape sequence.
   function Move_To
     (X, Y : Tui.Geometry.Coordinate) return String;

   --  DEC erase sequence for a Clear_Type region.
   --  @param Kind Region to clear.
   --  @return Erase escape sequence.
   function Clear_Region_Sequence (Kind : Clear_Type) return String;

end Tui.Backends.ANSI;
