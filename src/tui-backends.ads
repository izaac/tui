--  Backends: the output abstraction. Terminal owns one Backend'Class and
--  drives it; ANSI is the M1 implementation. Clear_Type mirrors ratatui
--  ClearType and maps to DEC erase sequences; cursor get is tracked state,
--  not a blocking DSR query.

with Tui.Buffer;
with Tui.Geometry;

package Tui.Backends is

   type Backend is interface;

   --  Region clears, matching ratatui ClearType. All_Screen maps to
   --  ratatui All (Ada reserves "all"), After_Cursor -> ESC[0J,
   --  Before_Cursor -> ESC[1J, Current_Line -> ESC[2K and
   --  Until_New_Line -> ESC[0K; All_Screen -> ESC[2J.
   type Clear_Type is
     (All_Screen, After_Cursor, Before_Cursor, Current_Line,
      Until_New_Line);

   type Cursor_Position is record
      X : Tui.Geometry.Coordinate := 0;
      Y : Tui.Geometry.Coordinate := 0;
   end record;

   procedure Size
     (B : in out Backend;
      R : out Tui.Geometry.Rect) is abstract;

   procedure Draw
     (B       : in out Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector) is abstract;

   procedure Flush (B : in out Backend) is abstract;

   procedure Clear (B : in out Backend) is abstract;

   procedure Clear_Region
     (B    : in out Backend;
      Kind : Clear_Type) is abstract;

   procedure Enter_Alternate_Screen (B : in out Backend) is abstract;

   procedure Leave_Alternate_Screen (B : in out Backend) is abstract;

   procedure Hide_Cursor (B : in out Backend) is abstract;

   procedure Show_Cursor (B : in out Backend) is abstract;

   --  Absolute 0-based cursor positioning. Get returns the position last
   --  set or cleared through the backend (tracked, never a terminal query).
   procedure Set_Cursor_Position
     (B : in out Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate) is abstract;

   procedure Get_Cursor_Position
     (B : in out Backend;
      P : out Cursor_Position) is abstract;

   type Backend_Access is access all Backend'Class;

end Tui.Backends;
