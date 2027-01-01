--  Terminal: double-buffered immediate-mode driver with RAII lifecycle.
--  Create enters raw mode + alternate screen and hides the cursor; Finalize
--  restores everything and MUST NOT propagate exceptions. Abnormal process
--  death (SIGKILL) cannot be covered; document that. Draw checks the backend
--  size first (autoresize), renders into the current buffer, diffs against
--  the previous frame, and emits only changes. Cursor position is applied
--  after flush: shown at the requested cell or hidden when unset.

with Ada.Finalization;
with Tui.Backends;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Posix.Termios;

package Tui.Terminal is

   type Terminal is new Ada.Finalization.Limited_Controlled with private;

   --  One frame's cursor request. Frame.Set_Cursor_Position fills this;
   --  Terminal.Set_Cursor_Position owns the persistent request.
   type Cursor_Request is record
      X   : Tui.Geometry.Coordinate := 0;
      Y   : Tui.Geometry.Coordinate := 0;
      Set : Boolean := False;
   end record;

   --  A render target handed to the Draw callback. The buffer discriminant
   --  is the terminal's current frame buffer; do not store it past the call.
   type Frame (B : access Tui.Buffer.Buffer) is tagged limited record
      Cursor : Cursor_Request := (X => 0, Y => 0, Set => False);
   end record;

   function Area (F : Frame) return Tui.Geometry.Rect;

   --  Requests a cursor position for this frame, clamped to Area (F).
   --  A frame request overrides Terminal.Set_Cursor_Position for that Draw
   --  and does not persist to later frames.
   procedure Set_Cursor_Position
     (F : in out Frame;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);

   --  The only constructor. Default-initialized terminals have no backend
   --  and Finalize tolerates that. Raw_Mode False skips POSIX raw mode for
   --  headless tests and in-memory backends; alternate screen and cursor
   --  hide still go through the backend.
   function Create
     (B        : Tui.Backends.Backend_Access;
      Raw_Mode : Boolean := True) return Terminal;

   function Size (T : Terminal) return Tui.Geometry.Rect;

   procedure Draw
     (T      : in out Terminal;
      Render : access procedure (F : in out Frame));

   --  Queries Backend.Size and, when it differs from the current buffer
   --  area, resizes both buffers, clears the backend and resets the cursor
   --  request. Draw calls this before every frame.
   procedure Resize (T : in out Terminal);

   --  Clears the backend and resets both buffers to blank cells and clears
   --  the cursor request. The buffers keep their current area.
   procedure Clear (T : in out Terminal);

   --  Stores a persistent cursor request, clamped to the current area. An
   --  empty area clears the request. Applied by Draw after Flush.
   procedure Set_Cursor_Position
     (T : in out Terminal;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);

   procedure Clear_Cursor_Position (T : in out Terminal);

   function Cursor_Position (T : Terminal)
     return Tui.Backends.Cursor_Position;

   function Cursor_Position_Set (T : Terminal) return Boolean;

private

   type Terminal is new Ada.Finalization.Limited_Controlled with record
      Backend         : Tui.Backends.Backend_Access := null;
      Current         : aliased Tui.Buffer.Buffer;
      Previous        : aliased Tui.Buffer.Buffer;
      Saved           : Tui.Posix.Termios.Saved_State;
      Raw_Mode_Active : Boolean := False;
      Cursor_X        : Tui.Geometry.Coordinate := 0;
      Cursor_Y        : Tui.Geometry.Coordinate := 0;
      Cursor_Set      : Boolean := False;
   end record;

   overriding procedure Finalize (T : in out Terminal);

end Tui.Terminal;
