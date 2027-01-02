with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Buffer is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Diff_Changed_Only
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diff_Identical_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diff_Skip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diff_Empty_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diff_Style_Only
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_String_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_String_Right_Edge
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Overlap
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Shrink
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Shifted_Origin
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Span_UTF8_Cells
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Style_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clear_Area_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Line_Spans_Clipped
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Line_Max_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Span_Wide_Glyph
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Span_Combining
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Set_Span_Wide_Edge_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Overwrite_Wide_Partners
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diff_Wide_Cells
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Wide_Truncate_Right
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Wide_Orphan_Left
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Wide_Shift_Grow
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Resize_Wide_Diff
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Create_Empty_Invariant
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Swap_Exchanges_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Fill_Bulk_Row
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Buffer;
