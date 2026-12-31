--  Style: colors, modifier flags, and field-wise patching.
--  Unset fields inherit; an explicit Reset_Color is a real value, distinct
--  from "unset" (ratatui Option<Color> semantics). Patch overwrites set
--  fields and ORs modifier sets. Pure logic; SPARK subset (M4, proved).

package Tui.Style is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Style);

   type Named_Color is
     (Black, Red, Green, Yellow, Blue, Magenta, Cyan, Gray,
      Dark_Gray, Light_Red, Light_Green, Light_Yellow,
      Light_Blue, Light_Magenta, Light_Cyan, White);

   subtype Color_Component is Natural range 0 .. 255;

   type Color_Kind is (Reset, Named, Indexed, Rgb);

   type Color (Kind : Color_Kind := Reset) is record
      case Kind is
         when Reset =>
            null;
         when Named =>
            Name : Named_Color;
         when Indexed =>
            Index : Color_Component;
         when Rgb =>
            R, G, B : Color_Component;
      end case;
   end record;

   function Reset_Color return Color is ((Kind => Reset));

   function Named (C : Named_Color) return Color is
     ((Kind => Named, Name => C));

   function Indexed (I : Color_Component) return Color is
     ((Kind => Indexed, Index => I));

   function Rgb (R, G, B : Color_Component) return Color is
     ((Kind => Rgb, R => R, G => G, B => B));

   type Modifier is
     (Bold, Dim, Italic, Underlined, Slow_Blink, Rapid_Blink,
      Reversed, Hidden, Crossed_Out);

   type Modifier_Set is array (Modifier) of Boolean with
      Pack;

   No_Modifiers : constant Modifier_Set := [others => False];

   overriding function "or" (Left, Right : Modifier_Set) return Modifier_Set
     with Post =>
       (for all M in Modifier =>
          "or"'Result (M) = (Left (M) or else Right (M)));

   function Has (Set : Modifier_Set; M : Modifier) return Boolean is (Set (M));

   function With_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set;

   function Remove_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set;

   type Optional_Color (Set : Boolean := False) is record
      case Set is
         when True =>
            Value : Color;
         when False =>
            null;
      end case;
   end record;

   function To_Optional (C : Color) return Optional_Color is
     ((Set => True, Value => C));

   type Style is record
      Fg        : Optional_Color;
      Bg        : Optional_Color;
      Underline : Optional_Color;
      Modifiers : Modifier_Set := No_Modifiers;
   end record;

   Default_Style : constant Style :=
     (Fg        => (Set => False),
      Bg        => (Set => False),
      Underline => (Set => False),
      Modifiers => [others => False]);

   --  Returns S with modifier M added to S.Modifiers. Colors untouched.
   function With_Modifier (S : Style; M : Modifier) return Style;

   --  Returns S with modifier M cleared. Colors untouched.
   function Remove_Modifier (S : Style; M : Modifier) return Style;

   --  Clears everything, including colors: same value as Default_Style.
   --  An explicit Reset color is a separate value, not this shorthand.
   function Reset_Style return Style is (Default_Style);

   --  Overlay wins where set; modifiers combine.
   function Patch (Base, Overlay : Style) return Style with
      Post =>
        (for all M in Modifier =>
           Patch'Result.Modifiers (M) =
             (Base.Modifiers (M) or else Overlay.Modifiers (M)))
        and then
          (if Overlay.Fg.Set then Patch'Result.Fg = Overlay.Fg
           else Patch'Result.Fg = Base.Fg)
        and then
          (if Overlay.Bg.Set then Patch'Result.Bg = Overlay.Bg
           else Patch'Result.Bg = Base.Bg)
        and then
          (if Overlay.Underline.Set then
             Patch'Result.Underline = Overlay.Underline
           else Patch'Result.Underline = Base.Underline);

end Tui.Style;