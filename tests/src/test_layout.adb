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
         "Min and Max are base size constraints");
      Register_Routine
        (T, Test_Zero_Area'Access,
         "Zero area and spacing saturation");
      Register_Routine
        (T, Test_Empty_And_Too_Many'Access,
         "Empty constraints and Max_Constraints cap");
      Register_Routine
        (T, Test_Directions_Offsets'Access,
         "Horizontal and vertical offsets keep full cross extent");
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
end Test_Layout;
