package body Tui.Layout is

   use Tui.Geometry;

   subtype Long_Nat is Long_Long_Integer range 0 .. Long_Long_Integer'Last;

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

   --  floor (A * B / C), saturated at Cap, without overflowing 64-bit
   --  intermediates. C is positive; all arguments and the result are
   --  nonnegative.
   function Mul_Div_Clamped
     (A, B, C, Cap : Long_Nat) return Long_Nat;

   function Mul_Div_Clamped
     (A, B, C, Cap : Long_Nat) return Long_Nat
   is
      Q : Long_Nat := 0;
      R : Long_Nat := 0;
      T : Long_Nat;
   begin
      if A = 0 or else B = 0 or else Cap = 0 then
         return 0;
      end if;
      for Bit in reverse 0 .. 62 loop
         T := 2 * R;
         if (B / (Long_Nat (2) ** Bit)) mod 2 = 1 then
            T := T + A;
         end if;
         Q := 2 * Q + T / C;
         R := T mod C;
         if Q >= Cap then
            return Cap;
         end if;
      end loop;
      return Q;
   end Mul_Div_Clamped;

   --  A Fill whose public Value is zero is treated as weight 1.
   function Fill_Weight (C : Constraint) return Long_Nat is
     (if C.Value = 0 then 1 else Long_Nat (C.Value));

   function Split
     (Area        : Rect;
      Constraints : Constraint_Array;
      Direction   : Tui.Layout.Direction := Vertical;
      Spacing     : Natural := 0;
      Flex_Mode   : Flex := Legacy) return Rect_Array
   is
      N : constant Natural := Constraints'Length;
   begin
      if N > Max_Constraints then
         raise Constraint_Error with
           "Tui.Layout.Split: too many constraints";
      end if;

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
               Sizes : array (1 .. N) of Natural := [others => 0];
               Remaining : Long_Nat := Usable;
               Leftover : Long_Nat := 0;
            begin
               --  Initial left-to-right allocation, capped by remaining.
               for I in 1 .. N loop
                  declare
                     C : constant Constraint :=
                       Constraints (Constraints'First + I - 1);
                     Desired : Long_Nat := 0;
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
                        Sizes (I) := Natural (Alloc);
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
                        declare
                           C : constant Constraint :=
                             Constraints (Constraints'First + I - 1);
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
                           Part : Long_Nat;
                        begin
                           for I in 1 .. N loop
                              declare
                                 C : constant Constraint :=
                                   Constraints
                                     (Constraints'First + I - 1);
                              begin
                                 if C.Kind = Fill then
                                    Part := Mul_Div_Clamped
                                      (Remaining, Fill_Weight (C),
                                       Total_Weight, Remaining);
                                    Sizes (I) :=
                                      Sizes (I) + Natural (Part);
                                    Assigned := Assigned + Part;
                                 end if;
                              end;
                           end loop;
                           declare
                              Leftover : Natural :=
                                Natural (Remaining - Assigned);
                           begin
                              for I in 1 .. N loop
                                 exit when Leftover = 0;
                                 declare
                                    C : constant Constraint :=
                                      Constraints
                                        (Constraints'First + I - 1);
                                 begin
                                    if C.Kind = Fill then
                                       Sizes (I) := Sizes (I) + 1;
                                       Leftover := Leftover - 1;
                                    end if;
                                 end;
                              end loop;
                           end;
                        end;
                     else
                        if Flex_Mode = Legacy then
                           Sizes (N) :=
                             Sizes (N) + Natural (Remaining);
                        else
                           Leftover := Remaining;
                        end if;
                     end if;
                  end;
               end if;

               declare
                  --  Extra space inserted before segment I (0-based index;
                  --  Segment 1 corresponds to Before (0)). Normal Spacing is
                  --  added separately between segments.
                  Before : array (0 .. Max_Constraints) of Long_Nat :=
                    [others => 0];
                  Offset    : Long_Nat;
                  Start_Pos : Long_Nat;
               begin
                  case Flex_Mode is
                     when Legacy | Start =>
                        null;
                     when End_Align =>
                        Before (0) := Leftover;
                     when Center =>
                        Before (0) := Leftover / 2;
                     when Space_Between =>
                        if N > 1 then
                           declare
                              Base : constant Long_Nat :=
                                Leftover / Long_Nat (N - 1);
                              Rem_Cells : constant Long_Nat :=
                                Leftover mod Long_Nat (N - 1);
                           begin
                              for I in 1 .. N - 1 loop
                                 Before (I) := Base
                                   + (if Long_Nat (I - 1) < Rem_Cells
                                      then 1 else 0);
                              end loop;
                           end;
                        end if;
                     when Space_Around =>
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
                              Half (K) := Unit
                                + (if Long_Nat (K) < Rem_Cells
                                   then 1 else 0);
                           end loop;
                           Before (0) := Half (0);
                           for I in 1 .. N - 1 loop
                              Before (I) := Half (2 * I - 1)
                                + Half (2 * I);
                           end loop;
                        end;
                     when Space_Evenly =>
                        declare
                           Total : constant Long_Nat := N64 + 1;
                           Base  : constant Long_Nat :=
                             Leftover / Total;
                           Rem_Cells : constant Long_Nat :=
                             Leftover mod Total;
                        begin
                           for I in 0 .. N - 1 loop
                              Before (I) := Base
                                + (if Long_Nat (I) < Rem_Cells
                                   then 1 else 0);
                           end loop;
                        end;
                  end case;

                  Offset := Before (0);
                  for I in 1 .. N loop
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
                        Offset := Offset + Long_Nat (Sizes (I))
                          + Long_Nat (Spacing) + Before (I);
                     end if;
                  end loop;
               end;
            end;
         end if;
      end return;
   end Split;

end Tui.Layout;
