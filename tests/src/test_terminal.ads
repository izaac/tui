with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Terminal is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Create_And_Finalize
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Auto_Resize
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Explicit_Resize_Zero
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Cursor_Persistent
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Cursor_Frame
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Cursor_Visibility
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Double_Buffer_Cycle
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Terminal;
