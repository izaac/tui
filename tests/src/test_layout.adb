with AUnit.Assertions;
with Tui.Geometry;
with Tui.Layout;

package body Test_Layout is
   use AUnit.Assertions;
   use Tui.Geometry;
   use Tui.Layout;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Vertical_Length_Fill'Access,
         "Vertical Length, Length, Fill in 10 rows");
      Register_Routine
        (T, Test_Horizontal_Percentage'Access,
         "Horizontal Percentage 25 and 75 in 20 cols");
      Register_Routine
        (T, Test_Spacing_Fill_Remainder'Access,
         "Spacing and Fill remainder cells");
      Register_Routine
        (T, Test_Overflow_Saturates'Access,
         "Left-to-right overflow saturates at zero");
      Register_Routine
        (T, Test_No_Fill_Leftover_Last'Access,
         "No Fill appends leftover to last segment");
      Register_Routine
        (T, Test_Fill_Weights'Access,
         "Weighted Fill distribution");
      Register_Routine
        (T, Test_Ratio'Access,
         "Ratio computes floor of usable fraction");
      Register_Routine
        (T, Test_Min_Max_Base'Access,
         "Min and Max bounds and preferred sizes");
      Register_Routine
        (T, Test_Zero_Area'Access,
         "Zero area and spacing saturation");
      Register_Routine
        (T, Test_Empty_And_Too_Many'Access,
         "Empty constraints and Max_Constraints cap");
      Register_Routine
        (T, Test_Directions_Offsets'Access,
         "Horizontal and vertical offsets keep full cross extent");
      Register_Routine
        (T, Test_Flex_Legacy_Start_End_Center'Access,
         "Flex Legacy, Start, End_Align and Center in 10 rows");
      Register_Routine
        (T, Test_Flex_Space_Between'Access,
         "Flex Space_Between spreads leftover between segments");
      Register_Routine
        (T, Test_Flex_Space_Around'Access,
         "Flex Space_Around half-unit gaps");
      Register_Routine
        (T, Test_Flex_Space_Evenly'Access,
         "Flex Space_Evenly gaps around every segment");
      Register_Routine
        (T, Test_Flex_Space_Between_Three'Access,
         "Flex Space_Between remainder goes to earliest gaps");
      Register_Routine
        (T, Test_Flex_With_Fill'Access,
         "Flex modes with Fill have zero leftover");
      Register_Routine
        (T, Test_Flex_Horizontal'Access,
         "Flex modes in Horizontal direction");
      Register_Routine
        (T, Test_Flex_Spacing'Access,
         "Flex extra gaps add to Spacing");
      Register_Routine
        (T, Test_Priority_Order'Access,
         "Constraint priority order and Max upper caps");
      Register_Routine
        (T, Test_Min_Max_Bounds_Nonlegacy'Access,
         "Min and Max bounds under non-Legacy Flex");
      Register_Routine
        (T, Test_Percentage_Ratio_Rounding'Access,
         "Percentage and Ratio half-up rounding and edges");
      Register_Routine
        (T, Test_Fill_Zero_Weights'Access,
         "Fill weight zero and all-zero fallback");
      Register_Routine
        (T, Test_Legacy_Absorber_Priority'Access,
         "Legacy leftover goes to weakest eligible constraint");
      Register_Routine
        (T, Test_Relative_Base_With_Spacing'Access,
         "Percentage and Ratio use full main axis with Spacing");
      Register_Routine
        (T, Test_Min_Overflow_Bounds'Access,
         "Min lower bounds saturate in declaration order");
      Register_Routine
        (T, Test_Spacers'Access,
         "Spacers and Split_With_Spacers match segment gaps");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Layout");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Vertical_Length_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split (Area, (Length (3), Length (4), Fill));
   begin
      Assert (R'Length = 3, "three segments");
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 3),
              "first Length 3");
      Assert (R (2) = (X => 0, Y => 3, Width => 10, Height => 4),
              "second Length 4");
      Assert (R (3) = (X => 0, Y => 7, Width => 10, Height => 3),
              "Fill takes remaining 3");
   end Test_Vertical_Length_Fill;

   procedure Test_Horizontal_Percentage
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 2, Y => 1, Width => 20, Height => 5);
      R : constant Rect_Array :=
        Split
          (Area,
           (Percentage (25), Percentage (75)),
           Direction => Horizontal);
   begin
      Assert (R'Length = 2, "two segments");
      Assert (R (1) = (X => 2, Y => 1, Width => 5, Height => 5),
              "25 percent of 20 is 5");
      Assert (R (2) = (X => 7, Y => 1, Width => 15, Height => 5),
              "75 percent of 20 is 15");
   end Test_Horizontal_Percentage;

   procedure Test_Spacing_Fill_Remainder
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split
          (Area,
           (Fill, Fill, Fill),
           Direction => Vertical,
           Spacing   => 1);
   begin
      Assert (R'Length = 3, "three segments");
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 3),
              "usable 8, earliest Fill gets remainder cell");
      Assert (R (2) = (X => 0, Y => 4, Width => 10, Height => 3),
              "second Fill also gets remainder cell");
      Assert (R (3) = (X => 0, Y => 8, Width => 10, Height => 2),
              "last Fill gets floor share");
   end Test_Spacing_Fill_Remainder;

   procedure Test_Overflow_Saturates
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 1, Y => 2, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split (Area, (Length (6), Length (6), Length (6)));
   begin
      Assert (R (1) = (X => 1, Y => 2, Width => 10, Height => 6),
              "first gets 6");
      Assert (R (2) = (X => 1, Y => 8, Width => 10, Height => 4),
              "second saturates at remaining 4");
      Assert (R (3) = (X => 1, Y => 12, Width => 10, Height => 0),
              "third gets zero and position still advances");
   end Test_Overflow_Saturates;

   procedure Test_No_Fill_Leftover_Last
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split (Area, (Length (2), Length (3)));
   begin
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "first Length 2");
      Assert (R (2) = (X => 0, Y => 2, Width => 10, Height => 8),
              "last segment takes leftover 5");
   end Test_No_Fill_Leftover_Last;

   procedure Test_Fill_Weights
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 11);
      R : constant Rect_Array :=
        Split (Area, (Length (2), Fill (1), Fill (2)));
   begin
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Length 2");
      Assert (R (2) = (X => 0, Y => 2, Width => 10, Height => 3),
              "Fill weight 1 of remaining 9");
      Assert (R (3) = (X => 0, Y => 5, Width => 10, Height => 6),
              "Fill weight 2 of remaining 9");
   end Test_Fill_Weights;

   procedure Test_Ratio
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split (Area, (Ratio (1, 3), Fill));
   begin
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 3),
              "Ratio 1/3 of 10 floors to 3");
      Assert (R (2) = (X => 0, Y => 3, Width => 10, Height => 7),
              "Fill takes remaining 7");
   end Test_Ratio;

   procedure Test_Min_Max_Base
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      R_Min : constant Rect_Array :=
        Split (Area, (Min (5), Fill));
      R_Max : constant Rect_Array :=
        Split (Area, (Max (2), Fill));
   begin
      Assert (R_Min (1) = (X => 0, Y => 0, Width => 10, Height => 5),
              "Min 5 starts at 5");
      Assert (R_Min (2) = (X => 0, Y => 5, Width => 10, Height => 5),
              "Fill after Min takes 5");
      Assert (R_Max (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Max 2 starts at 2");
      Assert (R_Max (2) = (X => 0, Y => 2, Width => 10, Height => 8),
              "Fill after Max takes 8");
   end Test_Min_Max_Base;

   procedure Test_Zero_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Zero : constant Rect := (X => 3, Y => 4, Width => 0, Height => 0);
      R_Zero : constant Rect_Array :=
        Split (Zero, (Length (3), Fill));
      Flat : constant Rect := (X => 0, Y => 0, Width => 5, Height => 3);
      R_Gap : constant Rect_Array :=
        Split
          (Flat,
           (Length (1), Length (1)),
           Direction => Vertical,
           Spacing   => 5);
      No_W : constant Rect := (X => 2, Y => 7, Width => 0, Height => 4);
      R_No_W : constant Rect_Array :=
        Split
          (No_W,
           (Fill, Fill),
           Direction => Horizontal,
           Spacing   => 1);
   begin
      Assert (R_Zero (1) = (X => 3, Y => 4, Width => 0, Height => 0),
              "zero area first rect is zero-size at origin");
      Assert (R_Zero (2) = (X => 3, Y => 4, Width => 0, Height => 0),
              "zero area Fill is zero-size at origin");
      Assert (R_Gap (1) = (X => 0, Y => 0, Width => 5, Height => 0),
              "spacing above L clamps first start to 0");
      Assert (R_Gap (2) = (X => 0, Y => 3, Width => 5, Height => 0),
              "spacing above L clamps next start to L");
      Assert (R_No_W (1) = (X => 2, Y => 7, Width => 0, Height => 4),
              "zero width horizontal starts at X");
      Assert (R_No_W (2) = (X => 2, Y => 7, Width => 0, Height => 4),
              "zero width horizontal clamps at X");
   end Test_Zero_Area;

   procedure Test_Empty_And_Too_Many
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 0, Y => 0, Width => 10, Height => 10);
      Empty : constant Constraint_Array (1 .. 0) :=
        (others => (Kind => Length, Value => 0, Denom => 1));
      R_Empty : constant Rect_Array := Split (Area, Empty);
      Tall : constant Rect := (X => 0, Y => 0, Width => 10, Height => 16);
      At_Cap : constant Constraint_Array (1 .. 16) :=
        (others => Fill (1));
      R_Cap : constant Rect_Array :=
        Split (Tall, At_Cap);
      Over_Cap : constant Constraint_Array (1 .. 17) :=
        (others => Length (1));
      Raised : Boolean := False;
   begin
      Assert (R_Empty'Length = 0, "empty constraints return empty array");
      Assert (R_Cap'Length = 16, "Max_Constraints is allowed");
      Assert (R_Cap (16) = (X => 0, Y => 15, Width => 10, Height => 1),
              "sixteenth segment at last row");
      begin
         declare
            R : constant Rect_Array := Split (Area, Over_Cap);
         begin
            if R'Length > 0 then
               Raised := False;
            end if;
         end;
      exception
         when Constraint_Error =>
            Raised := True;
      end;
      Assert (Raised, "17 constraints raise Constraint_Error");
   end Test_Empty_And_Too_Many;

   procedure Test_Directions_Offsets
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect := (X => 5, Y => 7, Width => 10, Height => 6);
      R_V : constant Rect_Array :=
        Split
          (Area,
           (Length (2), Fill),
           Direction => Vertical);
      R_H : constant Rect_Array :=
        Split
          (Area,
           (Length (2), Fill),
           Direction => Horizontal);
   begin
      Assert (R_V (1) = (X => 5, Y => 7, Width => 10, Height => 2),
              "vertical keeps full width and Area.X");
      Assert (R_V (2) = (X => 5, Y => 9, Width => 10, Height => 4),
              "vertical offsets Y");
      Assert (R_H (1) = (X => 5, Y => 7, Width => 2, Height => 6),
              "horizontal keeps full height and Area.Y");
      Assert (R_H (2) = (X => 7, Y => 7, Width => 8, Height => 6),
              "horizontal offsets X");
   end Test_Directions_Offsets;

   procedure Test_Flex_Legacy_Start_End_Center
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      C    : constant Constraint_Array := (Length (2), Length (2));
      R_Leg : constant Rect_Array :=
        Split (Area, C, Flex_Mode => Legacy);
      R_St : constant Rect_Array :=
        Split (Area, C, Flex_Mode => Start);
      R_En : constant Rect_Array :=
        Split (Area, C, Flex_Mode => End_Align);
      R_Ce : constant Rect_Array :=
        Split (Area, C, Flex_Mode => Center);
   begin
      Assert (R_Leg (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Legacy first at 0 height 2");
      Assert (R_Leg (2) = (X => 0, Y => 2, Width => 10, Height => 8),
              "Legacy last takes leftover 6");
      Assert (R_St (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Start first at 0 height 2");
      Assert (R_St (2) = (X => 0, Y => 2, Width => 10, Height => 2),
              "Start second at 2 height 2");
      Assert (R_En (1) = (X => 0, Y => 6, Width => 10, Height => 2),
              "End_Align first shifted by leftover 6");
      Assert (R_En (2) = (X => 0, Y => 8, Width => 10, Height => 2),
              "End_Align second at 8 height 2");
      Assert (R_Ce (1) = (X => 0, Y => 3, Width => 10, Height => 2),
              "Center first at floor 6/2 = 3");
      Assert (R_Ce (2) = (X => 0, Y => 5, Width => 10, Height => 2),
              "Center second at 5 height 2");
   end Test_Flex_Legacy_Start_End_Center;

   procedure Test_Flex_Space_Between
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split
          (Area,
           (Length (2), Length (2)),
           Flex_Mode => Space_Between);
   begin
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Space_Between first at 0 height 2");
      Assert (R (2) = (X => 0, Y => 8, Width => 10, Height => 2),
              "Space_Between second at 8 height 2");
   end Test_Flex_Space_Between;

   procedure Test_Flex_Space_Around
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split
          (Area,
           (Length (2), Length (2)),
           Flex_Mode => Space_Around);
   begin
      Assert (R (1) = (X => 0, Y => 2, Width => 10, Height => 2),
              "Space_Around leading half-gap 2");
      Assert (R (2) = (X => 0, Y => 7, Width => 10, Height => 2),
              "Space_Around between gap 3 starts second at 7");
   end Test_Flex_Space_Around;

   procedure Test_Flex_Space_Evenly
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split
          (Area,
           (Length (2), Length (2)),
           Flex_Mode => Space_Evenly);
   begin
      Assert (R (1) = (X => 0, Y => 2, Width => 10, Height => 2),
              "Space_Evenly gap 2 before first");
      Assert (R (2) = (X => 0, Y => 6, Width => 10, Height => 2),
              "Space_Evenly second at 6 height 2");
   end Test_Flex_Space_Evenly;

   procedure Test_Flex_Space_Between_Three
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      R : constant Rect_Array :=
        Split
          (Area,
           (Length (1), Length (1), Length (1)),
           Flex_Mode => Space_Between);
   begin
      Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 1),
              "three items first at 0");
      Assert (R (2) = (X => 0, Y => 5, Width => 10, Height => 1),
              "earliest gap gets remainder, second at 5");
      Assert (R (3) = (X => 0, Y => 9, Width => 10, Height => 1),
              "third at 9 with trailing 0");
   end Test_Flex_Space_Between_Three;

   procedure Test_Flex_With_Fill
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
   begin
      for F in Flex loop
         declare
            R : constant Rect_Array :=
              Split
                (Area,
                 (Length (2), Fill),
                 Flex_Mode => F);
         begin
            Assert (R (1) = (X => 0, Y => 0, Width => 10, Height => 2),
                    "Fill zero leftover first at 0 height 2");
            Assert (R (2) = (X => 0, Y => 2, Width => 10, Height => 8),
                    "Fill zero leftover second at 2 height 8");
         end;
      end loop;
   end Test_Flex_With_Fill;

   procedure Test_Flex_Horizontal
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 5, Y => 7, Width => 10, Height => 6);
      C    : constant Constraint_Array := (Length (2), Length (2));
      R_En : constant Rect_Array :=
        Split
          (Area, C,
           Direction => Horizontal,
           Flex_Mode => End_Align);
      R_Ce : constant Rect_Array :=
        Split
          (Area, C,
           Direction => Horizontal,
           Flex_Mode => Center);
   begin
      Assert (R_En (1) = (X => 11, Y => 7, Width => 2, Height => 6),
              "horizontal End_Align first shifted by 6");
      Assert (R_En (2) = (X => 13, Y => 7, Width => 2, Height => 6),
              "horizontal End_Align second at 13");
      Assert (R_Ce (1) = (X => 8, Y => 7, Width => 2, Height => 6),
              "horizontal Center first at X + 3");
      Assert (R_Ce (2) = (X => 10, Y => 7, Width => 2, Height => 6),
              "horizontal Center second at 10");
   end Test_Flex_Horizontal;

   procedure Test_Flex_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 10);
      C    : constant Constraint_Array := (Length (2), Length (2));
      R_Bt : constant Rect_Array :=
        Split
          (Area, C, Spacing => 1, Flex_Mode => Space_Between);
      R_Ev : constant Rect_Array :=
        Split
          (Area, C, Spacing => 1, Flex_Mode => Space_Evenly);
      Tall : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 12);
      R_Ar : constant Rect_Array :=
        Split
          (Tall, C, Spacing => 2, Flex_Mode => Space_Around);
   begin
      Assert (R_Bt (1) = (X => 0, Y => 0, Width => 10, Height => 2),
              "Space_Between Spacing 1 first height 2");
      Assert (R_Bt (2) = (X => 0, Y => 8, Width => 10, Height => 2),
              "Space_Between gap 1 + 5 puts second at 8");
      Assert (R_Ev (1) = (X => 0, Y => 2, Width => 10, Height => 2),
              "Space_Evenly Spacing 1 first at 2");
      Assert (R_Ev (2) = (X => 0, Y => 7, Width => 10, Height => 2),
              "Space_Evenly includes Spacing so second at 7");
      Assert (R_Ar (1) = (X => 0, Y => 2, Width => 10, Height => 2),
              "Space_Around Spacing 2 leading half-gap 2");
      Assert (R_Ar (2) = (X => 0, Y => 9, Width => 10, Height => 2),
              "Space_Around between 3 + Spacing 2 starts at 9");
   end Test_Flex_Spacing;

   procedure Test_Priority_Order
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      R_Len_Pct : constant Rect_Array :=
        Split
          (Area,
           (Percentage (25), Length (25)),
           Direction => Horizontal);
      R_Min_Len : constant Rect_Array :=
        Split
          (Area,
           (Min (10), Length (1000)),
           Direction => Horizontal);
      R_Len_Max : constant Rect_Array :=
        Split
          (Area,
           (Length (25), Max (0)),
           Direction => Horizontal);
      R_Min : constant Rect_Array :=
        Split
          (Area,
           (Min (25), Length (25), Max (25)),
           Direction => Horizontal);
      R_Max : constant Rect_Array :=
        Split
          (Area,
           (Max (25), Length (25), Min (25)),
           Direction => Horizontal);
   begin
      Assert (R_Len_Pct (1).Width = 75
              and then R_Len_Pct (2).X = 75
              and then R_Len_Pct (2).Width = 25,
              "Length takes 25 before Percentage gets leftover");
      Assert (R_Min_Len (1).Width = 10
              and then R_Min_Len (2).X = 10
              and then R_Min_Len (2).Width = 90,
              "Min lower bound precedes Length");
      Assert (R_Len_Max (1).Width = 100
              and then R_Len_Max (1).X = 0
              and then R_Len_Max (2).X = 100
              and then R_Len_Max (2).Width = 0,
              "Max upper bound sends leftover to first Length");
      Assert (R_Min (1).Width = 50
              and then R_Min (2).X = 50
              and then R_Min (2).Width = 25
              and then R_Min (3).X = 75
              and then R_Min (3).Width = 25,
              "Min absorbs leftover before Length");
      Assert (R_Max (1).Width = 25
              and then R_Max (2).X = 25
              and then R_Max (2).Width = 25
              and then R_Max (3).X = 50
              and then R_Max (3).Width = 50,
              "Min after Max still absorbs leftover");
   end Test_Priority_Order;

   procedure Test_Min_Max_Bounds_Nonlegacy
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      R_Min_Only : constant Rect_Array :=
        Split
          (Area, (1 => Min (50)),
           Direction => Horizontal, Flex_Mode => Start);
      R_Max_Only : constant Rect_Array :=
        Split
          (Area, (1 => Max (50)),
           Direction => Horizontal, Flex_Mode => Start);
      R_Min_Len : constant Rect_Array :=
        Split
          (Area, (Min (10), Length (10)),
           Direction => Horizontal, Flex_Mode => Start);
      R_All : constant Rect_Array :=
        Split
          (Area, (Min (25), Length (25), Max (25)),
           Direction => Horizontal, Flex_Mode => Start);
      R_Min_Max : constant Rect_Array :=
        Split
          (Area, (Min (10), Max (20)),
           Direction => Horizontal, Flex_Mode => Start);
   begin
      Assert (R_Min_Only (1).Width = 100,
              "Start Min grows to fill entire main axis");
      Assert (R_Max_Only (1).Width = 50
              and then R_Max_Only (1).X = 0,
              "Start Max stays at its upper bound");
      Assert (R_Min_Len (1).Width = 90
              and then R_Min_Len (2).X = 90
              and then R_Min_Len (2).Width = 10,
              "Start Min grows around Length");
      Assert (R_All (1).Width = 50
              and then R_All (2).X = 50
              and then R_All (2).Width = 25
              and then R_All (3).X = 75
              and then R_All (3).Width = 25,
              "Start Min plus Length plus Max matches priorities");
      Assert (R_Min_Max (1).Width = 80
              and then R_Min_Max (2).X = 80
              and then R_Min_Max (2).Width = 20,
              "Start Min fills around Max preferred size");
   end Test_Min_Max_Bounds_Nonlegacy;

   procedure Test_Percentage_Ratio_Rounding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area10 : constant Rect :=
        (X => 0, Y => 0, Width => 10, Height => 1);
      Area2 : constant Rect :=
        (X => 0, Y => 0, Width => 2, Height => 1);
      Area4 : constant Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      R_Ratio_Fill : constant Rect_Array :=
        Split
          (Area10, (Ratio (1, 4), Fill),
           Direction => Horizontal);
      R_Ratio_Pair : constant Rect_Array :=
        Split
          (Area10, (Ratio (1, 4), Ratio (1, 2)),
           Direction => Horizontal);
      R_Ratio_Big : constant Rect_Array :=
        Split
          (Area10, (1 => Ratio (3, 2)),
           Direction => Horizontal, Flex_Mode => Start);
      R_Ratio_Zero : constant Rect_Array :=
        Split
          (Area10, (Ratio (0, 1), Fill),
           Direction => Horizontal);
      R_Pct_Half : constant Rect_Array :=
        Split
          (Area2, (Percentage (25), Percentage (0)),
           Direction => Horizontal);
      R_Pct_Third : constant Rect_Array :=
        Split
          (Area4, (Percentage (33), Percentage (33)),
           Direction => Horizontal);
   begin
      Assert (R_Ratio_Fill (1).Width = 3
              and then R_Ratio_Fill (2).X = 3
              and then R_Ratio_Fill (2).Width = 7,
              "Ratio 1/4 of 10 rounds half-up to 3");
      Assert (R_Ratio_Pair (1).Width = 3
              and then R_Ratio_Pair (2).X = 3
              and then R_Ratio_Pair (2).Width = 7,
              "Ratio pair rounds targets then Legacy stretches last");
      Assert (R_Ratio_Big (1).Width = 10,
              "Ratio numerator above denominator clamps to area");
      Assert (R_Ratio_Zero (1).Width = 0
              and then R_Ratio_Zero (2).X = 0
              and then R_Ratio_Zero (2).Width = 10,
              "Ratio zero leaves all space to Fill");
      Assert (R_Pct_Half (1).Width = 1
              and then R_Pct_Half (2).X = 1
              and then R_Pct_Half (2).Width = 1,
              "Percentage 25 of 2 rounds half-up to 1");
      Assert (R_Pct_Third (1).Width = 1
              and then R_Pct_Third (2).X = 1
              and then R_Pct_Third (2).Width = 3,
              "Percentage 33 of 4 rounds to 1 and Legacy stretches");
   end Test_Percentage_Ratio_Rounding;

   procedure Test_Fill_Zero_Weights
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Zero_Fill : constant Constraint :=
        (Kind => Fill, Value => 0, Denom => 1);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      R_Mixed : constant Rect_Array :=
        Split
          (Area, (Zero_Fill, Fill (1), Zero_Fill),
           Direction => Horizontal);
      R_All_Zero : constant Rect_Array :=
        Split
          (Area, (Zero_Fill, Length (1), Zero_Fill),
           Direction => Horizontal);
      R_With_Min : constant Rect_Array :=
        Split
          (Area, (Zero_Fill, Min (20)),
           Direction => Horizontal);
      Area1 : constant Rect :=
        (X => 0, Y => 0, Width => 1, Height => 1);
      Area2 : constant Rect :=
        (X => 0, Y => 0, Width => 2, Height => 1);
      R_Odd : constant Rect_Array :=
        Split
          (Area1, (Zero_Fill, Fill (1), Fill (1)),
           Direction => Horizontal);
      R_Two_Rem : constant Rect_Array :=
        Split
          (Area2,
           (Zero_Fill, Fill (1), Fill (1), Fill (1)),
           Direction => Horizontal);
      R_Len_Odd : constant Rect_Array :=
        Split
          (Area2,
           (Length (1), Zero_Fill, Fill (1), Fill (1)),
           Direction => Horizontal);
   begin
      Assert (R_Mixed (1).Width = 0
              and then R_Mixed (2).X = 0
              and then R_Mixed (2).Width = 100
              and then R_Mixed (3).X = 100
              and then R_Mixed (3).Width = 0,
              "zero Fill weight gets no share beside positive weight");
      Assert (R_All_Zero (1).Width = 50
              and then R_All_Zero (2).X = 50
              and then R_All_Zero (2).Width = 1
              and then R_All_Zero (3).X = 51
              and then R_All_Zero (3).Width = 49,
              "all-zero Fills split equally with earliest remainder");
      Assert (R_With_Min (1).Width = 80
              and then R_With_Min (2).X = 80
              and then R_With_Min (2).Width = 20,
              "zero weight Fill still takes space left by Min");
      Assert (R_Odd (1).Width = 0
              and then R_Odd (2).X = 0
              and then R_Odd (2).Width = 1
              and then R_Odd (3).X = 1
              and then R_Odd (3).Width = 0,
              "odd remainder skips zero-weight Fill");
      Assert (R_Two_Rem (1).Width = 0
              and then R_Two_Rem (2).X = 0
              and then R_Two_Rem (2).Width = 1
              and then R_Two_Rem (3).X = 1
              and then R_Two_Rem (3).Width = 1
              and then R_Two_Rem (4).X = 2
              and then R_Two_Rem (4).Width = 0,
              "two remainder cells go to earliest positive Fills");
      Assert (R_Len_Odd (1).Width = 1
              and then R_Len_Odd (2).Width = 0
              and then R_Len_Odd (3).X = 1
              and then R_Len_Odd (3).Width = 1
              and then R_Len_Odd (4).Width = 0,
              "Length leaves odd remainder for positive Fill only");
   end Test_Fill_Zero_Weights;

   procedure Test_Legacy_Absorber_Priority
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      R_Ratio : constant Rect_Array :=
        Split
          (Area,
           (Length (25), Ratio (1, 4), Percentage (25)),
           Direction => Horizontal);
      R_Max_Max : constant Rect_Array :=
        Split
          (Area, (Max (25), Max (25)),
           Direction => Horizontal);
      R_Len_Max : constant Rect_Array :=
        Split
          (Area, (Length (0), Max (10)),
           Direction => Horizontal);
      R_Max_Pct : constant Rect_Array :=
        Split
          (Area, (Max (0), Percentage (20)),
           Direction => Horizontal);
   begin
      Assert (R_Ratio (1).Width = 25
              and then R_Ratio (2).X = 25
              and then R_Ratio (2).Width = 50
              and then R_Ratio (3).X = 75
              and then R_Ratio (3).Width = 25,
              "Legacy leftover goes to weakest Ratio, not last");
      Assert (R_Max_Max (1).Width = 25
              and then R_Max_Max (2).X = 25
              and then R_Max_Max (2).Width = 75,
              "all Max at upper cap fall back to last segment");
      Assert (R_Len_Max (1).Width = 90
              and then R_Len_Max (1).X = 0
              and then R_Len_Max (2).X = 90
              and then R_Len_Max (2).Width = 10,
              "capped Max is ineligible so earlier Length absorbs");
      Assert (R_Max_Pct (1).Width = 0
              and then R_Max_Pct (2).X = 0
              and then R_Max_Pct (2).Width = 100,
              "Max upper cap zero makes Percentage absorb leftover");
   end Test_Legacy_Absorber_Priority;

   procedure Test_Relative_Base_With_Spacing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 20, Height => 1);
      R_Pct : constant Rect_Array :=
        Split
          (Area, (Percentage (25), Fill),
           Direction => Horizontal, Spacing => 4);
      R_Ratio : constant Rect_Array :=
        Split
          (Area, (Ratio (1, 4), Fill),
           Direction => Horizontal, Spacing => 4);
   begin
      Assert (R_Pct (1).Width = 5
              and then R_Pct (2).X = 9
              and then R_Pct (2).Width = 11,
              "Percentage uses full width 20, not usable 16");
      Assert (R_Ratio (1).Width = 5
              and then R_Ratio (2).X = 9
              and then R_Ratio (2).Width = 11,
              "Ratio uses full width 20, not usable 16");
   end Test_Relative_Base_With_Spacing;

   procedure Test_Min_Overflow_Bounds
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 3, Height => 1);
      R_Legacy : constant Rect_Array :=
        Split
          (Area, (Min (2), Min (2)),
           Direction => Horizontal, Flex_Mode => Legacy);
      R_Start : constant Rect_Array :=
        Split
          (Area, (Min (2), Min (2)),
           Direction => Horizontal, Flex_Mode => Start);
      Area100 : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      R_Len_Min : constant Rect_Array :=
        Split
          (Area100, (Min (20), Length (1), Length (100)),
           Direction => Horizontal, Flex_Mode => Start);
   begin
      Assert (R_Legacy (1).Width = 2
              and then R_Legacy (2).X = 2
              and then R_Legacy (2).Width = 1,
              "Min bounds saturate left to right under Legacy");
      Assert (R_Start (1).Width = 2
              and then R_Start (2).X = 2
              and then R_Start (2).Width = 1,
              "Min bounds saturate left to right under Start");
      Assert (R_Len_Min (1).Width = 20
              and then R_Len_Min (2).X = 20
              and then R_Len_Min (2).Width = 1
              and then R_Len_Min (3).X = 21
              and then R_Len_Min (3).Width = 79,
              "Min precedes Length and short Length fits before long");
   end Test_Min_Overflow_Bounds;

   procedure Test_Spacers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Rect :=
        (X => 0, Y => 0, Width => 100, Height => 1);
      C : constant Constraint_Array := (Length (10), Length (10));
      S_Leg : constant Rect_Array :=
        Spacers (Area, C, Direction => Horizontal, Flex_Mode => Legacy);
      S_Start : constant Rect_Array :=
        Spacers (Area, C, Direction => Horizontal, Flex_Mode => Start);
      S_Center : constant Rect_Array :=
        Spacers (Area, C, Direction => Horizontal, Flex_Mode => Center);
      S_Between : constant Rect_Array :=
        Spacers
          (Area, C, Direction => Horizontal,
           Flex_Mode => Space_Between);
      S_Around : constant Rect_Array :=
        Spacers
          (Area, C, Direction => Horizontal,
           Flex_Mode => Space_Around);
      S_End : constant Rect_Array :=
        Spacers
          (Area, C, Direction => Horizontal, Spacing => 5,
           Flex_Mode => End_Align);
      Empty : constant Constraint_Array (1 .. 0) :=
        [others => (Kind => Length, Value => 0, Denom => 1)];
      S_Empty : constant Rect_Array := Spacers (Area, Empty);
      Seg_Out : Rect_Array (1 .. 2);
      Sp_Out : Rect_Array (1 .. 3);
   begin
      Split_With_Spacers
        (Area, C, Direction => Horizontal, Flex_Mode => Start,
         Segments => Seg_Out, Spacer_Rects => Sp_Out);
      Assert (S_Leg'Length = 3, "N + 1 spacers");
      Assert (S_Leg (1).X = 0 and then S_Leg (1).Width = 0
              and then S_Leg (2).X = 10
              and then S_Leg (2).Width = 0
              and then S_Leg (3).X = 100
              and then S_Leg (3).Width = 0,
              "Legacy spacers are empty gaps at boundaries");
      Assert (S_Start (1).X = 0 and then S_Start (1).Width = 0
              and then S_Start (2).X = 10 and then S_Start (2).Width = 0
              and then S_Start (3).X = 20
              and then S_Start (3).Width = 80,
              "Start trailing spacer takes leftover");
      Assert (S_Center (1).X = 0 and then S_Center (1).Width = 40
              and then S_Center (2).X = 50
              and then S_Center (2).Width = 0
              and then S_Center (3).X = 60
              and then S_Center (3).Width = 40,
              "Center splits leftover into leading and trailing spacers");
      Assert (S_Between (2).X = 10
              and then S_Between (2).Width = 80
              and then S_Between (1).Width = 0
              and then S_Between (3).Width = 0,
              "Space_Between puts leftover in middle spacer");
      Assert (S_Around (1).Width = 20
              and then S_Around (2).X = 30
              and then S_Around (2).Width = 40
              and then S_Around (3).X = 80
              and then S_Around (3).Width = 20,
              "Space_Around half gaps form spacers");
      Assert (S_End (1).Width = 75
              and then S_End (2).X = 85
              and then S_End (2).Width = 5
              and then S_End (3).X = 100
              and then S_End (3).Width = 0,
              "End_Align leading spacer plus Spacing gap");
      Assert (S_Empty'Length = 1
              and then S_Empty (1) = Area,
              "zero constraints yields one full-area spacer");
      Assert (Seg_Out (1) = (X => 0, Y => 0, Width => 10, Height => 1)
              and then Seg_Out (2) = (X => 10, Y => 0, Width => 10,
                                      Height => 1),
              "Split_With_Spacers returns segments");
      Assert (Sp_Out = S_Start,
              "Split_With_Spacers spacers match Spacers");
   end Test_Spacers;
end Test_Layout;
