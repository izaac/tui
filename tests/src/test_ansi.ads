with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_ANSI is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Default_Style_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Named_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Indexed_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Rgb_Colors_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Modifiers_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unset_Vs_Reset_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Underline_Color_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_CUP_Format
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Move_To
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clear_Region_Sequence
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Tracked_Cursor_Initial
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Max_SGR
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Move_To_Max
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_ANSI;
