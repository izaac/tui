with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Paragraph is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Basic_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_Clears
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Alignment_Rules
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wrap_Render
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scroll_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Block_Base_Style_Layers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Alignment
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Wrap
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Wide
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Paragraph;
