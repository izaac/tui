with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Geometry is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Right_Bottom
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Contains_Edges
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Inner_Outer_Round_Trip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Margin_Saturation
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Zero_Margin_Identity
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Intersect
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Geometry;
