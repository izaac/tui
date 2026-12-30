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
end Test_Style;
