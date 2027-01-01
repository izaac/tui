with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_State is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_List_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Table_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Table_State_Navigation
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scrollbar_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scrollbar_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Stateful_Dispatch
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_State;
