--  Backends: the output abstraction. Terminal owns one Backend'Class and
--  drives it; ANSI is the M1 implementation. Clear_Type mirrors ratatui
--  ClearType and maps to DEC erase sequences; cursor get is tracked state,
--  not a blocking DSR query.

with Tui.Buffer;
with Tui.Geometry;

package Tui.Backends is

   --  Output backend interface driving a terminal or memory surface.
   type Backend is interface;

   --  Region clears, matching ratatui ClearType. All_Screen maps to
   --  ratatui All (Ada reserves "all"), After_Cursor -> ESC[0J,
   --  Before_Cursor -> ESC[1J, Current_Line -> ESC[2K and
   --  Until_New_Line -> ESC[0K; All_Screen -> ESC[2J.
   --  @enum All_Screen Clear the whole screen.
   --  @enum After_Cursor Clear from the cursor to the end.
   --  @enum Before_Cursor Clear from the start to the cursor.
   --  @enum Current_Line Clear the current line.
   --  @enum Until_New_Line Clear from cursor to end of line.
   type Clear_Type is
     (All_Screen, After_Cursor, Before_Cursor, Current_Line,
      Until_New_Line);

   --  Zero-based cursor position.
   --  @field X Column coordinate.
   --  @field Y Row coordinate.
   type Cursor_Position is record
      X : Tui.Geometry.Coordinate := 0;
      Y : Tui.Geometry.Coordinate := 0;
   end record;

   --  Queries the output surface size.
   --  @param B Backend instance.
   --  @param R Receives the current rectangle.
   procedure Size
     (B : in out Backend;
      R : out Tui.Geometry.Rect) is abstract;

   --  Emits changed cells to the output surface.
   --  @param B Backend instance.
   --  @param Changes Cells to redraw.
   procedure Draw
     (B       : in out Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector) is abstract;

   --  Flushes buffered output to the terminal.
   --  @param B Backend instance.
   procedure Flush (B : in out Backend) is abstract;

   --  Clears the output surface.
   --  @param B Backend instance.
   procedure Clear (B : in out Backend) is abstract;

   --  Clears a region of the output surface.
   --  @param B Backend instance.
   --  @param Kind Region to clear.
   procedure Clear_Region
     (B    : in out Backend;
      Kind : Clear_Type) is abstract;

   --  Enters the terminal alternate screen.
   --  @param B Backend instance.
   procedure Enter_Alternate_Screen (B : in out Backend) is abstract;

   --  Leaves the terminal alternate screen.
   --  @param B Backend instance.
   procedure Leave_Alternate_Screen (B : in out Backend) is abstract;

   --  Hides the terminal cursor.
   --  @param B Backend instance.
   procedure Hide_Cursor (B : in out Backend) is abstract;

   --  Shows the terminal cursor.
   --  @param B Backend instance.
   procedure Show_Cursor (B : in out Backend) is abstract;

   --  Absolute 0-based cursor positioning. Get returns the position last
   --  set or cleared through the backend (tracked, never a terminal query).
   --  @param B Backend instance.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   procedure Set_Cursor_Position
     (B : in out Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate) is abstract;

   --  Reports the tracked cursor position.
   --  @param B Backend instance.
   --  @param P Receives the tracked position.
   procedure Get_Cursor_Position
     (B : in out Backend;
      P : out Cursor_Position) is abstract;

   --  Access to a backend instance.
   type Backend_Access is access all Backend'Class;

end Tui.Backends;
