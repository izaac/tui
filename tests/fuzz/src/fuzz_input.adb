--  AFL++ harness for Tui.Input.Decoder. Feeds the input byte by byte
--  with several Flush cadences (every 1, 3, 7 bytes and only at the end)
--  and checks the decoder returns to idle after Flush and Reset.

with Fuzz_Support;
with Tui.Input;

procedure Fuzz_Input is
   use type Tui.Input.Key_Kind;

   Data : constant String := Fuzz_Support.Read_Stdin;

   procedure Run (Chunk : Natural);

   procedure Run (Chunk : Natural) is
      D           : Tui.Input.Decoder;
      Event       : Tui.Input.Key_Event;
      Emitted     : Boolean;
      Since_Flush : Natural := 0;
      Emits       : Natural := 0;
   begin
      Tui.Input.Reset (D);
      pragma Assert (Tui.Input.Is_Idle (D));

      for I in Data'Range loop
         Tui.Input.Feed (D, Data (I), Event, Emitted);
         if Emitted then
            pragma Assert (Event.Kind = Tui.Input.Press);
            Emits := Emits + 1;
         end if;

         if Chunk > 0 then
            Since_Flush := Since_Flush + 1;
            if Since_Flush = Chunk then
               Tui.Input.Flush (D, Event, Emitted);
               pragma Assert (Tui.Input.Is_Idle (D));
               if Emitted then
                  pragma Assert (Event.Kind = Tui.Input.Press);
                  Emits := Emits + 1;
               end if;
               Since_Flush := 0;
            end if;
         end if;
      end loop;

      Tui.Input.Flush (D, Event, Emitted);
      pragma Assert (Tui.Input.Is_Idle (D));
      if Emitted then
         pragma Assert (Event.Kind = Tui.Input.Press);
         Emits := Emits + 1;
      end if;

      pragma Assert (Emits <= 2 * Data'Length + 2);
      Tui.Input.Reset (D);
      pragma Assert (Tui.Input.Is_Idle (D));
   end Run;

begin
   Run (1);
   Run (3);
   Run (7);
   Run (0);
end Fuzz_Input;
