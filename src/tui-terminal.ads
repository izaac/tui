--  Terminal: double-buffered immediate-mode driver with RAII lifecycle.
--  Create enters raw mode + alternate screen and hides the cursor; Finalize
--  restores everything and MUST NOT propagate exceptions. Abnormal process
--  death (SIGKILL) cannot be covered; document that. Draw renders into the
--  current buffer, diffs against the previous frame, and emits only changes.

with Ada.Finalization;
with Tui.Backends;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Posix.Termios;

package Tui.Terminal is

   type Terminal is new Ada.Finalization.Limited_Controlled with private;

   --  A render target handed to the Draw callback. The buffer discriminant
   --  is the terminal's current frame buffer; do not store it past the call.
   type Frame (B : access Tui.Buffer.Buffer) is tagged limited null record;

   function Area (F : Frame) return Tui.Geometry.Rect;

   --  The only entry point. Default-initialized terminals have no backend
   --  and Finalize tolerates that.
   function Create (B : Tui.Backends.Backend_Access) return Terminal;

   function Size (T : Terminal) return Tui.Geometry.Rect;

   procedure Draw
     (T      : in out Terminal;
      Render : access procedure (F : in out Frame));

private

   type Terminal is new Ada.Finalization.Limited_Controlled with record
      Backend         : Tui.Backends.Backend_Access := null;
      Current         : aliased Tui.Buffer.Buffer;
      Previous        : aliased Tui.Buffer.Buffer;
      Saved           : Tui.Posix.Termios.Saved_State;
      Raw_Mode_Active : Boolean := False;
   end record;

   overriding procedure Finalize (T : in out Terminal);

end Tui.Terminal;