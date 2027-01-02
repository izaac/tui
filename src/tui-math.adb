package body Tui.Math is

   pragma SPARK_Mode (On);

   function Add_Sat (A, B : Natural) return Natural is
   begin
      if B > Natural'Last - A then
         return Natural'Last;
      else
         return A + B;
      end if;
   end Add_Sat;

   function Sub_Sat (A, B : Natural) return Natural is
   begin
      if B >= A then
         return 0;
      else
         return A - B;
      end if;
   end Sub_Sat;

   function Mul_Sat (A, B : Natural) return Natural is
   begin
      if A = 0 or else B = 0 then
         return 0;
      elsif A > Natural'Last / B then
         return Natural'Last;
      else
         return A * B;
      end if;
   end Mul_Sat;

   function Clamp_Natural (V, Max : Natural) return Natural is
   begin
      if V < Max then
         return V;
      else
         return Max;
      end if;
   end Clamp_Natural;

   function Clamp_Nonneg
     (V, Max : Long_Long_Integer) return Long_Long_Integer
   is
   begin
      if V <= 0 then
         return 0;
      elsif V >= Max then
         return Max;
      else
         return V;
      end if;
   end Clamp_Nonneg;

   function Clamp_Coordinate
     (V : Long_Long_Integer) return Tui.Geometry.Coordinate
   is
   begin
      if V <= 0 then
         return 0;
      elsif V >= Long_Long_Integer (Tui.Geometry.Coordinate'Last) then
         return Tui.Geometry.Coordinate'Last;
      else
         return Tui.Geometry.Coordinate (V);
      end if;
   end Clamp_Coordinate;

end Tui.Math;
