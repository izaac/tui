with AUnit.Test_Cases;
with AUnit.Test_Info;

package Test_Layout is
   type Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding procedure Register_Tests (T : in out Test_Case);
   overriding function Name (T : Test_Case) return AUnit.Message_String;
   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location;

   procedure Test_Vertical_Length_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Horizontal_Percentage
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Spacing_Fill_Remainder
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Overflow_Saturates
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_No_Fill_Leftover_Last
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Fill_Weights
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Ratio
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Min_Max_Base
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Zero_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Empty_And_Too_Many
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Directions_Offsets
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Legacy_Start_End_Center
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Space_Between
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Space_Around
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Space_Evenly
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Space_Between_Three
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_With_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Flex_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Priority_Order
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Min_Max_Bounds_Nonlegacy
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Percentage_Ratio_Rounding
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Fill_Zero_Weights
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Legacy_Absorber_Priority
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Relative_Base_With_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Min_Overflow_Bounds
     (T : in out AUnit.Test_Cases.Test_Case'Class);
   procedure Test_Spacers
     (T : in out AUnit.Test_Cases.Test_Case'Class);
end Test_Layout;
