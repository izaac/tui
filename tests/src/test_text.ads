with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Text is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Lf_Split (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Trailing_Lf
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Width (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Style_Helpers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Display_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Text;
