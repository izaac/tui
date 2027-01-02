with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Math is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Scrollbar_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Canvas_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Chart_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Gauge_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Sparkline_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Saturating_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Marker_Consistency
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Widget_Support
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Math;
