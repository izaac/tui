with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Wrap is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Trim_Wrap (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_No_Trim_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Long_Word (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wide_And_Combining
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Styles (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_And_Zero
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_No_Wrap (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Wrap;
