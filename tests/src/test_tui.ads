with AUnit;
with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Tui is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Version (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Tui;
