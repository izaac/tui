package body Tui.Geometry is

   pragma SPARK_Mode (On);

   function Intersect (A, B : Rect) return Rect is
      X1 : Coordinate;
      Y1 : Coordinate;
      R1 : Coordinate;
      B1 : Coordinate;
   begin
      if Is_Empty (A) or else Is_Empty (B) then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      X1 := Coordinate'Max (A.X, B.X);
      Y1 := Coordinate'Max (A.Y, B.Y);
      R1 := Coordinate'Min (A.X + A.Width, B.X + B.Width);
      B1 := Coordinate'Min (A.Y + A.Height, B.Y + B.Height);
      if R1 <= X1 or else B1 <= Y1 then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      return
        (X      => X1,
         Y      => Y1,
         Width  => R1 - X1,
         Height => B1 - Y1);
   end Intersect;

end Tui.Geometry;
