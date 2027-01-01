with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Input is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Key_Event_Defaults
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Ascii_Printable
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Control_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Utf8
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Arrows_And_Navigation
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Function_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Modified_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Alt_Prefix
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Split_And_Flush
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Malformed_Recovery
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unknown_And_Mouse
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Reset_And_Idle
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Input;
