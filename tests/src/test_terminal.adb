with Ada.Containers;
with AUnit.Assertions;
with Tui.Backends;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Terminal;

package body Test_Terminal is
   use AUnit.Assertions;
   use type Ada.Containers.Count_Type;
   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;

   Render_Calls : Natural := 0;
   Frame_Mode   : Natural := 0;

   type Fake_Backend is new Tui.Backends.Backend with record
      Area              : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 10, Height => 3);
      Draw_Calls        : Natural := 0;
      Flush_Calls       : Natural := 0;
      Clear_Calls       : Natural := 0;
      Clear_Region_Calls : Natural := 0;
      Last_Clear_Region : Tui.Backends.Clear_Type :=
        Tui.Backends.All_Screen;
      Alt_Enter_Calls   : Natural := 0;
      Alt_Leave_Calls   : Natural := 0;
      Hide_Calls        : Natural := 0;
      Show_Calls        : Natural := 0;
      Set_Cursor_Calls  : Natural := 0;
      Cursor            : Tui.Backends.Cursor_Position := (0, 0);
      Last_Op           : Character := ' ';
      Last_Changes      : Tui.Buffer.Change_Vectors.Vector;
   end record;

   overriding procedure Size
     (B : in out Fake_Backend;
      R : out Tui.Geometry.Rect);
   overriding procedure Draw
     (B       : in out Fake_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector);
   overriding procedure Flush (B : in out Fake_Backend);
   overriding procedure Clear (B : in out Fake_Backend);
   overriding procedure Clear_Region
     (B    : in out Fake_Backend;
      Kind : Tui.Backends.Clear_Type);
   overriding procedure Enter_Alternate_Screen
     (B : in out Fake_Backend);
   overriding procedure Leave_Alternate_Screen
     (B : in out Fake_Backend);
   overriding procedure Hide_Cursor (B : in out Fake_Backend);
   overriding procedure Show_Cursor (B : in out Fake_Backend);
   overriding procedure Set_Cursor_Position
     (B : in out Fake_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);
   overriding procedure Get_Cursor_Position
     (B : in out Fake_Backend;
      P : out Tui.Backends.Cursor_Position);

   overriding procedure Size
     (B : in out Fake_Backend;
      R : out Tui.Geometry.Rect)
   is
   begin
      R := B.Area;
   end Size;

   overriding procedure Draw
     (B       : in out Fake_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector)
   is
   begin
      B.Draw_Calls := B.Draw_Calls + 1;
      B.Last_Op := 'D';
      B.Last_Changes := Changes;
   end Draw;

   overriding procedure Flush (B : in out Fake_Backend) is
   begin
      B.Flush_Calls := B.Flush_Calls + 1;
      B.Last_Op := 'F';
   end Flush;

   overriding procedure Clear (B : in out Fake_Backend) is
   begin
      B.Clear_Calls := B.Clear_Calls + 1;
      B.Cursor := (X => 0, Y => 0);
   end Clear;

   overriding procedure Clear_Region
     (B    : in out Fake_Backend;
      Kind : Tui.Backends.Clear_Type)
   is
   begin
      B.Clear_Region_Calls := B.Clear_Region_Calls + 1;
      B.Last_Clear_Region := Kind;
   end Clear_Region;

   overriding procedure Enter_Alternate_Screen
     (B : in out Fake_Backend)
   is
   begin
      B.Alt_Enter_Calls := B.Alt_Enter_Calls + 1;
   end Enter_Alternate_Screen;

   overriding procedure Leave_Alternate_Screen
     (B : in out Fake_Backend)
   is
   begin
      B.Alt_Leave_Calls := B.Alt_Leave_Calls + 1;
   end Leave_Alternate_Screen;

   overriding procedure Hide_Cursor (B : in out Fake_Backend) is
   begin
      B.Hide_Calls := B.Hide_Calls + 1;
      B.Last_Op := 'H';
   end Hide_Cursor;

   overriding procedure Show_Cursor (B : in out Fake_Backend) is
   begin
      B.Show_Calls := B.Show_Calls + 1;
      B.Last_Op := 'S';
   end Show_Cursor;

   overriding procedure Set_Cursor_Position
     (B : in out Fake_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate)
   is
   begin
      B.Set_Cursor_Calls := B.Set_Cursor_Calls + 1;
      B.Last_Op := 'P';
      B.Cursor := (X => X, Y => Y);
   end Set_Cursor_Position;

   overriding procedure Get_Cursor_Position
     (B : in out Fake_Backend;
      P : out Tui.Backends.Cursor_Position)
   is
   begin
      P := B.Cursor;
   end Get_Cursor_Position;

   type Fake_Access is access all Fake_Backend;

   procedure Render_Bars (F : in out Tui.Terminal.Frame) is
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Render_Calls := Render_Calls + 1;
      if R.Width >= 1 and then R.Height >= 1 then
         Tui.Buffer.Set_String (F.B.all, R.X, R.Y, "ABCDEFGHIJ");
      end if;
      if R.Height >= 2 then
         Tui.Buffer.Set_String
           (F.B.all, R.X, R.Y + 1, "XYZ");
      end if;
   end Render_Bars;

   procedure Render_Nothing (F : in out Tui.Terminal.Frame) is
      pragma Unreferenced (F);
   begin
      null;
   end Render_Nothing;

   procedure Render_Frame_Cursor (F : in out Tui.Terminal.Frame) is
   begin
      Tui.Terminal.Set_Cursor_Position (F, 1, 0);
   end Render_Frame_Cursor;

   procedure Render_Frame_Clamp (F : in out Tui.Terminal.Frame) is
   begin
      Tui.Terminal.Set_Cursor_Position (F, 50, 50);
   end Render_Frame_Clamp;

   procedure Render_Tag (F : in out Tui.Terminal.Frame) is
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      case Frame_Mode mod 3 is
         when 0 =>
            Tui.Buffer.Set_String (F.B.all, R.X, R.Y, "AAA");
         when 1 =>
            Tui.Buffer.Set_String (F.B.all, R.X, R.Y + 1, "BBB");
         when others =>
            Tui.Buffer.Set_String (F.B.all, R.X, R.Y + 2, "CCC");
      end case;
   end Render_Tag;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Create_And_Finalize'Access,
         "Create binds backend and Finalize restores");
      Register_Routine
        (T, Test_Auto_Resize'Access,
         "Draw autoresizes on shrink, grow and redraws");
      Register_Routine
        (T, Test_Explicit_Resize_Zero'Access,
         "Explicit Resize and zero-size draw are safe");
      Register_Routine
        (T, Test_Clear'Access,
         "Clear wipes buffers and cursor request");
      Register_Routine
        (T, Test_Cursor_Persistent'Access,
         "Persistent cursor set, clamp, clear and resize reset");
      Register_Routine
        (T, Test_Cursor_Frame'Access,
         "Frame cursor request overrides for one draw");
      Register_Routine
        (T, Test_Cursor_Visibility'Access,
         "Hide and show only emitted on cursor visibility changes");
      Register_Routine
        (T, Test_Double_Buffer_Cycle'Access,
         "Double-buffer swap clears recycled frames");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Terminal");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Create_And_Finalize
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Assert (Tui.Terminal.Size (Term) = Fake.Area,
                 "terminal size comes from backend");
         Assert (Fake.Alt_Enter_Calls = 1,
                 "Create enters alternate screen");
         Assert (Fake.Hide_Calls = 1, "Create hides cursor");
      end;
      Assert (Fake.Show_Calls = 1, "Finalize shows cursor");
      Assert (Fake.Alt_Leave_Calls = 1,
              "Finalize leaves alternate screen");
   end Test_Create_And_Finalize;

   procedure Test_Auto_Resize
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      Render_Calls := 0;
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Term.Draw (Render_Bars'Access);
         Assert (Render_Calls = 1, "first Draw renders");
         Assert (Fake.Draw_Calls = 1, "first Draw flushes diff");
         Assert (Fake.Clear_Calls = 0, "no clear without resize");
         Assert (Fake.Last_Changes.Length = 13,
                 "full frame emitted at 10x3");

         Fake.Area := (X => 0, Y => 0, Width => 5, Height => 2);
         Term.Draw (Render_Bars'Access);
         Assert (Fake.Clear_Calls = 1, "shrink clears backend");
         Assert (Tui.Terminal.Size (Term) = Fake.Area,
                 "terminal follows shrunk area");
         Assert (Render_Calls = 2, "second Draw renders");
         Assert (Fake.Last_Changes.Length = 8,
                 "content clipped to 5x2");
         for C of Fake.Last_Changes loop
            Assert (C.X < 5 and then C.Y < 2,
                    "change inside new area");
         end loop;

         Term.Draw (Render_Bars'Access);
         Assert (Fake.Clear_Calls = 1,
                 "same size does not clear again");
         Assert (Fake.Draw_Calls = 3, "third Draw still flushes");
         Assert (Fake.Last_Changes.Length = 0,
                 "identical frame after resize has empty diff");

         Fake.Area := (X => 0, Y => 0, Width => 8, Height => 3);
         Term.Draw (Render_Bars'Access);
         Assert (Fake.Clear_Calls = 2, "grow clears backend");
         Assert (Tui.Terminal.Size (Term) = Fake.Area,
                 "terminal follows grown area");
         Assert (Fake.Last_Changes.Length = 11,
                 "grown frame redraws full content");
      end;
   end Test_Auto_Resize;

   procedure Test_Explicit_Resize_Zero
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      Render_Calls := 0;
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Fake.Area := (X => 0, Y => 0, Width => 4, Height => 2);
         Term.Resize;
         Assert (Tui.Terminal.Size (Term) = Fake.Area,
                 "Resize updates buffer area");
         Assert (Fake.Clear_Calls = 1, "Resize clears backend");
         Assert (Fake.Draw_Calls = 0, "Resize does not draw");
         Term.Resize;
         Assert (Fake.Clear_Calls = 1,
                 "Resize at same size is a no-op");

         Fake.Area := (X => 0, Y => 0, Width => 0, Height => 0);
         Term.Draw (Render_Bars'Access);
         Assert (Tui.Terminal.Size (Term) = Fake.Area,
                 "zero area is accepted");
         Assert (Fake.Clear_Calls = 2, "zero resize clears backend");
         Assert (Render_Calls = 0,
                 "zero area skips render callback");
         Assert (Fake.Last_Changes.Length = 0,
                 "zero area emits no changes");
         Assert (Fake.Draw_Calls = 1, "zero area still flushes");
         Assert (Fake.Hide_Calls = 1,
                 "zero area leaves already hidden cursor hidden");

         Fake.Area := (X => 0, Y => 0, Width => 6, Height => 2);
         Term.Draw (Render_Bars'Access);
         Assert (Fake.Clear_Calls = 3, "grow after zero clears");
         Assert (Render_Calls = 1, "render resumes after zero");
         Assert (Fake.Last_Changes.Length = 9,
                 "content redrawn after zero");
      end;
   end Test_Explicit_Resize_Zero;

   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
      Pos  : Tui.Backends.Cursor_Position;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      Render_Calls := 0;
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Term.Draw (Render_Bars'Access);
         Assert (Fake.Last_Changes.Length = 13, "initial render");
         Term.Set_Cursor_Position (2, 1);
         Assert (Tui.Terminal.Cursor_Position_Set (Term),
                 "cursor request stored");
         Term.Clear;
         Assert (Fake.Clear_Calls = 1, "Clear calls backend");
         Assert (not Tui.Terminal.Cursor_Position_Set (Term),
                 "Clear drops cursor request");
         Pos := Tui.Terminal.Cursor_Position (Term);
         Assert (Pos.X = 0 and then Pos.Y = 0,
                 "Clear resets tracked cursor");
         Term.Draw (Render_Bars'Access);
         Assert (Fake.Clear_Calls = 1,
                 "Clear does not resize buffers");
         Assert (Fake.Last_Changes.Length = 13,
                 "Clear resets previous buffer so frame redraws");
      end;
   end Test_Clear;

   procedure Test_Cursor_Persistent
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
      Pos  : Tui.Backends.Cursor_Position;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 1,
                 "unset cursor does not repeat the Create hide");
         Assert (Fake.Show_Calls = 0 and then Fake.Set_Cursor_Calls = 0,
                 "unset cursor does not show or move");
         Assert (Fake.Last_Op = 'F',
                 "Flush runs after cursor hide");

         Term.Set_Cursor_Position (2, 1);
         Assert (Tui.Terminal.Cursor_Position_Set (Term),
                 "cursor request set");
         Pos := Tui.Terminal.Cursor_Position (Term);
         Assert (Pos.X = 2 and then Pos.Y = 1,
                 "cursor getter returns requested position");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Show_Calls = 1, "set cursor shows");
         Assert (Fake.Set_Cursor_Calls = 1, "set cursor moves backend");
         Assert (Fake.Cursor.X = 2 and then Fake.Cursor.Y = 1,
                 "backend receives cursor position");

         Term.Set_Cursor_Position (99, 99);
         Pos := Tui.Terminal.Cursor_Position (Term);
         Assert (Pos.X = 9 and then Pos.Y = 2,
                 "cursor clamped to area");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Cursor.X = 9 and then Fake.Cursor.Y = 2,
                 "clamped cursor applied");

         Term.Clear_Cursor_Position;
         Assert (not Tui.Terminal.Cursor_Position_Set (Term),
                 "Clear_Cursor_Position unsets");
         Pos := Tui.Terminal.Cursor_Position (Term);
         Assert (Pos.X = 0 and then Pos.Y = 0,
                 "cleared cursor reads origin");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 2, "unset cursor hides again");
         Assert (Fake.Set_Cursor_Calls = 2,
                 "unset cursor does not move");

         Term.Set_Cursor_Position (1, 1);
         Fake.Area := (X => 0, Y => 0, Width => 5, Height => 2);
         Term.Draw (Render_Nothing'Access);
         Assert (not Tui.Terminal.Cursor_Position_Set (Term),
                 "resize resets cursor request");
         Assert (Fake.Clear_Calls = 1, "resize cleared backend");
         Assert (Fake.Hide_Calls = 2,
                 "resize draw keeps already hidden cursor hidden");
      end;
   end Test_Cursor_Persistent;

   procedure Test_Cursor_Frame
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
      Pos  : Tui.Backends.Cursor_Position;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Term.Set_Cursor_Position (2, 1);
         Term.Draw (Render_Frame_Cursor'Access);
         Assert (Fake.Cursor.X = 1 and then Fake.Cursor.Y = 0,
                 "frame request overrides persistent cursor");
         Assert (Fake.Show_Calls = 1 and then Fake.Set_Cursor_Calls = 1,
                 "frame cursor shown and applied");
         Assert (Fake.Last_Op = 'F',
                 "Flush runs after cursor show and position");
         Assert (Tui.Terminal.Cursor_Position_Set (Term),
                 "persistent cursor survives frame");
         Pos := Tui.Terminal.Cursor_Position (Term);
         Assert (Pos.X = 2 and then Pos.Y = 1,
                 "persistent cursor value unchanged");

         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Cursor.X = 2 and then Fake.Cursor.Y = 1,
                 "next draw uses persistent cursor");

         Term.Draw (Render_Frame_Clamp'Access);
         Assert (Fake.Cursor.X = 9 and then Fake.Cursor.Y = 2,
                 "frame cursor clamped to area");

         Term.Clear_Cursor_Position;
         Term.Draw (Render_Frame_Cursor'Access);
         Assert (Fake.Cursor.X = 1 and then Fake.Cursor.Y = 0,
                 "frame cursor works without persistent request");
         Assert (not Tui.Terminal.Cursor_Position_Set (Term),
                 "frame request does not persist");

         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 2,
                 "draw without request hides cursor");
         Assert (Fake.Set_Cursor_Calls = 4,
                 "hide does not move cursor");
      end;
   end Test_Cursor_Frame;

   procedure Test_Cursor_Visibility
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Assert (Fake.Hide_Calls = 1, "Create hides the cursor");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 1,
                 "already hidden cursor emits no hide");
         Term.Draw (Render_Frame_Cursor'Access);
         Assert (Fake.Show_Calls = 1, "hidden to visible emits show");
         Assert (Fake.Set_Cursor_Calls = 1,
                 "cursor position applied after show");
         Term.Draw (Render_Frame_Cursor'Access);
         Assert (Fake.Show_Calls = 1,
                 "already visible cursor emits no show");
         Assert (Fake.Set_Cursor_Calls = 2,
                 "cursor position still applied each frame");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 2, "visible to hidden emits hide");
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 2,
                 "already hidden cursor emits no hide again");
         Term.Clear;
         Term.Draw (Render_Nothing'Access);
         Assert (Fake.Hide_Calls = 2,
                 "Clear does not change recorded cursor visibility");
      end;
      Assert (Fake.Show_Calls = 2,
              "Finalize still shows the cursor for restore");
   end Test_Cursor_Visibility;

   procedure Test_Double_Buffer_Cycle
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Fake : constant Fake_Access := new Fake_Backend;
   begin
      Fake.Area := (X => 0, Y => 0, Width => 10, Height => 3);
      declare
         Term : Tui.Terminal.Terminal :=
           Tui.Terminal.Create
             (Tui.Backends.Backend_Access (Fake), Raw_Mode => False);
      begin
         Frame_Mode := 0;
         Term.Draw (Render_Tag'Access);
         Assert (Fake.Last_Changes.Length = 3,
                 "first frame writes its three cells");
         Frame_Mode := 1;
         Term.Draw (Render_Tag'Access);
         Assert (Fake.Last_Changes.Length = 6,
                 "second frame clears old row and writes new row");
         Frame_Mode := 2;
         Term.Draw (Render_Tag'Access);
         Assert (Fake.Last_Changes.Length = 6,
                 "third frame replaces recycled buffer cleanly");
         Frame_Mode := 0;
         Term.Draw (Render_Tag'Access);
         Assert (Fake.Last_Changes.Length = 6,
                 "fourth frame does not resurrect stale cells");
         for C of Fake.Last_Changes loop
            Assert (not C.Value.Skip,
                    "swapped frames emit no Skip cells");
         end loop;
      end;
   end Test_Double_Buffer_Cycle;
end Test_Terminal;
