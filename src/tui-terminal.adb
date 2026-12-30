with Tui.Style;

package body Tui.Terminal is

   use type Tui.Backends.Backend_Access;
   use type Tui.Geometry.Rect;

   function Blank_Cell return Tui.Buffer.Cell is
     ((Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (" "),
       Style  => Tui.Style.Default_Style,
       Skip   => False));

   function Area (F : Frame) return Tui.Geometry.Rect is
   begin
      if F.B = null then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      return Tui.Buffer.Area (F.B.all);
   end Area;

   function Create (B : Tui.Backends.Backend_Access) return Terminal is
   begin
      return Result : Terminal do
         if B = null then
            return;
         end if;
         declare
            R : Tui.Geometry.Rect;
         begin
            --  Enter raw mode before assigning Backend so a failure here
            --  leaves Finalize with Backend null and Raw_Mode_Active False.
            Tui.Posix.Termios.Enter_Raw_Mode (Result.Saved);
            Result.Raw_Mode_Active := True;
            Result.Backend := B;
            B.Size (R);
            Result.Current := Tui.Buffer.Create (R);
            Result.Previous := Tui.Buffer.Create (R);
            Tui.Buffer.Fill (Result.Current, Blank_Cell);
            Tui.Buffer.Fill (Result.Previous, Blank_Cell);

            B.Enter_Alternate_Screen;
            B.Hide_Cursor;
         end;
      end return;
   end Create;

   function Size (T : Terminal) return Tui.Geometry.Rect is
   begin
      return Tui.Buffer.Area (T.Current);
   end Size;

   procedure Draw
     (T      : in out Terminal;
      Render : access procedure (F : in out Frame))
   is
      R     : Tui.Geometry.Rect;
      Diffs : Tui.Buffer.Change_Vectors.Vector;
   begin
      if T.Backend = null then
         return;
      end if;
      T.Backend.Size (R);
      if not (Tui.Buffer.Area (T.Current) = R) then
         Tui.Buffer.Resize (T.Current, R);
         Tui.Buffer.Resize (T.Previous, R);
         Tui.Buffer.Fill (T.Previous, Blank_Cell);
      end if;
      Tui.Buffer.Fill (T.Current, Blank_Cell);
      declare
         F : Frame (B => T.Current'Access);
      begin
         Render (F);
      end;
      Diffs := Tui.Buffer.Diff (T.Previous, T.Current);
      T.Backend.Draw (Diffs);
      T.Backend.Flush;
      T.Previous := T.Current;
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
