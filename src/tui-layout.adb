package body Tui.Layout is

   pragma SPARK_Mode (On);

   use Tui.Geometry;

   subtype Long_Nat is Long_Long_Integer range 0 .. Long_Long_Integer'Last;

   Natural_Max    : constant Long_Nat := Long_Nat (Natural'Last);
   Coordinate_Max : constant Long_Nat := Long_Nat (Coordinate'Last);

   function Length (Cells : Natural) return Constraint is
     ((Kind => Length, Value => Cells, Denom => 1));

   function Percentage (Percent : Natural) return Constraint is
     ((Kind => Percentage, Value => Percent, Denom => 1));

   function Min (Cells : Natural) return Constraint is
     ((Kind => Min, Value => Cells, Denom => 1));

   function Max (Cells : Natural) return Constraint is
     ((Kind => Max, Value => Cells, Denom => 1));

   function Ratio
     (Numerator   : Natural;
      Denominator : Positive) return Constraint
   is
     ((Kind => Ratio, Value => Numerator, Denom => Denominator));

   function Fill (Weight : Positive := 1) return Constraint is
     ((Kind => Fill, Value => Weight, Denom => 1));

   --  floor (A * B / C), saturated at Cap. Callers bound A and B by
   --  Natural'Last, so the 64-bit product A * B cannot overflow; C is
   --  positive. The result never exceeds Cap.
   function Mul_Div_Clamped
     (A, B, C, Cap : Long_Nat) return Long_Nat
   with Pre =>
     A <= Natural_Max
     and then B <= Natural_Max
     and then C >= 1
     and then Cap <= Natural_Max,
     Post => Mul_Div_Clamped'Result <= Cap;

   function Mul_Div_Clamped
     (A, B, C, Cap : Long_Nat) return Long_Nat
   is
      P : Long_Nat;
      Q : Long_Nat;
   begin
      if A = 0 or else B = 0 or else Cap = 0 then
         return 0;
      end if;
      pragma Assert (A * B <= Long_Nat'Last);
      P := A * B;
      Q := P / C;
      if Q >= Cap then
         return Cap;
      end if;
      return Q;
   end Mul_Div_Clamped;

   --  A Fill whose public Value is zero is treated as weight 1.
   function Fill_Weight (C : Constraint) return Long_Nat is
     (if C.Value = 0 then 1 else Long_Nat (C.Value))
   with Post =>
     Fill_Weight'Result >= 1
     and then Fill_Weight'Result <= Natural_Max;

   function Split_Impl
     (Area        : Rect;
      Constraints : Constraint_Array;
      Direction   : Tui.Layout.Direction := Vertical;
      Spacing     : Natural := 0;
      Flex_Mode   : Flex := Legacy) return Rect_Array
   with Pre =>
     Constraints'First >= Positive'First
     and then Constraints'Last <= Positive'Last
     and then Constraints'Length <= Max_Constraints
     and then
     Natural (Area.X) <= Natural'Last - Natural (Area.Width)
     and then
     Natural (Area.Y) <= Natural'Last - Natural (Area.Height);

   function Split_Impl
     (Area        : Rect;
      Constraints : Constraint_Array;
      Direction   : Tui.Layout.Direction := Vertical;
      Spacing     : Natural := 0;
      Flex_Mode   : Flex := Legacy) return Rect_Array
   is
      N     : constant Natural := Constraints'Length;
      First : constant Positive := Constraints'First;
   begin
      return Result : Rect_Array (1 .. N) do
         if N > 0 then
            declare
               L : constant Long_Nat :=
                 Long_Nat
                   (if Direction = Horizontal
                    then Natural (Area.Width)
                    else Natural (Area.Height));
               N64 : constant Long_Nat := Long_Nat (N);
               Gap_Total : constant Long_Nat :=
                 Long_Nat (Spacing) * (N64 - 1);
               Usable : constant Long_Nat :=
                 (if L > Gap_Total then L - Gap_Total else 0);
               Sizes : array (1 .. N) of Long_Nat := [others => 0];
               Remaining : Long_Nat := Usable;
               Total_Sizes : Long_Nat := 0;
               Leftover : Long_Nat := 0;
            begin
               --  Initial left-to-right allocation, capped by remaining.
               for I in 1 .. N loop
                  pragma Loop_Invariant (Total_Sizes <= Usable);
                  pragma Loop_Invariant
                    (Remaining = Usable - Total_Sizes);
                  pragma Loop_Invariant
                    (for all J in 1 .. N =>
                       Sizes (J) <= Total_Sizes);
                  declare
                     C : constant Constraint :=
                       Constraints (First + (I - 1));
                     Desired : Long_Nat;
                  begin
                     case C.Kind is
                        when Length | Min | Max =>
                           Desired := Long_Nat (C.Value);
                        when Percentage =>
                           Desired := Mul_Div_Clamped
                             (Usable, Long_Nat (C.Value), 100, Usable);
                        when Ratio =>
                           Desired := Mul_Div_Clamped
                             (Usable, Long_Nat (C.Value),
                              Long_Nat (C.Denom), Usable);
                        when Fill =>
                           Desired := 0;
                     end case;
                     declare
                        Alloc : constant Long_Nat :=
                          (if Desired < Remaining
                           then Desired else Remaining);
                     begin
                        Sizes (I) := Alloc;
                        Total_Sizes := Total_Sizes + Alloc;
                        Remaining := Remaining - Alloc;
                     end;
                  end;
               end loop;

               if Remaining > 0 then
                  declare
                     Fill_Count : Natural := 0;
                     Total_Weight : Long_Nat := 0;
                  begin
                     for I in 1 .. N loop
                        pragma Loop_Invariant (Fill_Count <= I);
                        pragma Loop_Invariant
                          (Total_Weight >= Long_Nat (Fill_Count));
                        pragma Loop_Invariant
                          (Total_Weight <=
                             Long_Nat (Fill_Count) * Natural_Max);
                        declare
                           C : constant Constraint :=
                             Constraints (First + (I - 1));
                        begin
                           if C.Kind = Fill then
                              Fill_Count := Fill_Count + 1;
                              Total_Weight :=
                                Total_Weight + Fill_Weight (C);
                           end if;
                        end;
                     end loop;

                     if Fill_Count > 0 then
                        declare
                           Assigned : Long_Nat := 0;
                        begin
                           for I in 1 .. N loop
                              pragma Loop_Invariant (Assigned <= Remaining);
                              pragma Loop_Invariant (Total_Sizes <= Usable);
                              pragma Loop_Invariant
                                (Total_Sizes + Remaining - Assigned =
                                   Usable);
                              pragma Loop_Invariant
                                (for all J in 1 .. N =>
                                   Sizes (J) <= Total_Sizes);
                              declare
                                 C : constant Constraint :=
                                   Constraints (First + (I - 1));
                              begin
                                 if C.Kind = Fill then
                                    declare
                                       Raw : constant Long_Nat :=
                                         Mul_Div_Clamped
                                           (Remaining, Fill_Weight (C),
                                            Total_Weight, Remaining);
                                       Part : constant Long_Nat :=
                                         Long_Nat'Min
                                           (Raw, Remaining - Assigned);
                                    begin
                                       Sizes (I) := Part;
                                       Total_Sizes := Total_Sizes + Part;
                                       Assigned := Assigned + Part;
                                    end;
                                 end if;
                              end;
                           end loop;
                           declare
                              Remaining_Fill : Long_Nat :=
                                Remaining - Assigned;
                           begin
                              for I in 1 .. N loop
                                 pragma Loop_Invariant (Total_Sizes <= Usable);
                                 pragma Loop_Invariant
                                   (Total_Sizes + Remaining_Fill =
                                      Usable);
                                 pragma Loop_Invariant
                                   (for all J in 1 .. N =>
                                      Sizes (J) <= Total_Sizes);
                                 exit when Remaining_Fill = 0;
                                 declare
                                    C : constant Constraint :=
                                      Constraints (First + (I - 1));
                                 begin
                                    if C.Kind = Fill then
                                       Sizes (I) := Sizes (I) + 1;
                                       Total_Sizes := Total_Sizes + 1;
                                       Remaining_Fill := Remaining_Fill - 1;
                                    end if;
                                 end;
                              end loop;
                           end;
                        end;
                     else
                        if Flex_Mode = Legacy then
                           Sizes (N) := Sizes (N) + Remaining;
                        else
                           Leftover := Remaining;
                        end if;
                     end if;
                  end;
               end if;

               pragma Assert (Leftover <= Usable);
               pragma Assert (Usable <= L);
               pragma Assert (L <= Coordinate_Max);
               pragma Assert
                 (for all J in 1 .. N => Sizes (J) <= Usable);

               declare
                  --  Extra space inserted before segment I (0-based index;
                  --  Segment 1 corresponds to Before (0)). Normal Spacing
                  --  is added separately between segments.
                  Before : array (0 .. Max_Constraints) of Long_Nat :=
                    [others => 0];
                  Before_Cap : constant Long_Nat := 4 * L + 4;
                  Offset    : Long_Nat;
                  Start_Pos : Long_Nat;
               begin
                  case Flex_Mode is
                     when Legacy | Start =>
                        null;
                     when End_Align =>
                        Before (0) :=
                          Long_Nat'Min (Leftover, Before_Cap);
                     when Center =>
                        Before (0) :=
                          Long_Nat'Min (Leftover / 2, Before_Cap);
                     when Space_Between =>
                        Before (0) := 0;
                        if N > 1 then
                           declare
                              Base : constant Long_Nat :=
                                Leftover / Long_Nat (N - 1);
                              Rem_Cells : constant Long_Nat :=
                                Leftover mod Long_Nat (N - 1);
                           begin
                              for I in 1 .. N - 1 loop
                                 pragma Loop_Invariant
                                   (for all K in 0 .. Max_Constraints =>
                                      Before (K) <= Before_Cap);
                                 Before (I) :=
                                   Long_Nat'Min
                                     (Base
                                      + (if Long_Nat (I - 1) < Rem_Cells
                                         then 1 else 0),
                                      Before_Cap);
                              end loop;
                           end;
                        end if;
                     when Space_Around =>
                        Before (0) := 0;
                        declare
                           Total : constant Long_Nat := 2 * N64;
                           Unit  : constant Long_Nat :=
                             Leftover / Total;
                           Rem_Cells : constant Long_Nat :=
                             Leftover mod Total;
                           Half  : array (0 .. 2 * Max_Constraints - 1)
                             of Long_Nat := [others => 0];
                        begin
                           for K in 0 .. 2 * N - 1 loop
                              pragma Loop_Invariant
                                (for all H in 0 .. 2 * Max_Constraints - 1
                                 => Half (H) <= Before_Cap);
                              Half (K) :=
                                Long_Nat'Min
                                  (Unit
                                   + (if Long_Nat (K) < Rem_Cells
                                      then 1 else 0),
                                   Before_Cap);
                           end loop;
                           Before (0) :=
                             Long_Nat'Min (Half (0), Before_Cap);
                           for I in 1 .. N - 1 loop
                              pragma Loop_Invariant
                                (for all K in 0 .. Max_Constraints =>
                                   Before (K) <= Before_Cap);
                              Before (I) :=
                                Long_Nat'Min
                                  (Half (2 * I - 1) + Half (2 * I),
                                   Before_Cap);
                           end loop;
                        end;
                     when Space_Evenly =>
                        Before (0) := 0;
                        declare
                           Total : constant Long_Nat := N64 + 1;
                           Base  : constant Long_Nat :=
                             Leftover / Total;
                           Rem_Cells : constant Long_Nat :=
                             Leftover mod Total;
                        begin
                           for I in 0 .. N - 1 loop
                              pragma Loop_Invariant
                                (for all K in 0 .. Max_Constraints =>
                                   Before (K) <= Before_Cap);
                              Before (I) :=
                                Long_Nat'Min
                                  (Base
                                   + (if Long_Nat (I) < Rem_Cells
                                      then 1 else 0),
                                   Before_Cap);
                           end loop;
                        end;
                  end case;

                  pragma Assert
                    (for all K in 0 .. Max_Constraints =>
                       Before (K) <= Before_Cap);

                  Offset := Before (0);
                  for I in 1 .. N loop
                     pragma Loop_Invariant
                       (Offset <=
                          Long_Nat (I - 1)
                            * (6 * Coordinate_Max + 4)
                          + Before_Cap);
                     Start_Pos := (if Offset > L then L else Offset);
                     if Direction = Horizontal then
                        Result (I) :=
                          (X => Area.X + Coordinate (Start_Pos),
                           Y => Area.Y,
                           Width => Coordinate (Sizes (I)),
                           Height => Area.Height);
                     else
                        Result (I) :=
                          (X => Area.X,
                           Y => Area.Y + Coordinate (Start_Pos),
                           Width => Area.Width,
                           Height => Coordinate (Sizes (I)));
                     end if;
                     if I < N then
                        Offset := Offset + Sizes (I)
                          + Long_Nat (Spacing) + Before (I);
                     end if;
                  end loop;
               end;
            end;
         end if;
      end return;
   end Split_Impl;

   function Split
     (Area        : Rect;
      Constraints : Constraint_Array;
      Direction   : Tui.Layout.Direction := Vertical;
      Spacing     : Natural := 0;
      Flex_Mode   : Flex := Legacy) return Rect_Array
   is
      pragma SPARK_Mode (Off);
   begin
      if Constraints'Length > Max_Constraints then
         raise Constraint_Error with
           "Tui.Layout.Split: too many constraints";
      end if;
      return Split_Impl (Area, Constraints, Direction, Spacing, Flex_Mode);
   end Split;

end Tui.Layout;
