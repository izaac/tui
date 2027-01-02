with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Block is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Clear_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Border_Sets
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_New_Borders
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Custom_Border_Set
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Small_Areas
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Disabled_Sides
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Inner
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Titles_Align
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Title_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Title_Overflow_Alignment
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Titles_Per_Side
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Titles_Styled_UTF8
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Styles
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Variants
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Block;
