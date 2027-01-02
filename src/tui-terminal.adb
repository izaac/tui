package body Tui.Terminal is

   use type Tui.Backends.Backend_Access;
   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;

   procedure Clamp
     (R   : Tui.Geometry.Rect;
      X   : in out Tui.Geometry.Coordinate;
      Y   : in out Tui.Geometry.Coordinate;
      Set : in out Boolean);

   procedure Clamp
     (R   : Tui.Geometry.Rect;
      X   : in out Tui.Geometry.Coordinate;
      Y   : in out Tui.Geometry.Coordinate;
      Set : in out Boolean)
   is
      Max_X : Natural;
      Max_Y : Natural;
   begin
      if not Set then
         return;
      end if;
      if Tui.Geometry.Is_Empty (R) then
         X := 0;
         Y := 0;
         Set := False;
         return;
      end if;
      if Natural (R.Width) - 1 > Natural'Last - Natural (R.X) then
         Max_X := Natural'Last;
      else
         Max_X := Natural (R.X) + Natural (R.Width) - 1;
      end if;
      if Natural (R.Height) - 1 > Natural'Last - Natural (R.Y) then
         Max_Y := Natural'Last;
      else
         Max_Y := Natural (R.Y) + Natural (R.Height) - 1;
      end if;
      if Natural (X) < Natural (R.X) then
         X := R.X;
      elsif Natural (X) > Max_X then
         X := Tui.Geometry.Coordinate (Max_X);
      end if;
      if Natural (Y) < Natural (R.Y) then
         Y := R.Y;
      elsif Natural (Y) > Max_Y then
         Y := Tui.Geometry.Coordinate (Max_Y);
      end if;
   end Clamp;

   function Area (F : Frame) return Tui.Geometry.Rect is
   begin
      if F.B = null then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      return Tui.Buffer.Area (F.B.all);
   end Area;

   procedure Set_Cursor_Position
     (F : in out Frame;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate)
   is
   begin
      F.Cursor.X := X;
      F.Cursor.Y := Y;
      F.Cursor.Set := True;
      if F.B = null then
         F.Cursor.Set := False;
         return;
      end if;
      Clamp (Tui.Buffer.Area (F.B.all),
             F.Cursor.X, F.Cursor.Y, F.Cursor.Set);
   end Set_Cursor_Position;

   function Create
     (B        : Tui.Backends.Backend_Access;
      Raw_Mode : Boolean := True) return Terminal
   is
   begin
      return Result : Terminal do
         if B = null then
            return;
         end if;
         if Raw_Mode then
            --  Enter raw mode before assigning Backend so a failure here
            --  leaves Finalize with Backend null and Raw_Mode_Active False.
            Tui.Posix.Termios.Enter_Raw_Mode (Result.Saved);
            Result.Raw_Mode_Active := True;
         end if;
         Result.Backend := B;
         declare
            R : Tui.Geometry.Rect;
         begin
            B.Size (R);
            Result.Current := Tui.Buffer.Create (R);
            Result.Previous := Tui.Buffer.Create (R);
            Tui.Buffer.Fill (Result.Current, Tui.Buffer.Blank_Cell);
            Tui.Buffer.Fill (Result.Previous, Tui.Buffer.Blank_Cell);

            B.Enter_Alternate_Screen;
            B.Hide_Cursor;
            Result.Cursor_Visible := False;
         end;
      end return;
   end Create;

   function Size (T : Terminal) return Tui.Geometry.Rect is
   begin
      return Tui.Buffer.Area (T.Current);
   end Size;

   procedure Resize (T : in out Terminal) is
      R : Tui.Geometry.Rect;
   begin
      if T.Backend = null then
         return;
      end if;
      T.Backend.Size (R);
      if Tui.Buffer.Area (T.Current) = R then
         return;
      end if;
      Tui.Buffer.Resize (T.Current, R);
      Tui.Buffer.Resize (T.Previous, R);
      Tui.Buffer.Fill (T.Current, Tui.Buffer.Blank_Cell);
      Tui.Buffer.Fill (T.Previous, Tui.Buffer.Blank_Cell);
      T.Backend.Clear;
      T.Cursor_X := 0;
      T.Cursor_Y := 0;
      T.Cursor_Set := False;
   end Resize;

   procedure Clear (T : in out Terminal) is
   begin
      if T.Backend = null then
         return;
      end if;
      T.Backend.Clear;
      Tui.Buffer.Fill (T.Current, Tui.Buffer.Blank_Cell);
      Tui.Buffer.Fill (T.Previous, Tui.Buffer.Blank_Cell);
      T.Cursor_X := 0;
      T.Cursor_Y := 0;
      T.Cursor_Set := False;
   end Clear;

   procedure Set_Cursor_Position
     (T : in out Terminal;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate)
   is
   begin
      if T.Backend = null then
         return;
      end if;
      T.Cursor_X := X;
      T.Cursor_Y := Y;
      T.Cursor_Set := True;
      Clamp (Tui.Buffer.Area (T.Current),
             T.Cursor_X, T.Cursor_Y, T.Cursor_Set);
   end Set_Cursor_Position;

   procedure Clear_Cursor_Position (T : in out Terminal) is
   begin
      T.Cursor_X := 0;
      T.Cursor_Y := 0;
      T.Cursor_Set := False;
   end Clear_Cursor_Position;

   function Cursor_Position (T : Terminal)
     return Tui.Backends.Cursor_Position
   is
      (X => T.Cursor_X, Y => T.Cursor_Y);

   function Cursor_Position_Set (T : Terminal) return Boolean is
      (T.Cursor_Set);

   procedure Draw
     (T      : in out Terminal;
      Render : access procedure (F : in out Frame))
   is
      Area  : Tui.Geometry.Rect;
      Diffs : Tui.Buffer.Change_Vectors.Vector;
      F     : Frame (B => T.Current'Access);
   begin
      if T.Backend = null then
         return;
      end if;
      Resize (T);
      F.Cursor :=
        (X => T.Cursor_X, Y => T.Cursor_Y, Set => T.Cursor_Set);
      Area := Tui.Buffer.Area (T.Current);
      Tui.Buffer.Fill (T.Current, Tui.Buffer.Blank_Cell);
      if not Tui.Geometry.Is_Empty (Area) then
         Render (F);
      end if;
      Diffs := Tui.Buffer.Diff (T.Previous, T.Current);
      T.Backend.Draw (Diffs);
      Tui.Buffer.Swap (T.Previous, T.Current);
      Clamp (Area, F.Cursor.X, F.Cursor.Y, F.Cursor.Set);
      if F.Cursor.Set then
         if not T.Cursor_Visible then
            T.Backend.Show_Cursor;
            T.Cursor_Visible := True;
         end if;
         T.Backend.Set_Cursor_Position (F.Cursor.X, F.Cursor.Y);
      elsif T.Cursor_Visible then
         T.Backend.Hide_Cursor;
         T.Cursor_Visible := False;
      end if;
      --  Flush after the cursor writes so buffered ANSI cursor escapes
      --  are emitted with this frame instead of a later one.
      T.Backend.Flush;
   end Draw;

   overriding procedure Finalize (T : in out Terminal) is
   begin
      if T.Backend /= null then
         begin
            T.Backend.Show_Cursor;
         exception
            when others =>
               null;
         end;
         begin
            T.Backend.Leave_Alternate_Screen;
         exception
            when others =>
               null;
         end;
         T.Backend := null;
      end if;
      if T.Raw_Mode_Active then
         begin
            Tui.Posix.Termios.Restore (T.Saved);
         exception
            when others =>
               null;
         end;
         T.Raw_Mode_Active := False;
      end if;
   end Finalize;

end Tui.Terminal;
