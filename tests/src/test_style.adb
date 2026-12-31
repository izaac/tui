with AUnit.Assertions;
with Tui.Style;

package body Test_Style is
   use AUnit.Assertions;
   use Tui.Style;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Patch_Unset_Inherits'Access,
         "Patch inherits unset fields");
      Register_Routine
        (T, Test_Patch_Set_Overwrites'Access,
         "Patch overwrites set fields");
      Register_Routine
        (T, Test_Patch_Explicit_Reset'Access,
         "Explicit Reset differs from unset");
      Register_Routine
        (T, Test_Patch_Modifiers_Or'Access,
         "Patch ORs modifiers");
      Register_Routine
        (T, Test_Remove_Modifier'Access,
         "Remove_Modifier clears only that flag");
      Register_Routine
        (T, Test_With_And_Remove_Style'Access,
         "Style overloads preserve colors");
      Register_Routine
        (T, Test_Reset_Style'Access,
         "Reset_Style equals Default_Style");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Style");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Patch_Unset_Inherits
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base   : Style := Default_Style;
      Result : Style;
   begin
      Base.Fg := To_Optional (Named (Red));
      Base.Bg := To_Optional (Named (Blue));
      Base.Underline := To_Optional (Named (Green));
      Base.Modifiers := With_Modifier (No_Modifiers, Bold);

      Result := Patch (Base, Default_Style);

      Assert (Result.Fg.Set and then Result.Fg.Value.Kind = Named
              and then Result.Fg.Value.Name = Red,
              "unset overlay must inherit base Fg");
      Assert (Result.Bg.Set and then Result.Bg.Value.Kind = Named
              and then Result.Bg.Value.Name = Blue,
              "unset overlay must inherit base Bg");
      Assert (Result.Underline.Set
              and then Result.Underline.Value.Kind = Named
              and then Result.Underline.Value.Name = Green,
              "unset overlay must inherit base Underline");
      Assert (Has (Result.Modifiers, Bold),
              "unset overlay must keep base modifiers");
   end Test_Patch_Unset_Inherits;

   procedure Test_Patch_Set_Overwrites
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base    : Style := Default_Style;
      Overlay : Style := Default_Style;
      Result  : Style;
   begin
      Base.Fg := To_Optional (Named (Red));
      Base.Bg := To_Optional (Named (Blue));
      Base.Underline := To_Optional (Named (Green));
      Base.Modifiers := With_Modifier (No_Modifiers, Bold);

      Overlay.Fg := To_Optional (Named (Yellow));
      Overlay.Bg := To_Optional (Indexed (42));
      Overlay.Underline := To_Optional (Rgb (1, 2, 3));
      Overlay.Modifiers := With_Modifier (No_Modifiers, Italic);

      Result := Patch (Base, Overlay);

      Assert (Result.Fg.Set and then Result.Fg.Value.Kind = Named
              and then Result.Fg.Value.Name = Yellow,
              "set Fg must overwrite base");
      Assert (Result.Bg.Set and then Result.Bg.Value.Kind = Indexed
              and then Result.Bg.Value.Index = 42,
              "set Bg must overwrite base");
      Assert (Result.Underline.Set
              and then Result.Underline.Value.Kind = Rgb
              and then Result.Underline.Value.R = 1
              and then Result.Underline.Value.G = 2
              and then Result.Underline.Value.B = 3,
              "set Underline must overwrite base");
   end Test_Patch_Set_Overwrites;

   procedure Test_Patch_Explicit_Reset
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base    : Style := Default_Style;
      Overlay : Style := Default_Style;
      Unset   : Style;
      Reset   : Style;
   begin
      Base.Fg := To_Optional (Named (Red));

      Unset := Patch (Base, Default_Style);
      Overlay.Fg := To_Optional (Reset_Color);
      Reset := Patch (Base, Overlay);

      Assert (Unset.Fg.Set and then Unset.Fg.Value.Kind = Named
              and then Unset.Fg.Value.Name = Red,
              "unset overlay must leave Fg inherited");
      Assert (Reset.Fg.Set and then Reset.Fg.Value.Kind = Tui.Style.Reset,
              "explicit Reset must overwrite Fg with Reset");
   end Test_Patch_Explicit_Reset;

   procedure Test_Patch_Modifiers_Or
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base    : Style := Default_Style;
      Overlay : Style := Default_Style;
      Result  : Style;
   begin
      Base.Modifiers := With_Modifier (No_Modifiers, Bold);
      Overlay.Modifiers := With_Modifier (No_Modifiers, Italic);

      Result := Patch (Base, Overlay);

      Assert (Has (Result.Modifiers, Bold),
              "base Bold must survive patch");
      Assert (Has (Result.Modifiers, Italic),
              "overlay Italic must be added");
      Assert (not Has (Result.Modifiers, Dim),
              "unrelated modifiers must stay unset");
   end Test_Patch_Modifiers_Or;

   procedure Test_Remove_Modifier
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Set    : Modifier_Set := No_Modifiers;
      Result : Modifier_Set;
   begin
      Set := With_Modifier (Set, Bold);
      Set := With_Modifier (Set, Italic);
      Set := With_Modifier (Set, Underlined);

      Result := Remove_Modifier (Set, Bold);

      Assert (not Has (Result, Bold), "REMOVED flag must be cleared");
      Assert (Has (Result, Italic), "Italic must survive removal");
      Assert (Has (Result, Underlined), "Underlined must survive removal");
      Assert (not Has (Result, Dim), "unrelated modifiers stay unset");
      Assert (Has (Set, Bold), "source modifier set must be unchanged");
   end Test_Remove_Modifier;

   procedure Test_With_And_Remove_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Base   : Style := Default_Style;
      Added  : Style;
      Wanted : Style;
   begin
      Base.Fg := To_Optional (Named (Red));
      Base.Bg := To_Optional (Indexed (42));
      Base.Underline := To_Optional (Rgb (1, 2, 3));
      Base.Modifiers := With_Modifier (Base.Modifiers, Bold);

      Added := With_Modifier (Base, Italic);
      Assert (Has (Added.Modifiers, Bold) and then
              Has (Added.Modifiers, Italic),
              "With_Modifier adds a flag and keeps existing ones");
      Assert (Added.Fg.Set and then Added.Fg.Value.Name = Red,
              "With_Modifier preserves Fg");
      Assert (Added.Bg.Set and then Added.Bg.Value.Index = 42,
              "With_Modifier preserves Bg");
      Assert (Added.Underline.Set
              and then Added.Underline.Value.R = 1
              and then Added.Underline.Value.G = 2
              and then Added.Underline.Value.B = 3,
              "With_Modifier preserves Underline");

      Wanted := Remove_Modifier (Added, Bold);
      Assert (not Has (Wanted.Modifiers, Bold),
              "Remove_Modifier clears only the requested flag");
      Assert (Has (Wanted.Modifiers, Italic),
              "Remove_Modifier keeps the other modifier");
      Assert (Wanted.Fg.Set and then Wanted.Fg.Value.Name = Red,
              "Remove_Modifier preserves Fg");
      Assert (Wanted.Bg.Set and then Wanted.Bg.Value.Index = 42,
              "Remove_Modifier preserves Bg");
      Assert (Wanted.Underline.Set
              and then Wanted.Underline.Value.R = 1
              and then Wanted.Underline.Value.G = 2
              and then Wanted.Underline.Value.B = 3,
              "Remove_Modifier preserves Underline");
      Assert (Has (Added.Modifiers, Bold),
              "Remove_Modifier leaves its argument unchanged");
   end Test_With_And_Remove_Style;

   procedure Test_Reset_Style
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Busy  : Style := Default_Style;
      Reset : Style;
   begin
      Busy.Fg := To_Optional (Named (Yellow));
      Busy.Bg := To_Optional (Named (Blue));
      Busy.Underline := To_Optional (Named (Green));
      Busy.Modifiers := With_Modifier (No_Modifiers, Bold);

      Assert (Busy.Fg.Set and then Has (Busy.Modifiers, Bold),
              "setup style has color and modifier before reset");

      Reset := Reset_Style;

      Assert (Reset = Default_Style, "Reset_Style equals Default_Style");
      Assert (not Reset.Fg.Set and then not Reset.Bg.Set
              and then not Reset.Underline.Set,
              "Reset_Style unsets every color");
      Assert (Reset.Modifiers = No_Modifiers,
              "Reset_Style clears modifiers");
   end Test_Reset_Style;
end Test_Style;
