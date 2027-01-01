package body Tui.Scrollbar_Math is

   pragma SPARK_Mode (On);

   function Mul_Div
     (A, B : Natural;
      C    : Positive) return Natural
   is
      V : constant Long_Long_Integer :=
        (Long_Long_Integer (A) * Long_Long_Integer (B))
        / Long_Long_Integer (C);
   begin
      if V >= Long_Long_Integer (Natural'Last) then
         return Natural'Last;
      elsif V <= 0 then
         return 0;
      else
         return Natural (V);
      end if;
   end Mul_Div;

   function Thumb_Length
     (Viewport, Track, Content : Natural) return Natural
   is
      Raw : constant Natural := Mul_Div (Viewport, Track, Content);
   begin
      if Raw < 1 then
         return 1;
      elsif Raw > Track then
         return Track;
      else
         return Raw;
      end if;
   end Thumb_Length;

   procedure Thumb_Bounds
     (Viewport, Track, Content, Position : Natural;
      Length, Start, After               : out Natural)
   is
      Max_Pos   : constant Natural := Content - 1;
      Start_Pos : constant Natural :=
        (if Position > Max_Pos then Max_Pos else Position);
      Travel    : Natural;
   begin
      Length := Thumb_Length (Viewport, Track, Content);
      Travel := Track - Length;
      if Max_Pos = 0 or else Travel = 0 then
         Start := 0;
      else
         Start := Mul_Div (Start_Pos, Travel, Max_Pos);
         if Start > Travel then
            Start := Travel;
         end if;
      end if;
      After := Travel - Start;
   end Thumb_Bounds;

end Tui.Scrollbar_Math;
