--  Posix terminal control: raw mode, window size, byte input.
--  THIS SPEC IS PER-OS: identical public API, but the private part differs
--  (Linux tcflag_t is 32-bit with c_cc[32] and c_line; macOS tcflag_t is
--  64-bit with c_cc[20] and no c_line). Copies live in src/posix/linux and
--  src/posix/macos; GPR selects the directory via the Alire host OS.
--  macOS layout verified against the SDK headers sys/termios.h and
--  sys/ttycom.h: tcflag_t and speed_t are unsigned long, cc_t is
--  unsigned char, NCCS is 20, VMIN is 16, VTIME is 17, and TIOCGWINSZ is
--  _IOR('t', 104, struct winsize) = 16#40087468#.
--  Raw mode uses VMIN=0, VTIME=0; Read_Byte polls with poll(2) at 100 ms so
--  timeout, data, and hangup stay distinguishable (read alone cannot tell
--  timeout from EOF in noncanonical mode).
--  ISIG is disabled, so Ctrl-C arrives as byte 16#03# and the app
--  decides when to quit (Finalize still restores on exception unwinding).

with Interfaces.C;
with Tui.Geometry;

package Tui.Posix.Termios is

   --  Raised when terminal attributes cannot be read or set.
   Termios_Error : exception;

   --  Saved terminal attributes for raw-mode restore.
   type Saved_State is private;

   --  Saves the current attributes, then enters raw mode.
   --  Raises Termios_Error if the attributes cannot be read or set.
   --  @param Saved Receives the saved terminal state.
   --  @exception Termios_Error Raised when attributes cannot be changed.
   procedure Enter_Raw_Mode (Saved : out Saved_State);

   --  Restores saved attributes; safe to call when never entered.
   --  @param Saved Saved state to restore.
   procedure Restore (Saved : in out Saved_State);

   --  Current terminal window size.
   --  @return Rectangle sized from TIOCGWINSZ.
   function Window_Size return Tui.Geometry.Rect;

   --  Result of a stdin byte read.
   --  @enum No_Data Poll timed out with no input.
   --  @enum End_Of_File Stdin reached end of file.
   --  @enum Io_Error Read or poll failed.
   --  @enum Byte_Ready B holds one input byte.
   type Read_Status is (No_Data, End_Of_File, Io_Error, Byte_Ready);

   --  Reads one byte from stdin. No_Data: 100 ms poll timeout (raw mode
   --  uses VMIN=0, VTIME=0; poll separates timeout from hangup).
   --  End_Of_File: stdin closed; the caller should exit its loop.
   --  @param B Receives the input byte when Byte_Ready.
   --  @return Read outcome.
   function Read_Byte (B : out Character) return Read_Status;

private

   --  macOS struct termios: four 64-bit tcflag_t fields, c_cc[20],
   --  then c_ispeed and c_ospeed (both speed_t, 64-bit unsigned long).
   type Tcflag is new Interfaces.C.unsigned_long;
   type Cc_Array is array (0 .. 19) of Interfaces.C.unsigned_char;
   type Termios_Record is record
      Iflag  : Tcflag;
      Oflag  : Tcflag;
      Cflag  : Tcflag;
      Lflag  : Tcflag;
      Cc     : Cc_Array;
      Ispeed : Interfaces.C.unsigned_long;
      Ospeed : Interfaces.C.unsigned_long;
   end record with Convention => C;

   type Saved_State is record
      Original : Termios_Record;
      Active   : Boolean := False;
   end record;

end Tui.Posix.Termios;
