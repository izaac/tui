with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_LineGauge is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Basic_Label
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clip_Custom_Size
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Styles_And_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Multi_Row_Only_Top
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_LineGauge;
