with AUnit;
with AUnit.Assertions;
with Tui.Canvas;

package body Test_Canvas is

   use AUnit.Assertions;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Origin_Bit'Access, "origin bit");
      Register_Routine (T, Test_High_Mask_Encoding'Access, "high mask");
      Register_Routine (T, Test_Horizontal_Line'Access, "horizontal line");
      Register_Routine (T, Test_Diagonal_Line'Access, "diagonal line");
      Register_Routine (T, Test_Clip'Access, "clip");
      Register_Routine (T, Test_Clear'Access, "clear");
      Register_Routine
        (T, Test_Full_Diagonal_Encoding'Access, "full diagonal encoding");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      (AUnit.Format ("Tui.Canvas"));

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Origin_Bit
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Assert (Tui.Canvas.To_Cell (C, 1, 1) = " ", "empty cell");
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "dot set");
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A0#),
               Character'Val (16#81#)], "origin mask");
   end Test_Origin_Bit;

   procedure Test_High_Mask_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      --  Dot (0,3) sets bit 6 (mask 64): second byte advances to A1.
      Tui.Canvas.Set_Dot (C, 0, 3);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A1#),
               Character'Val (16#80#)], "mask 64 encoding");
      --  Dot (1,3) adds bit 7 (mask 192): E2 A3 80.
      Tui.Canvas.Set_Dot (C, 1, 3);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A3#),
               Character'Val (16#80#)], "mask 192 encoding");
   end Test_High_Mask_Encoding;

   procedure Test_Horizontal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 2);
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 3, 0);
      for X in 0 .. 3 loop
         Assert (Tui.Canvas.Is_Set (C, Tui.Canvas.Dot_Size (X), 0),
                 "horizontal dot");
      end loop;
   end Test_Horizontal_Line;

   procedure Test_Diagonal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 2);
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 3, 3);
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "start");
      Assert (Tui.Canvas.Is_Set (C, 3, 3), "end");
      Assert (Tui.Canvas.Is_Set (C, 1, 1), "middle");
   end Test_Diagonal_Line;

   procedure Test_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Tui.Canvas.Draw_Line (C, -4, -4, 6, 6);
      --  No exception, and dots inside the bounds are set.
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "clipped line hits origin");
   end Test_Clip;

   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Tui.Canvas.Set_Dot (C, 1, 3);
      Assert (Tui.Canvas.Is_Set (C, 1, 3), "set before clear");
      Tui.Canvas.Clear (C);
      Assert (not Tui.Canvas.Is_Set (C, 1, 3), "cleared");
   end Test_Clear;

   procedure Test_Full_Diagonal_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (20, 60);
      Seen : Natural := 0;
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 119, 79);
      for R in 1 .. 20 loop
         for Col in 1 .. 60 loop
            declare
               S : constant String :=
                 Tui.Canvas.To_Cell
                   (C, Tui.Canvas.Dot_Size (R), Tui.Canvas.Dot_Size (Col));
            begin
               Assert (S'Length in 1 | 3, "cell length");
               if S /= " " then
                  Seen := Seen + 1;
               end if;
            end;
         end loop;
      end loop;
      Assert (Seen >= 60, "line cells present");
   end Test_Full_Diagonal_Encoding;

end Test_Canvas;