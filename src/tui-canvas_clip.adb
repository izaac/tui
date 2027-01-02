package body Tui.Canvas_Clip is

   function Floor_To_Int (X : Long_Long_Float)
      return Long_Long_Integer
   is
      N : constant Long_Long_Integer := Long_Long_Integer (X);
   begin
      if Long_Long_Float (N) > X
        and then N > Long_Long_Integer'First
      then
         return N - 1;
      end if;
      return N;
   end Floor_To_Int;

   function Round_To_Int (X : Long_Long_Float)
      return Long_Long_Integer
   is
   begin
      if X >= 0.0 then
         return Floor_To_Int (X + 0.5);
      else
         return -Floor_To_Int (-X + 0.5);
      end if;
   end Round_To_Int;

   procedure Clip_Params
     (X0, Y0, X1, Y1             : Long_Long_Float;
      Min_X, Min_Y, Max_X, Max_Y : Long_Long_Float;
      T0, T1                     : out Long_Long_Float;
      Ok                         : out Boolean)
   is
      Dx : constant Long_Long_Float := X1 - X0;
      Dy : constant Long_Long_Float := Y1 - Y0;
      P  : array (1 .. 4) of Long_Long_Float;
      Q  : array (1 .. 4) of Long_Long_Float;
      R  : Long_Long_Float;
   begin
      T0 := 0.0;
      T1 := 1.0;
      Ok := False;
      if Max_X < Min_X or else Max_Y < Min_Y then
         return;
      end if;
      P := [-Dx, Dx, -Dy, Dy];
      Q := [X0 - Min_X, Max_X - X0, Y0 - Min_Y, Max_Y - Y0];
      for I in 1 .. 4 loop
         if P (I) = 0.0 then
            if Q (I) < 0.0 then
               return;
            end if;
         else
            R := Q (I) / P (I);
            if P (I) < 0.0 then
               if R > T0 then
                  T0 := R;
               end if;
            else
               if R < T1 then
                  T1 := R;
               end if;
            end if;
            if T0 > T1 then
               return;
            end if;
         end if;
      end loop;
      Ok := True;
   end Clip_Params;

   function Map_Normalized
     (T    : Long_Long_Float;
      Grid : Long_Long_Integer) return Long_Long_Integer
   is
      T_C : Long_Long_Float := T;
   begin
      if Grid <= 1 then
         return 0;
      end if;
      if T_C < 0.0 then
         T_C := 0.0;
      elsif T_C > 1.0 then
         T_C := 1.0;
      end if;
      return Round_To_Int (T_C * Long_Long_Float (Grid - 1));
   end Map_Normalized;

end Tui.Canvas_Clip;
