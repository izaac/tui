with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Table is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Builders_And_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Header_Footer_And_Margins
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Column_Widths_And_Flex
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Column_Span_And_Threshold
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Highlights_And_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Highlight_Symbol_And_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Row_Height_MultiLine_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wide_And_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Scroll_And_Offset
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Block_And_Style_Layers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Wrong_State_And_Empty_Inner
     (T : in out AUnit.Test_Cases.Test_Case'Class);

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Header_Footer
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Widths_Flex
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Highlights
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Highlight_Symbol
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Scrolled
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Styles_Block
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Wide_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Table;
