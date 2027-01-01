with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_List is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Basic_And_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Selection_And_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Highlight_Symbol_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Multi_Line_And_Repeat
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scroll_And_Offset
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Direction_Bottom_Up
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Block_Styles_And_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wide_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wrong_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Selected
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Highlight_Symbol
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Repeat_Highlight
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Scrolled
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Bottom_Up
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_List;
