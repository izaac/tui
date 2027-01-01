--  Style: colors, modifier flags, and field-wise patching.
--  Unset fields inherit; an explicit Reset_Color is a real value, distinct
--  from "unset" (ratatui Option<Color> semantics). Patch overwrites set
--  fields and ORs modifier sets. Pure logic; SPARK subset (M4, proved).

package Tui.Style is

   pragma SPARK_Mode (On);
   pragma Preelaborate (Tui.Style);

   --  Colors, modifier sets, and field-wise style patching.

   --  Standard 16 terminal colors.
   --  @enum Black ANSI color 0.
   --  @enum Red ANSI color 1.
   --  @enum Green ANSI color 2.
   --  @enum Yellow ANSI color 3.
   --  @enum Blue ANSI color 4.
   --  @enum Magenta ANSI color 5.
   --  @enum Cyan ANSI color 6.
   --  @enum Gray ANSI color 7.
   --  @enum Dark_Gray ANSI bright black.
   --  @enum Light_Red ANSI bright red.
   --  @enum Light_Green ANSI bright green.
   --  @enum Light_Yellow ANSI bright yellow.
   --  @enum Light_Blue ANSI bright blue.
   --  @enum Light_Magenta ANSI bright magenta.
   --  @enum Light_Cyan ANSI bright cyan.
   --  @enum White ANSI bright white.
   type Named_Color is
     (Black, Red, Green, Yellow, Blue, Magenta, Cyan, Gray,
      Dark_Gray, Light_Red, Light_Green, Light_Yellow,
      Light_Blue, Light_Magenta, Light_Cyan, White);

   --  8-bit channel value for indexed and truecolor channels.
   subtype Color_Component is Natural range 0 .. 255;

   --  Kind of color value held by Color.
   --  @enum Reset Use the terminal default color.
   --  @enum Named Use one of the 16 named terminal colors.
   --  @enum Indexed Use a 256-color palette index.
   --  @enum Rgb Use 24-bit red, green, and blue channels.
   type Color_Kind is (Reset, Named, Indexed, Rgb);

   --  Terminal color: reset, named, 256-indexed, or 24-bit RGB.
   --  @field Kind Discriminant selecting the active color variant.
   --  @field Name Named color when Kind is Named.
   --  @field Index Palette index when Kind is Indexed.
   --  @field R Red channel when Kind is Rgb.
   --  @field G Green channel when Kind is Rgb.
   --  @field B Blue channel when Kind is Rgb.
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

   --  Explicit default-color reset value.
   --  @return Color with Kind Reset.
   function Reset_Color return Color is ((Kind => Reset));

   --  Color from the 16 named terminal colors.
   --  @param C Named color.
   --  @return Color with Kind Named.
   function Named (C : Named_Color) return Color is
     ((Kind => Named, Name => C));

   --  Color from the 256-entry palette.
   --  @param I Palette index.
   --  @return Color with Kind Indexed.
   function Indexed (I : Color_Component) return Color is
     ((Kind => Indexed, Index => I));

   --  Truecolor color from 8-bit RGB channels.
   --  @param R Red channel.
   --  @param G Green channel.
   --  @param B Blue channel.
   --  @return Color with Kind Rgb.
   function Rgb (R, G, B : Color_Component) return Color is
     ((Kind => Rgb, R => R, G => G, B => B));

   --  Text modifier attributes.
   --  @enum Bold Bold text.
   --  @enum Dim Faint or dim text.
   --  @enum Italic Italic text.
   --  @enum Underlined Underlined text.
   --  @enum Slow_Blink Slow blinking text.
   --  @enum Rapid_Blink Rapid blinking text.
   --  @enum Reversed Swap foreground and background.
   --  @enum Hidden Concealed text.
   --  @enum Crossed_Out Struck-through text.
   type Modifier is
     (Bold, Dim, Italic, Underlined, Slow_Blink, Rapid_Blink,
      Reversed, Hidden, Crossed_Out);

   --  Set of enabled text modifiers.
   type Modifier_Set is array (Modifier) of Boolean with
      Pack;

   --  Empty modifier set.
   No_Modifiers : constant Modifier_Set := [others => False];

   --  Union of two modifier sets (bitwise OR semantics).
   --  @param Left First modifier set.
   --  @param Right Second modifier set.
   --  @return Modifiers enabled in either set.
   overriding function "or" (Left, Right : Modifier_Set) return Modifier_Set
     with Post =>
       (for all M in Modifier =>
          "or"'Result (M) = (Left (M) or else Right (M)));

   --  True when M is enabled in Set.
   --  @param Set Modifier set to inspect.
   --  @param M Modifier to query.
   --  @return True when M is enabled.
   function Has (Set : Modifier_Set; M : Modifier) return Boolean is (Set (M));

   --  Set with modifier M enabled.
   --  @param Set Source modifier set.
   --  @param M Modifier to add.
   --  @return Modifier set including M.
   function With_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set;

   --  Set with modifier M disabled.
   --  @param Set Source modifier set.
   --  @param M Modifier to clear.
   --  @return Modifier set without M.
   function Remove_Modifier
     (Set : Modifier_Set; M : Modifier) return Modifier_Set;

   --  Optionally present color used for inherit-or-set style fields.
   --  @field Set Discriminant: True when Value is present.
   --  @field Value The stored color when Set is True.
   type Optional_Color (Set : Boolean := False) is record
      case Set is
         when True =>
            Value : Color;
         when False =>
            null;
      end case;
   end record;

   --  Present optional color holding C.
   --  @param C Color to wrap.
   --  @return Optional color with Set True and Value C.
   function To_Optional (C : Color) return Optional_Color is
     ((Set => True, Value => C));

   --  Cell style with unset-aware colors and a modifier set.
   --  @field Fg Foreground color when set.
   --  @field Bg Background color when set.
   --  @field Underline Underline color when set.
   --  @field Modifiers Enabled text modifiers.
   type Style is record
      Fg        : Optional_Color;
      Bg        : Optional_Color;
      Underline : Optional_Color;
      Modifiers : Modifier_Set := No_Modifiers;
   end record;

   --  Style with no colors set and no modifiers.
   Default_Style : constant Style :=
     (Fg        => (Set => False),
      Bg        => (Set => False),
      Underline => (Set => False),
      Modifiers => [others => False]);

   --  Returns S with modifier M added to S.Modifiers. Colors untouched.
   --  @param S Style to update.
   --  @param M Modifier to add.
   --  @return Copy of S with M enabled.
   function With_Modifier (S : Style; M : Modifier) return Style;

   --  Returns S with modifier M cleared. Colors untouched.
   --  @param S Style to update.
   --  @param M Modifier to remove.
   --  @return Copy of S with M disabled.
   function Remove_Modifier (S : Style; M : Modifier) return Style;

   --  Clears everything, including colors: same value as Default_Style.
   --  An explicit Reset color is a separate value, not this shorthand.
   --  @return Default_Style.
   function Reset_Style return Style is (Default_Style);

   --  Overlay wins where set; modifiers combine.
   --  @param Base Underlying style.
   --  @param Overlay Style whose set fields override Base.
   --  @return Patched style.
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