with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Gauge is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Basic_Label
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clamp_And_Size
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Styles_Unicode_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Multi_Row_And_Label_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Unicode_Eighth_Floor
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Gauge;
