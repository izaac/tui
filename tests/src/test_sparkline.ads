with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Sparkline is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Basic_Scale
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Gaps_Clip_Direction
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Block_Height_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Data_Wider_Than_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Styled
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Sparkline;
