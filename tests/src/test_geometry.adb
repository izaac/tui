with AUnit.Assertions;
with Tui.Geometry;

package body Test_Geometry is
   use AUnit.Assertions;
   use Tui.Geometry;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Right_Bottom'Access, "Right and Bottom are exclusive");
      Register_Routine
        (T, Test_Contains_Edges'Access, "Contains edge semantics");
      Register_Routine
        (T, Test_Empty_Area'Access, "Is_Empty and Area");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Geometry");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Right_Bottom
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      R : constant Rect := (X => 2, Y => 3, Width => 4, Height => 5);
   begin
      Assert (Right (R) = 6, "Right is X + Width");
      Assert (Bottom (R) = 8, "Bottom is Y + Height");
   end Test_Right_Bottom;

   procedure Test_Contains_Edges
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      R : constant Rect := (X => 2, Y => 3, Width => 4, Height => 5);
   begin
      Assert (Contains (R, 2, 3), "top-left corner is inside");
      Assert (Contains (R, 5, 7), "last cell is inside");
      Assert (not Contains (R, 6, 7), "Right edge is exclusive");
      Assert (not Contains (R, 5, 8), "Bottom edge is exclusive");
      Assert (not Contains (R, 1, 3), "left of rect is outside");
      Assert (not Contains (R, 2, 2), "above rect is outside");
   end Test_Contains_Edges;

   procedure Test_Empty_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Zero_W : constant Rect := (X => 1, Y => 1, Width => 0, Height => 4);
      Zero_H : constant Rect := (X => 1, Y => 1, Width => 4, Height => 0);
      Full   : constant Rect := (X => 1, Y => 1, Width => 4, Height => 3);
   begin
      Assert (Is_Empty (Zero_W), "zero width is empty");
      Assert (Is_Empty (Zero_H), "zero height is empty");
      Assert (not Is_Empty (Full), "non-zero rect is not empty");
      Assert (Area (Full) = 12, "Area is Width * Height");
   end Test_Empty_Area;
end Test_Geometry;
