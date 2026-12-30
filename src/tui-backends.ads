--  Backends: the output abstraction. Terminal owns one Backend'Class and
--  drives it; ANSI is the M1 implementation. Cursor positioning ops beyond
--  hide/show arrive with widgets that need them (M2+).

with Tui.Buffer;
with Tui.Geometry;

package Tui.Backends is

   type Backend is interface;

   procedure Size
     (B : in out Backend;
      R : out Tui.Geometry.Rect) is abstract;

   procedure Draw
     (B       : in out Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector) is abstract;

   procedure Flush (B : in out Backend) is abstract;

   procedure Clear (B : in out Backend) is abstract;

   procedure Enter_Alternate_Screen (B : in out Backend) is abstract;

   procedure Leave_Alternate_Screen (B : in out Backend) is abstract;

   procedure Hide_Cursor (B : in out Backend) is abstract;

   procedure Show_Cursor (B : in out Backend) is abstract;

   type Backend_Access is access all Backend'Class;

end Tui.Backends;