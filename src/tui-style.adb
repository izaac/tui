package body Tui.Style is

   pragma SPARK_Mode (On);

   overriding function "or"
     (Left, Right : Modifier_Set) return Modifier_Set
   is
      Result : Modifier_Set := [others => False];
   begin
      for M in Modifier loop
         pragma Loop_Invariant
           (for all K in Modifier =>
              (if K < M then
                 Result (K) = (Left (K) or else Right (K))));
         Result (M) := Left (M) or else Right (M);
      end loop;
      return Result;
   end "or";

   function With_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set
   is
      Result : Modifier_Set := Set;
   begin
      Result (M) := True;
      return Result;
   end With_Modifier;

   function Remove_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set
   is
      Result : Modifier_Set := Set;
   begin
      Result (M) := False;
      return Result;
   end Remove_Modifier;

   function With_Modifier (S : Style; M : Modifier) return Style is
      Result : Style := S;
   begin
      Result.Modifiers := With_Modifier (S.Modifiers, M);
      return Result;
   end With_Modifier;

   function Remove_Modifier (S : Style; M : Modifier) return Style is
      Result : Style := S;
   begin
      Result.Modifiers := Remove_Modifier (S.Modifiers, M);
      return Result;
   end Remove_Modifier;

   function Patch (Base, Overlay : Style) return Style is
      Result : Style := Base;
   begin
      if Overlay.Fg.Set then
         Result.Fg := Overlay.Fg;
      end if;
      if Overlay.Bg.Set then
         Result.Bg := Overlay.Bg;
      end if;
      if Overlay.Underline.Set then
         Result.Underline := Overlay.Underline;
      end if;
      Result.Modifiers := Base.Modifiers or Overlay.Modifiers;
      return Result;
   end Patch;

end Tui.Style;
