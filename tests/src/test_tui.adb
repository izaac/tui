with AUnit.Assertions;
with Tui;

package body Test_Tui is
   function Expected_Version return String is
   begin
      return "0.1.0-dev";
   end Expected_Version;

   procedure Test_Version (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Tui.Version = Expected_Version, "unexpected Tui.Version");
   end Test_Version;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Version'Access, "Version is 0.1.0-dev");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Tui");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;
end Test_Tui;
