package body Tui.Input is

   Esc_Byte : constant Character := Character'Val (16#1B#);
   Cr_Byte  : constant Character := Character'Val (16#0D#);
   Lf_Byte  : constant Character := Character'Val (16#0A#);
   Tab_Byte : constant Character := Character'Val (16#09#);
   Bs_Byte  : constant Character := Character'Val (16#08#);
   Del_Byte : constant Character := Character'Val (16#7F#);

   Default_Event : constant Key_Event :=
     (Code      => Char,
      Character => Wide_Wide_Character'Val (0),
      Modifiers => No_Modifiers,
      Kind      => Press);

   function Make_Simple
     (Code      : Key_Code;
      Modifiers : Modifier_Set := No_Modifiers) return Key_Event;

   function Make_Char
     (Code_Point : Natural;
      Modifiers  : Modifier_Set := No_Modifiers) return Key_Event;

   function Take_Modifiers
     (D : in out Decoder;
      M : Modifier_Set := No_Modifiers) return Modifier_Set;

   procedure Clear_Sequence (D : in out Decoder);

   procedure Start_Utf8
     (D   : in out Decoder;
      B   : Character;
      Alt : Boolean);

   function Param_Modifiers (P : Natural) return Modifier_Set;

   procedure Handle_Csi
     (D       : in out Decoder;
      Final   : Character;
      Event   : out Key_Event;
      Emitted : out Boolean);

   function Has
     (Set : Modifier_Set;
      M   : Modifier_Kind) return Boolean
   is (Set (M));

   function With_Modifier
     (Set : Modifier_Set;
      M   : Modifier_Kind) return Modifier_Set
   is
      Result : Modifier_Set := Set;
   begin
      Result (M) := True;
      return Result;
   end With_Modifier;

   function Make_Simple
     (Code      : Key_Code;
      Modifiers : Modifier_Set := No_Modifiers) return Key_Event
   is
      Result : Key_Event := Default_Event;
   begin
      Result.Code := Code;
      Result.Modifiers := Modifiers;
      return Result;
   end Make_Simple;

   function Make_Char
     (Code_Point : Natural;
      Modifiers  : Modifier_Set := No_Modifiers) return Key_Event
   is
      Result : Key_Event := Default_Event;
   begin
      Result.Code := Char;
      Result.Character := Wide_Wide_Character'Val (Code_Point);
      Result.Modifiers := Modifiers;
      return Result;
   end Make_Char;

   --  Takes the Alt prefix out of the decoder state.
   function Take_Modifiers
     (D : in out Decoder;
      M : Modifier_Set := No_Modifiers) return Modifier_Set
   is
      Result : Modifier_Set := M;
   begin
      if D.With_Alt then
         Result (Alt) := True;
      end if;
      D.With_Alt := False;
      return Result;
   end Take_Modifiers;

   procedure Clear_Sequence (D : in out Decoder) is
   begin
      D.Length := 0;
      D.Utf8_Need := 0;
      D.Utf8_Code := 0;
      D.Utf8_Min := 0;
   end Clear_Sequence;

   procedure Start_Utf8
     (D   : in out Decoder;
      B   : Character;
      Alt : Boolean)
   is
      V : constant Natural := Character'Pos (B);
   begin
      D.State := Utf8;
      D.Buffer (1) := B;
      D.Length := 1;
      D.With_Alt := Alt;
      if V in 16#C2# .. 16#DF# then
         D.Utf8_Need := 1;
         D.Utf8_Code := V mod 16#20#;
         D.Utf8_Min := 16#80#;
      elsif V in 16#E0# .. 16#EF# then
         D.Utf8_Need := 2;
         D.Utf8_Code := V mod 16#10#;
         D.Utf8_Min := 16#800#;
      elsif V in 16#F0# .. 16#F4# then
         D.Utf8_Need := 3;
         D.Utf8_Code := V mod 16#08#;
         D.Utf8_Min := 16#10000#;
      else
         --  Invalid lead byte: drop it, nothing is pending.
         D.State := Ground;
         D.Length := 0;
         D.Utf8_Need := 0;
         D.Utf8_Code := 0;
         D.Utf8_Min := 0;
         D.With_Alt := False;
      end if;
   end Start_Utf8;

   function Param_Modifiers (P : Natural) return Modifier_Set is
      Bits : constant Natural := (if P >= 2 then P - 1 else 0);
   begin
      return
        [Ctrl  => ((Bits / 4) mod 2) = 1,
         Alt   => ((Bits / 2) mod 2) = 1,
         Shift => (Bits mod 2) = 1];
   end Param_Modifiers;

   procedure Handle_Csi
     (D       : in out Decoder;
      Final   : Character;
      Event   : out Key_Event;
      Emitted : out Boolean)
   is
      Params  : array (1 .. 4) of Natural := [others => 0];
      Count   : Natural := 0;
      Current : Natural := 0;
      Ignore  : Boolean := False;
      Digit   : Natural;
   begin
      Event := Default_Event;
      Emitted := False;

      --  X10 mouse reports begin ESC [ M plus three payload bytes. Drop
      --  the payload so it cannot decode as keys.
      if Final = 'M' and then D.Length = 2 then
         D.State := X10_Mouse;
         D.Mouse_Left := 3;
         Clear_Sequence (D);
         return;
      end if;

      if D.Length >= 3 then
         for I in 3 .. D.Length loop
            declare
               C : constant Character := D.Buffer (I);
            begin
               if C in '0' .. '9' then
                  Digit := Character'Pos (C) - Character'Pos ('0');
                  if Current <= 100_000 then
                     Current := Current * 10 + Digit;
                  else
                     Current := 1_000_000;
                  end if;
               elsif C = ';' then
                  if Count >= 4 then
                     Ignore := True;
                     exit;
                  end if;
                  Count := Count + 1;
                  Params (Count) := Current;
                  Current := 0;
               else
                  --  Private markers (<, =, >, ?), intermediates and any
                  --  other byte are not key sequences we decode.
                  Ignore := True;
                  exit;
               end if;
            end;
         end loop;
         if not Ignore then
            if Count >= 4 then
               Ignore := True;
            else
               Count := Count + 1;
               Params (Count) := Current;
            end if;
         end if;
      end if;

      D.State := Ground;
      Clear_Sequence (D);
      D.With_Alt := False;
      if Ignore then
         return;
      end if;

      declare
         Mods : Modifier_Set := No_Modifiers;
         First : constant Natural :=
           (if Count >= 1 then Params (1) else 0);
         Second : constant Natural :=
           (if Count >= 2 then Params (2) else 0);
         Code : Key_Code := Char;
         Known : Boolean := True;
      begin
         if Count >= 2 then
            Mods := Param_Modifiers (Second);
         end if;

         case Final is
            when 'A' | 'B' | 'C' | 'D' | 'H' | 'F' =>
               if Count > 0 and then First /= 0 and then First /= 1 then
                  Known := False;
               else
                  case Final is
                     when 'A' => Code := Up;
                     when 'B' => Code := Down;
                     when 'C' => Code := Right;
                     when 'D' => Code := Left;
                     when 'H' => Code := Home;
                     when others => Code := End_Key;
                  end case;
               end if;
            when 'Z' =>
               if Count > 0 and then First /= 0 and then First /= 1 then
                  Known := False;
               else
                  Code := Back_Tab;
                  Mods := With_Modifier (Mods, Shift);
               end if;
            when 'P' | 'Q' | 'R' | 'S' =>
               if Count = 0
                 or else (First /= 0 and then First /= 1)
                 or else Count > 2
               then
                  Known := False;
               else
                  case Final is
                     when 'P' => Code := F1;
                     when 'Q' => Code := F2;
                     when 'R' => Code := F3;
                     when others => Code := F4;
                  end case;
               end if;
            when '~' =>
               if Count = 0 then
                  Known := False;
               else
                  case First is
                     when 1 | 7 => Code := Home;
                     when 4 | 8 => Code := End_Key;
                     when 2 => Code := Insert;
                     when 3 => Code := Delete;
                     when 5 => Code := Page_Up;
                     when 6 => Code := Page_Down;
                     when 11 => Code := F1;
                     when 12 => Code := F2;
                     when 13 => Code := F3;
                     when 14 => Code := F4;
                     when 15 => Code := F5;
                     when 17 => Code := F6;
                     when 18 => Code := F7;
                     when 19 => Code := F8;
                     when 20 => Code := F9;
                     when 21 => Code := F10;
                     when 23 => Code := F11;
                     when 24 => Code := F12;
                     when others => Known := False;
                  end case;
                  if Count > 2 then
                     Known := False;
                  end if;
               end if;
            when others =>
               Known := False;
         end case;

         if Known then
            Event := Make_Simple (Code, Mods);
            Emitted := True;
         end if;
      end;
   end Handle_Csi;

   procedure Feed
     (D       : in out Decoder;
      Byte    : Character;
      Event   : out Key_Event;
      Emitted : out Boolean)
   is
      B     : constant Character := Byte;
      Again : Boolean := True;
      V     : Natural;
   begin
      Event := Default_Event;
      Emitted := False;

      while Again loop
         Again := False;
         case D.State is
            when Ground =>
               V := Character'Pos (B);
               if B = Esc_Byte then
                  D.State := Escape;
                  D.Buffer (1) := Esc_Byte;
                  D.Length := 1;
               elsif B = Cr_Byte or else B = Lf_Byte then
                  Event := Make_Simple
                    (Enter, Take_Modifiers (D));
                  Emitted := True;
               elsif B = Tab_Byte then
                  Event := Make_Simple (Tab, Take_Modifiers (D));
                  Emitted := True;
               elsif B = Bs_Byte or else B = Del_Byte then
                  Event := Make_Simple
                    (Backspace, Take_Modifiers (D));
                  Emitted := True;
               elsif V in 1 .. 26 then
                  --  Ctrl-A .. Ctrl-Z: lowercase letter plus Ctrl. Tab,
                  --  LF and CR were handled above.
                  Event := Make_Char
                    (Character'Pos ('a') + V - 1,
                     With_Modifier (Take_Modifiers (D), Ctrl));
                  Emitted := True;
               elsif B in ' ' .. '~' then
                  Event := Make_Char (V, Take_Modifiers (D));
                  Emitted := True;
               elsif V >= 16#80# then
                  Start_Utf8 (D, B, D.With_Alt);
               else
                  D.With_Alt := False;
               end if;

            when Escape =>
               if B = '[' then
                  D.State := Csi;
                  D.Buffer (1) := Esc_Byte;
                  D.Buffer (2) := '[';
                  D.Length := 2;
               elsif B = 'O' then
                  D.State := Ss3;
                  D.Buffer (1) := Esc_Byte;
                  D.Buffer (2) := 'O';
                  D.Length := 2;
               elsif B = Esc_Byte then
                  Event := Make_Simple (Esc);
                  Emitted := True;
                  D.State := Escape;
                  D.Length := 1;
               else
                  --  Alt prefix: decode the byte as a normal key.
                  D.State := Ground;
                  D.With_Alt := True;
                  Again := True;
               end if;

            when Utf8 =>
               V := Character'Pos (B);
               if V in 16#80# .. 16#BF# then
                  D.Length := D.Length + 1;
                  D.Utf8_Code := D.Utf8_Code * 64 + (V mod 16#40#);
                  D.Utf8_Need := D.Utf8_Need - 1;
                  if D.Utf8_Need = 0 then
                     declare
                        Code  : constant Natural := D.Utf8_Code;
                        Valid : constant Boolean :=
                          Code >= D.Utf8_Min
                          and then Code <= 16#10FFFF#
                          and then not (Code in 16#D800# .. 16#DFFF#);
                     begin
                        D.State := Ground;
                        Clear_Sequence (D);
                        if Valid then
                           Event := Make_Char
                             (Code, Take_Modifiers (D));
                           Emitted := True;
                        else
                           D.With_Alt := False;
                        end if;
                     end;
                  end if;
               else
                  --  Malformed continuation: drop the sequence and
                  --  reprocess this byte from Ground.
                  D.State := Ground;
                  Clear_Sequence (D);
                  D.With_Alt := False;
                  Again := True;
               end if;

            when Csi =>
               V := Character'Pos (B);
               if V in 16#40# .. 16#7E# then
                  Handle_Csi (D, B, Event, Emitted);
               elsif B = Esc_Byte then
                  D.State := Escape;
                  D.Buffer (1) := Esc_Byte;
                  Clear_Sequence (D);
                  D.Length := 1;
                  D.With_Alt := False;
               elsif V < 16#20# or else V >= 16#7F# then
                  D.State := Ground;
                  Clear_Sequence (D);
                  Again := True;
               elsif D.Length >= Max_Sequence then
                  D.State := Discard_Csi;
                  Clear_Sequence (D);
               else
                  D.Length := D.Length + 1;
                  D.Buffer (D.Length) := B;
               end if;

            when Ss3 =>
               V := Character'Pos (B);
               if V in 16#40# .. 16#7E# then
                  D.State := Ground;
                  Clear_Sequence (D);
                  declare
                     Code  : Key_Code := Char;
                     Known : Boolean := True;
                  begin
                     case B is
                        when 'A' => Code := Up;
                        when 'B' => Code := Down;
                        when 'C' => Code := Right;
                        when 'D' => Code := Left;
                        when 'H' => Code := Home;
                        when 'F' => Code := End_Key;
                        when 'P' => Code := F1;
                        when 'Q' => Code := F2;
                        when 'R' => Code := F3;
                        when 'S' => Code := F4;
                        when others => Known := False;
                     end case;
                     if Known then
                        Event := Make_Simple (Code);
                        Emitted := True;
                     end if;
                  end;
               elsif B = Esc_Byte then
                  D.State := Escape;
                  D.Buffer (1) := Esc_Byte;
                  Clear_Sequence (D);
                  D.Length := 1;
               elsif V < 16#20# or else V >= 16#7F# then
                  D.State := Ground;
                  Clear_Sequence (D);
                  Again := True;
               else
                  D.State := Ground;
                  Clear_Sequence (D);
               end if;

            when Discard_Csi =>
               V := Character'Pos (B);
               if V in 16#40# .. 16#7E# then
                  D.State := Ground;
               elsif B = Esc_Byte then
                  D.State := Escape;
                  D.Buffer (1) := Esc_Byte;
                  Clear_Sequence (D);
                  D.Length := 1;
                  D.With_Alt := False;
               elsif V < 16#20# then
                  D.State := Ground;
                  Clear_Sequence (D);
                  Again := True;
               end if;

            when X10_Mouse =>
               if D.Mouse_Left > 0 then
                  D.Mouse_Left := D.Mouse_Left - 1;
               end if;
               if D.Mouse_Left = 0 then
                  D.State := Ground;
               end if;
         end case;
      end loop;
   end Feed;

   procedure Flush
     (D       : in out Decoder;
      Event   : out Key_Event;
      Emitted : out Boolean)
   is
   begin
      Event := Default_Event;
      Emitted := False;
      if D.State = Escape then
         Event := Make_Simple (Esc);
         Emitted := True;
      end if;
      D.State := Ground;
      Clear_Sequence (D);
      D.With_Alt := False;
      D.Mouse_Left := 0;
   end Flush;

   procedure Reset (D : in out Decoder) is
   begin
      D := (State      => Ground,
            Buffer     => [others => ASCII.NUL],
            Length     => 0,
            Utf8_Need  => 0,
            Utf8_Code  => 0,
            Utf8_Min   => 0,
            With_Alt   => False,
            Mouse_Left => 0);
   end Reset;

   function Is_Idle (D : Decoder) return Boolean is
     (D.State = Ground and then not D.With_Alt);

end Tui.Input;
