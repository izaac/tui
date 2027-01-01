with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Scrollbar is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Builders_And_Symbols
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Vertical_And_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Styles_And_Disabled_Symbols
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Edges_And_Wrong_State
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Vertical
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Snapshot_Double
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Scrollbar;
