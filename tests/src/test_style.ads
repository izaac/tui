with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Style is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Patch_Unset_Inherits
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Patch_Set_Overwrites
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Patch_Explicit_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Patch_Modifiers_Or
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Remove_Modifier
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_With_And_Remove_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Reset_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Style;
