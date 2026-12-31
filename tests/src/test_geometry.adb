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
      Register_Routine
        (T, Test_Inner_Outer_Round_Trip'Access,
         "Inner and Outer round trip");
      Register_Routine
        (T, Test_Margin_Saturation'Access,
         "Margins saturate when larger than the rect");
      Register_Routine
        (T, Test_Zero_Margin_Identity'Access,
         "Zero margin is identity");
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

   procedure Test_Inner_Outer_Round_Trip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      R  : constant Rect := (X => 2, Y => 3, Width => 10, Height => 6);
      M  : constant Margin := (Horizontal => 2, Vertical => 1);
      Shrunk : constant Rect := Inner (R, M);
      Back   : constant Rect := Outer (Shrunk, M);
      Grow   : constant Rect := Outer (R, M);
   begin
      Assert (Shrunk = (X => 4, Y => 4, Width => 6, Height => 4),
              "Inner shrinks each side and moves X/Y");
      Assert (Back = R, "Outer (Inner (R)) round trips to R");
      Assert (Grow = (X => 0, Y => 2, Width => 14, Height => 8),
              "Outer grows width and height and clamps X at zero");
   end Test_Inner_Outer_Round_Trip;

   procedure Test_Margin_Saturation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Small : constant Rect := (X => 1, Y => 1, Width => 4, Height => 2);
      M      : constant Margin := (Horizontal => 3, Vertical => 5);
      Shrunk : constant Rect := Inner (Small, M);
      Edge   : constant Rect := Inner
        ((X => 0, Y => 0, Width => 4, Height => 4),
         (Horizontal => 2, Vertical => 2));
   begin
      Assert (Shrunk.Width = 0 and then Shrunk.Height = 0,
              "Inner saturates width and height at zero");
      Assert (Shrunk.X = 4 and then Shrunk.Y = 6,
              "Inner still moves X and Y inward");
      Assert (Edge.Width = 0 and then Edge.Height = 0,
              "Exact half-margin collapses to zero size");
   end Test_Margin_Saturation;

   procedure Test_Zero_Margin_Identity
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      R : constant Rect := (X => 5, Y => 7, Width => 9, Height => 3);
      Z : constant Margin := (Horizontal => 0, Vertical => 0);
   begin
      Assert (Inner (R, Z) = R, "Inner with zero margin is identity");
      Assert (Outer (R, Z) = R, "Outer with zero margin is identity");
   end Test_Zero_Margin_Identity;
end Test_Geometry;
