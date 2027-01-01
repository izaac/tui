with AUnit.Assertions;
with Tui.Input;

package body Test_Input is
   use AUnit.Assertions;
   use Tui.Input;

   function Esc return String is
     ([1 => Character'Val (27)]);

   function Ctl (N : Natural) return String is
     ([1 => Character'Val (N)]);

   function B2 (A, B : Natural) return String is
     ([Character'Val (A), Character'Val (B)]);

   function B3 (A, B, C : Natural) return String is
     ([Character'Val (A), Character'Val (B), Character'Val (C)]);

   function B4 (A, B, C, D : Natural) return String is
     ([Character'Val (A), Character'Val (B),
       Character'Val (C), Character'Val (D)]);

   function M
     (C : Boolean := False;
      A : Boolean := False;
      S : Boolean := False) return Modifier_Set
   is
     ([Ctrl => C, Alt => A, Shift => S]);

   procedure Check_One
     (Input : String;
      Code  : Key_Code;
      Label : String;
      Mods  : Modifier_Set := No_Modifiers;
      Ch    : Wide_Wide_Character := Wide_Wide_Character'Val (0))
   is
      D     : Decoder;
      Last  : Key_Event;
      Count : Natural := 0;
      FE    : Key_Event;
      FG    : Boolean;
   begin
      for B of Input loop
         declare
            E   : Key_Event;
            Got : Boolean;
         begin
            Feed (D, B, E, Got);
            if Got then
               Count := Count + 1;
               Last := E;
            end if;
         end;
      end loop;
      Flush (D, FE, FG);
      Assert (Count = 1,
              Label & ": expected one event, got "
              & Natural'Image (Count));
      Assert (Last.Code = Code,
              Label & ": wrong key code");
      Assert (Last.Modifiers = Mods,
              Label & ": wrong modifiers");
      Assert (Last.Kind = Press,
              Label & ": kind must default to Press");
      Assert (Last.Character = Ch,
              Label & ": wrong character");
      Assert (not FG,
              Label & ": complete input must not flush an event");
   end Check_One;

   procedure Expect_Nothing
     (Input : String;
      Label : String)
   is
      D     : Decoder;
      Count : Natural := 0;
      FE    : Key_Event;
      FG    : Boolean;
   begin
      for B of Input loop
         declare
            E   : Key_Event;
            Got : Boolean;
         begin
            Feed (D, B, E, Got);
            if Got then
               Count := Count + 1;
            end if;
         end;
      end loop;
      Flush (D, FE, FG);
      Assert (Count = 0,
              Label & ": expected no events, got "
              & Natural'Image (Count));
      Assert (not FG,
              Label & ": flush must not emit");
   end Expect_Nothing;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Key_Event_Defaults'Access,
         "Key_Event defaults and modifier helpers");
      Register_Routine
        (T, Test_Ascii_Printable'Access,
         "ASCII printable characters decode");
      Register_Routine
        (T, Test_Control_Keys'Access,
         "Enter, Tab, Backspace, Esc, Ctrl-A..Z decode");
      Register_Routine
        (T, Test_Utf8'Access,
         "UTF-8 multi-byte characters decode incrementally");
      Register_Routine
        (T, Test_Arrows_And_Navigation'Access,
         "Arrows, Home/End, Ins/Del, PgUp/PgDn, BackTab");
      Register_Routine
        (T, Test_Function_Keys'Access,
         "F1..F12 from SS3 and CSI tilde forms");
      Register_Routine
        (T, Test_Modified_Keys'Access,
         "xterm modifier params 2..8 map to Shift/Alt/Ctrl");
      Register_Routine
        (T, Test_Alt_Prefix'Access,
         "ESC prefix produces Alt-modified keys");
      Register_Routine
        (T, Test_Split_And_Flush'Access,
         "Sequences split across feeds and lone Esc flush");
      Register_Routine
        (T, Test_Malformed_Recovery'Access,
         "Malformed UTF-8 and escape bytes drop safely");
      Register_Routine
        (T, Test_Unknown_And_Mouse'Access,
         "Unknown sequences, SGR and X10 mouse are ignored");
      Register_Routine
        (T, Test_Reset_And_Idle'Access,
         "Reset clears pending state and Is_Idle reports it");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Input");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Key_Event_Defaults
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      E : Key_Event;
   begin
      Assert (E.Code = Char, "default code is Char");
      Assert (E.Character = Wide_Wide_Character'Val (0),
              "default character is NUL");
      Assert (E.Kind = Press, "default kind is Press");
      Assert (not Has (E.Modifiers, Ctrl)
              and then not Has (E.Modifiers, Alt)
              and then not Has (E.Modifiers, Shift),
              "default modifiers are empty");
      E.Modifiers := With_Modifier (E.Modifiers, Shift);
      Assert (Has (E.Modifiers, Shift), "With_Modifier sets flag");
      Assert (not Has (E.Modifiers, Ctrl), "other flags stay clear");
      E.Kind := Repeated;
      Assert (E.Kind = Repeated, "Repeated kind is available");
      E.Kind := Release;
      Assert (E.Kind = Release, "Release kind is available");
   end Test_Key_Event_Defaults;

   procedure Test_Ascii_Printable
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One ("a", Char, "lowercase letter", Ch => 'a');
      Check_One ("Z", Char, "uppercase letter", Ch => 'Z');
      Check_One (" ", Char, "space", Ch => ' ');
      Check_One ("~", Char, "tilde", Ch => '~');
   end Test_Ascii_Printable;

   procedure Test_Control_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One (Ctl (13), Enter, "CR maps to Enter");
      Check_One (Ctl (10), Enter, "LF maps to Enter");
      Check_One (Ctl (9), Tab, "Tab maps to Tab");
      Check_One (Ctl (8), Backspace, "BS maps to Backspace");
      Check_One (Ctl (127), Backspace, "DEL maps to Backspace");
      for V in 1 .. 26 loop
         if V /= 8 and then V /= 9 and then V /= 10 and then V /= 13 then
            Check_One
              (Ctl (V), Char, "Ctrl letter " & Natural'Image (V),
               Mods => M (C => True),
               Ch => Wide_Wide_Character'Val
                 (Character'Pos ('a') + V - 1));
         end if;
      end loop;
   end Test_Control_Keys;

   procedure Test_Utf8
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D : Decoder;
      E : Key_Event;
      Got : Boolean;
   begin
      Check_One
        (B2 (16#C3#, 16#A9#), Char, "two-byte e acute",
         Ch => Wide_Wide_Character'Val (16#E9#));
      Check_One
        (B3 (16#E2#, 16#94#, 16#80#), Char, "three-byte box line",
         Ch => Wide_Wide_Character'Val (16#2500#));
      Check_One
        (B4 (16#F0#, 16#9F#, 16#98#, 16#80#), Char, "four-byte emoji",
         Ch => Wide_Wide_Character'Val (16#1F600#));

      Feed (D, Character'Val (16#C3#), E, Got);
      Assert (not Got, "UTF-8 lead emits nothing");
      Assert (not Is_Idle (D), "UTF-8 lead is pending");
      Feed (D, Character'Val (16#A9#), E, Got);
      Assert (Got and then E.Code = Char
              and then E.Character = Wide_Wide_Character'Val (16#E9#),
              "split UTF-8 completes on second byte");
      Assert (Is_Idle (D), "decoder idle after UTF-8 char");
   end Test_Utf8;

   procedure Test_Arrows_And_Navigation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One (Esc & "[A", Up, "CSI A Up");
      Check_One (Esc & "[B", Down, "CSI B Down");
      Check_One (Esc & "[C", Right, "CSI C Right");
      Check_One (Esc & "[D", Left, "CSI D Left");
      Check_One (Esc & "OA", Up, "SS3 OA Up");
      Check_One (Esc & "OB", Down, "SS3 OB Down");
      Check_One (Esc & "OC", Right, "SS3 OC Right");
      Check_One (Esc & "OD", Left, "SS3 OD Left");
      Check_One (Esc & "[H", Home, "CSI H Home");
      Check_One (Esc & "[F", End_Key, "CSI F End");
      Check_One (Esc & "[1~", Home, "CSI 1~ Home");
      Check_One (Esc & "[7~", Home, "CSI 7~ Home");
      Check_One (Esc & "[4~", End_Key, "CSI 4~ End");
      Check_One (Esc & "[8~", End_Key, "CSI 8~ End");
      Check_One (Esc & "[2~", Insert, "CSI 2~ Insert");
      Check_One (Esc & "[3~", Delete, "CSI 3~ Delete");
      Check_One (Esc & "[5~", Page_Up, "CSI 5~ Page_Up");
      Check_One (Esc & "[6~", Page_Down, "CSI 6~ Page_Down");
      Check_One
        (Esc & "[Z", Back_Tab, "CSI Z BackTab",
         Mods => M (S => True));
   end Test_Arrows_And_Navigation;

   procedure Test_Function_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One (Esc & "OP", F1, "SS3 P F1");
      Check_One (Esc & "OQ", F2, "SS3 Q F2");
      Check_One (Esc & "OR", F3, "SS3 R F3");
      Check_One (Esc & "OS", F4, "SS3 S F4");
      Check_One (Esc & "[11~", F1, "CSI 11~ F1");
      Check_One (Esc & "[12~", F2, "CSI 12~ F2");
      Check_One (Esc & "[13~", F3, "CSI 13~ F3");
      Check_One (Esc & "[14~", F4, "CSI 14~ F4");
      Check_One (Esc & "[15~", F5, "CSI 15~ F5");
      Check_One (Esc & "[17~", F6, "CSI 17~ F6");
      Check_One (Esc & "[18~", F7, "CSI 18~ F7");
      Check_One (Esc & "[19~", F8, "CSI 19~ F8");
      Check_One (Esc & "[20~", F9, "CSI 20~ F9");
      Check_One (Esc & "[21~", F10, "CSI 21~ F10");
      Check_One (Esc & "[23~", F11, "CSI 23~ F11");
      Check_One (Esc & "[24~", F12, "CSI 24~ F12");
      Check_One
        (Esc & "[1;2P", F1, "CSI 1;2P shifted F1",
         Mods => M (S => True));
   end Test_Function_Keys;

   procedure Test_Modified_Keys
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One
        (Esc & "[1;2A", Up, "param 2 Shift+Up",
         Mods => M (S => True));
      Check_One
        (Esc & "[1;3A", Up, "param 3 Alt+Up",
         Mods => M (A => True));
      Check_One
        (Esc & "[1;4A", Up, "param 4 Shift+Alt+Up",
         Mods => M (A => True, S => True));
      Check_One
        (Esc & "[1;5A", Up, "param 5 Ctrl+Up",
         Mods => M (C => True));
      Check_One
        (Esc & "[1;6A", Up, "param 6 Shift+Ctrl+Up",
         Mods => M (C => True, S => True));
      Check_One
        (Esc & "[1;7A", Up, "param 7 Alt+Ctrl+Up",
         Mods => M (C => True, A => True));
      Check_One
        (Esc & "[1;8A", Up, "param 8 all modifiers",
         Mods => M (C => True, A => True, S => True));
      Check_One
        (Esc & "[3;5~", Delete, "Ctrl+Delete",
         Mods => M (C => True));
      Check_One
        (Esc & "[5;2~", Page_Up, "Shift+Page_Up",
         Mods => M (S => True));
      Check_One
        (Esc & "[1;2H", Home, "Shift+Home",
         Mods => M (S => True));
      Check_One
        (Esc & "[1;3F", End_Key, "Alt+End",
         Mods => M (A => True));
   end Test_Modified_Keys;

   procedure Test_Alt_Prefix
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Check_One
        (Esc & "x", Char, "Alt+x",
         Mods => M (A => True), Ch => 'x');
      Check_One
        (Esc & Ctl (3), Char, "Alt+Ctrl+c",
         Mods => M (C => True, A => True), Ch => 'c');
      Check_One
        (Esc & Ctl (13), Enter, "Alt+Enter",
         Mods => M (A => True));
      Check_One
        (Esc & B2 (16#C3#, 16#A9#), Char, "Alt+e acute",
         Mods => M (A => True),
         Ch => Wide_Wide_Character'Val (16#E9#));
   end Test_Alt_Prefix;

   procedure Test_Split_And_Flush
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D          : Decoder;
      E          : Key_Event;
      Got        : Boolean;
      Seq        : constant String := Esc & "[1;5A";
      Incomplete : constant String := Esc & "[1;";
   begin
      Feed (D, Character'Val (27), E, Got);
      Assert (not Got and then not Is_Idle (D), "lone ESC waits");
      Flush (D, E, Got);
      Assert (Got and then E.Code = Esc, "Flush emits Esc");
      Assert (Is_Idle (D), "Flush clears pending ESC");
      Flush (D, E, Got);
      Assert (not Got, "second Flush emits nothing");

      Feed (D, Character'Val (27), E, Got);
      Assert (not Got, "first ESC of pair waits");
      Feed (D, Character'Val (27), E, Got);
      Assert (Got and then E.Code = Esc,
              "second ESC completes first as Esc");
      Assert (not Is_Idle (D), "second ESC remains pending");
      Flush (D, E, Got);
      Assert (Got and then E.Code = Esc, "Flush emits second Esc");

      for B of Seq loop
         Feed (D, B, E, Got);
         if B /= 'A' then
            Assert (not Got, "incomplete binding emits nothing");
         else
            Assert (Got and then E.Code = Up
                    and then Has (E.Modifiers, Ctrl),
                    "split Ctrl+Up completes");
         end if;
      end loop;

      for B of Incomplete loop
         Feed (D, B, E, Got);
      end loop;
      Assert (not Is_Idle (D), "incomplete CSI is pending");
      Flush (D, E, Got);
      Assert (not Got, "Flush drops incomplete CSI");
      Assert (Is_Idle (D), "incomplete CSI cleared");

      Feed (D, Character'Val (16#C3#), E, Got);
      Assert (not Got, "incomplete UTF-8 lead waits");
      Flush (D, E, Got);
      Assert (not Got, "Flush drops incomplete UTF-8");
      Assert (Is_Idle (D), "incomplete UTF-8 cleared");
   end Test_Split_And_Flush;

   procedure Test_Malformed_Recovery
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D       : Decoder;
      E       : Key_Event;
      Got     : Boolean;
      Partial : constant String := Esc & "[1";
   begin
      --  Truncated two-byte sequence: drop lead, reprocess ASCII.
      Feed (D, Character'Val (16#C3#), E, Got);
      Assert (not Got, "valid lead waits");
      Feed (D, 'A', E, Got);
      Assert (Got and then E.Code = Char and then E.Character = 'A',
              "ASCII after bad continuation is preserved");
      Assert (E.Modifiers = No_Modifiers,
              "malformed sequence does not keep modifiers");

      --  Invalid lead, overlong, surrogate and out-of-range forms.
      Expect_Nothing (Ctl (16#80#), "bare continuation byte");
      Expect_Nothing (B2 (16#C0#, 16#AF#), "overlong two-byte");
      Expect_Nothing (B3 (16#ED#, 16#A0#, 16#80#), "surrogate");
      Expect_Nothing (B4 (16#F4#, 16#90#, 16#80#, 16#80#),
                      "above U+10FFFF");
      Expect_Nothing (Ctl (0), "NUL control ignored");
      Expect_Nothing (Ctl (16#1C#), "FS control ignored");
      Expect_Nothing (Ctl (16#1F#), "US control ignored");

      --  Control byte aborts a partial CSI and is handled normally.
      for B of Partial loop
         Feed (D, B, E, Got);
         Assert (not Got, "partial CSI waits");
      end loop;
      Feed (D, Character'Val (13), E, Got);
      Assert (Got and then E.Code = Enter,
              "CR inside pending CSI recovers as Enter");
      Assert (Is_Idle (D), "decoder idle after recovery");

      --  Overlong CSI is discarded up to its final byte, and a control
      --  byte still recovers.
      declare
         Overlong : constant String :=
           Esc & "[" & [1 .. 40 => '1'];
      begin
         for B of Overlong loop
            Feed (D, B, E, Got);
            Assert (not Got, "overlong CSI emits nothing");
         end loop;
         Feed (D, Character'Val (13), E, Got);
         Assert (Got and then E.Code = Enter,
                 "CR after overlong CSI recovers as Enter");
      end;
   end Test_Malformed_Recovery;

   procedure Test_Unknown_And_Mouse
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D     : Decoder;
      E     : Key_Event;
      Got   : Boolean;
      Count : Natural := 0;
      Mouse : constant String := Esc & "[<0;10;5M" & "x";
      X10   : constant String :=
        Esc & "[M" & Ctl (32) & Ctl (33) & Ctl (34) & "y";
   begin
      Expect_Nothing (Esc & "[999~", "unknown CSI tilde");
      Expect_Nothing (Esc & "[?25h", "private mode CSI");
      Expect_Nothing (Esc & "[<0;10;5M", "SGR mouse press");
      Expect_Nothing (Esc & "[<0;10;5m", "SGR mouse release");
      Expect_Nothing
        (Esc & "[M" & Ctl (32) & Ctl (33) & Ctl (34),
         "X10 mouse payload");
      Expect_Nothing (Esc & "[200~", "bracketed paste start");
      Expect_Nothing (Esc & "[201~", "bracketed paste end");

      for B of Mouse loop
         Feed (D, B, E, Got);
         if Got then
            Count := Count + 1;
            Assert (E.Code = Char and then E.Character = 'x',
                    "byte after mouse decodes as x");
         end if;
      end loop;
      Assert (Count = 1, "mouse sequence emits only following key");

      Count := 0;
      for B of X10 loop
         Feed (D, B, E, Got);
         if Got then
            Count := Count + 1;
            Assert (E.Code = Char and then E.Character = 'y',
                    "byte after X10 mouse decodes as y");
         end if;
      end loop;
      Assert (Count = 1, "X10 payload emits only following key");
   end Test_Unknown_And_Mouse;

   procedure Test_Reset_And_Idle
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D   : Decoder;
      E   : Key_Event;
      Got : Boolean;
   begin
      Assert (Is_Idle (D), "new decoder is idle");
      Feed (D, Character'Val (27), E, Got);
      Assert (not Is_Idle (D), "pending ESC is not idle");
      Reset (D);
      Assert (Is_Idle (D), "Reset clears pending state");
      Flush (D, E, Got);
      Assert (not Got, "Reset dropped pending ESC");
      Feed (D, 'a', E, Got);
      Assert (Got and then E.Character = 'a', "decoder works after Reset");
      Assert (Is_Idle (D), "idle after complete char");
   end Test_Reset_And_Idle;
end Test_Input;
