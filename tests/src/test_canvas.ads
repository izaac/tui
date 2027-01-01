with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Canvas is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Origin_Bit
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_High_Mask_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Horizontal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Diagonal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Full_Diagonal_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Shapes
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Canvas;
