with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Unicode is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Ascii (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wide (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Zero_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Malformed
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Decode
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Unicode;
