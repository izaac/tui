with System;

package body Tui.Posix.Termios is

   --  macOS struct termios layout verified by a C probe on Apple Silicon
   --  (SDK headers): sizeof = 72 bytes, offsets iflag 0, oflag 8,
   --  cflag 16, lflag 24, no c_line, c_cc 32 (NCCS 20),
   --  c_ispeed 56, c_ospeed 64.
   --
   --  Elaboration-time check: the C layout must stay 72 bytes (576 bits).
   pragma Assert (Termios_Record'Size = 576);

   use type Interfaces.C.int;
   use type Interfaces.C.ptrdiff_t;
   use type Interfaces.Unsigned_16;

   Fd_Stdin  : constant Interfaces.C.int := 0;
   Fd_Stdout : constant Interfaces.C.int := 1;
   No_Bytes  : constant Interfaces.C.size_t := 1;

   --  Values from macOS sys/poll.h (nfds_t is unsigned int).
   subtype Nfds_T is Interfaces.C.unsigned;
   Poll_In  : constant Interfaces.Unsigned_16 := 16#0001#;
   Poll_Err : constant Interfaces.Unsigned_16 := 16#0008#;
   Poll_Hup : constant Interfaces.Unsigned_16 := 16#0010#;
   Poll_Nval : constant Interfaces.Unsigned_16 := 16#0020#;
   Poll_Timeout_Ms : constant Interfaces.C.int := 100;

   --  Values from macOS sys/termios.h.
   BRKINT : constant Tcflag := Tcflag (16#0002#);
   INPCK  : constant Tcflag := Tcflag (16#0010#);
   ISTRIP : constant Tcflag := Tcflag (16#0020#);
   ICRNL  : constant Tcflag := Tcflag (16#0100#);
   IXON   : constant Tcflag := Tcflag (16#0200#);
   OPOST  : constant Tcflag := Tcflag (16#0001#);
   CS8    : constant Tcflag := Tcflag (16#0300#);
   ECHO   : constant Tcflag := Tcflag (16#0008#);
   ISIG   : constant Tcflag := Tcflag (16#0080#);
   ICANON : constant Tcflag := Tcflag (16#0100#);
   IEXTEN : constant Tcflag := Tcflag (16#0400#);

   VMIN_Index  : constant := 16;
   VTIME_Index : constant := 17;

   TCSANOW_Value : constant Interfaces.C.int := 0;

   --  TIOCGWINSZ = _IOR('t', 104, struct winsize), sizeof winsize = 8.
   TIOCGWINSZ_Value : constant Interfaces.C.unsigned_long :=
     Interfaces.C.unsigned_long (16#40087468#);

   type Winsize is record
      Row    : Interfaces.C.unsigned_short;
      Col    : Interfaces.C.unsigned_short;
      Xpixel : Interfaces.C.unsigned_short;
      Ypixel : Interfaces.C.unsigned_short;
   end record with Convention => C;

   type Poll_Fd is record
      Fd      : Interfaces.C.int;
      Events  : Interfaces.C.short;
      Revents : Interfaces.C.short;
   end record with Convention => C;

   function C_Poll
     (Fds     : System.Address;
      Nfds    : Nfds_T;
      Timeout : Interfaces.C.int) return Interfaces.C.int
   with Import, Convention => C, External_Name => "poll";

   function C_Tcgetattr
     (Fd : Interfaces.C.int;
      T  : System.Address) return Interfaces.C.int
   with Import, Convention => C, External_Name => "tcgetattr";

   function C_Tcsetattr
     (Fd  : Interfaces.C.int;
      Act : Interfaces.C.int;
      T   : System.Address) return Interfaces.C.int
   with Import, Convention => C, External_Name => "tcsetattr";

   --  ioctl is variadic in C. On arm64 the variadic callee reads its
   --  third argument from the caller stack, so a fixed-arg Ada import
   --  corrupts the stack. Bind the fixed-arg C shim instead.
   function C_Ioctl3
     (Fd      : Interfaces.C.int;
      Request : Interfaces.C.unsigned_long;
      Arg     : System.Address) return Interfaces.C.int
   with Import, Convention => C, External_Name => "tui_ioctl3";

   function C_Read
     (Fd  : Interfaces.C.int;
      Buf : System.Address;
      Len : Interfaces.C.size_t) return Interfaces.C.ptrdiff_t
   with Import, Convention => C, External_Name => "read";

   procedure Enter_Raw_Mode (Saved : out Saved_State) is
      Raw : Termios_Record;
   begin
      Saved.Active := False;
      if C_Tcgetattr (Fd_Stdin, Saved.Original'Address) /= 0 then
         raise Termios_Error with "tcgetattr failed";
      end if;

      Raw := Saved.Original;
      Raw.Lflag := Raw.Lflag and not (ECHO or ISIG or ICANON or IEXTEN);
      Raw.Iflag := Raw.Iflag and not (BRKINT or ICRNL or INPCK
                                      or ISTRIP or IXON);
      Raw.Oflag := Raw.Oflag and not OPOST;
      Raw.Cflag := Raw.Cflag or CS8;
      Raw.Cc (VMIN_Index) := 0;
      Raw.Cc (VTIME_Index) := 0;

      if C_Tcsetattr (Fd_Stdin, TCSANOW_Value, Raw'Address) /= 0 then
         raise Termios_Error with "tcsetattr failed";
      end if;
      Saved.Active := True;
   end Enter_Raw_Mode;

   procedure Restore (Saved : in out Saved_State) is
   begin
      if Saved.Active then
         if C_Tcsetattr
           (Fd_Stdin, TCSANOW_Value, Saved.Original'Address) /= 0
         then
            null;
         end if;
         Saved.Active := False;
      end if;
   end Restore;

   function Window_Size return Tui.Geometry.Rect is
      Ws : Winsize := (others => 0);
      W  : Natural := 0;
      H  : Natural := 0;
   begin
      if C_Ioctl3 (Fd_Stdout, TIOCGWINSZ_Value, Ws'Address) = 0 then
         W := Natural (Ws.Col);
         H := Natural (Ws.Row);
      end if;
      if W = 0 then
         W := 80;
      end if;
      if H = 0 then
         H := 24;
      end if;
      return
        (X      => 0,
         Y      => 0,
         Width  => Tui.Geometry.Coordinate (W),
         Height => Tui.Geometry.Coordinate (H));
   end Window_Size;

   function Has_Flag
     (Revents : Interfaces.C.short;
      Mask    : Interfaces.Unsigned_16) return Boolean
   is ((Interfaces.Unsigned_16 (Revents) and Mask) /= 0);

   function Read_Byte (B : out Character) return Read_Status is
      P : Poll_Fd :=
        (Fd => Fd_Stdin,
         Events => Interfaces.C.short (Poll_In),
         Revents => 0);
      R : Interfaces.C.int;
      N : Interfaces.C.ptrdiff_t;
   begin
      R := C_Poll (P'Address, 1, Poll_Timeout_Ms);
      if R = 0 then
         return No_Data;
      elsif R < 0 then
         --  EINTR (e.g. SIGWINCH on terminal resize) must not kill the app;
         --  persistent failures surface via revents or the read call.
         return No_Data;
      end if;

      if Has_Flag (P.Revents, Poll_Hup)
        or else Has_Flag (P.Revents, Poll_Nval)
      then
         return End_Of_File;
      elsif Has_Flag (P.Revents, Poll_Err) then
         return Io_Error;
      end if;

      if Has_Flag (P.Revents, Poll_In) then
         N := C_Read (Fd_Stdin, B'Address, No_Bytes);
         if N = 1 then
            return Byte_Ready;
         elsif N = 0 then
            return End_Of_File;
         else
            return Io_Error;
         end if;
      end if;

      return No_Data;
   end Read_Byte;

end Tui.Posix.Termios;
