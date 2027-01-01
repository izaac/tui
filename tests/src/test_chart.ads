with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Chart is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Builders_And_Safe_Render
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Bounds_And_Nonfinite
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Graph_Types_And_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Layout_Axes_Legend
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Block_And_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Oversized_Canvas_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Bars
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Legend
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Axes_Labels
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Block_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Chart;
