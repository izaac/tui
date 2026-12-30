with Tui.Backends;
with Tui.Backends.ANSI;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Posix.Termios;
with Tui.Terminal;

procedure Hello is
   use type Tui.Geometry.Coordinate;

   Backend : constant Tui.Backends.Backend_Access :=
     new Tui.Backends.ANSI.ANSI_Backend;
   Term    : Tui.Terminal.Terminal :=
     Tui.Terminal.Create (Backend);
   Key     : Character;

   procedure Render (F : in out Tui.Terminal.Frame) is
      Area : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
      W    : constant Natural := Natural (Area.Width);
      H    : constant Natural := Natural (Area.Height);
      X0   : constant Tui.Geometry.Coordinate := Area.X;
      Y0   : constant Tui.Geometry.Coordinate := Area.Y;
      Msg  : constant String := "Hello, Tui!  Press q to quit";
      Top  : constant String := "+" & [1 .. W - 2 => '-'] & "+";
   begin
      if W < 4 or else H < 3 then
         return;
      end if;

      Tui.Buffer.Set_String (F.B.all, X0, Y0, Top);
      Tui.Buffer.Set_String
        (F.B.all, X0, Y0 + Tui.Geometry.Coordinate (H - 1), Top);

      for Row in 1 .. H - 2 loop
         Tui.Buffer.Set_String
           (F.B.all, X0, Y0 + Tui.Geometry.Coordinate (Row), "|");
         Tui.Buffer.Set_String
           (F.B.all, X0 + Tui.Geometry.Coordinate (W - 1),
            Y0 + Tui.Geometry.Coordinate (Row), "|");
      end loop;

      if W >= Msg'Length + 2 then
         declare
            Text_X : constant Tui.Geometry.Coordinate :=
              X0 + Tui.Geometry.Coordinate ((W - Msg'Length) / 2);
            Text_Y : constant Tui.Geometry.Coordinate :=
              Y0 + Tui.Geometry.Coordinate (H / 2);
         begin
            Tui.Buffer.Set_String (F.B.all, Text_X, Text_Y, Msg);
         end;
      end if;
   end Render;
begin
   loop
      Term.Draw (Render'Access);
      case Tui.Posix.Termios.Read_Byte (Key) is
         when Tui.Posix.Termios.No_Data =>
            null;
         when Tui.Posix.Termios.End_Of_File
            | Tui.Posix.Termios.Io_Error =>
            exit;
         when Tui.Posix.Termios.Byte_Ready =>
            exit when Key = 'q' or else Key = Character'Val (16#03#);
      end case;
   end loop;
end Hello;
