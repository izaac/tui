--  AFL++ harness for Tui.Unicode and Tui.Text width paths. The first
--  byte selects a width value, the rest is treated as UTF-8 text.

with Fuzz_Support;
with Tui.Text;
with Tui.Unicode;

procedure Fuzz_Unicode is
   Data       : constant String := Fuzz_Support.Read_Stdin;
   Selector   : constant Natural :=
     (if Data'Length > 0 then Character'Pos (Data (Data'First)) else 0);
   Style_Byte : constant Character :=
     (if Data'Length > 0 then Data (Data'First) else Character'Val (0));
   Text       : constant String :=
     (if Data'Length > 1 then Data (Data'First + 1 .. Data'Last) else "");
   Align      : constant Tui.Text.Alignment :=
     Tui.Text.Alignment'Val (Selector mod 3);
begin
   --  Empty-string boundary cases.
   pragma Assert (Tui.Unicode.Glyph_Width ("") = 0);
   pragma Assert (Tui.Unicode.Display_Width ("") = 0);
   pragma Assert (Tui.Unicode.UTF8_Length ("x", 1) = 1);

   --  Selector exercised as a standalone code point width query.
   declare
      SW : constant Natural :=
        Tui.Unicode.Code_Point_Width (Selector);
   begin
      pragma Assert (SW <= 2);
   end;

   --  Decode every byte position, then walk sequence starts.
   if Text'Length > 0 then
      for I in Text'Range loop
         declare
            Len  : constant Natural := Tui.Unicode.UTF8_Length (Text, I);
            Code : constant Natural := Tui.Unicode.Decode_At (Text, I);
            W    : constant Natural := Tui.Unicode.Code_Point_Width (Code);
         begin
            pragma Assert (Len in 1 .. 4);
            pragma Assert (W <= 2);
         end;
      end loop;

      declare
         Pos : Natural := Text'First;
      begin
         while Pos <= Text'Last loop
            declare
               Len : constant Natural :=
                 Tui.Unicode.UTF8_Length (Text, Pos);
               Code : constant Natural :=
                 Tui.Unicode.Decode_At (Text, Pos);
               GW : constant Natural :=
                 Tui.Unicode.Glyph_Width (Text (Pos .. Text'Last));
            begin
               pragma Assert (Len in 1 .. 4);
               pragma Assert (Tui.Unicode.Code_Point_Width (Code) <= 2);
               pragma Assert (GW <= 2);
               exit when Len >= Text'Last - Pos + 1;
               Pos := Pos + Len;
            end;
         end loop;
      end;
   end if;

   declare
      W  : constant Natural := Tui.Unicode.Display_Width (Text);
      T  : constant Tui.Text.Text := Tui.Text.To_Text (Text, Align);
      TW : constant Natural := Tui.Text.Width (T);
      DW : constant Natural := Tui.Text.Display_Width (T);
      H  : constant Natural := Tui.Text.Height (T);
   begin
      pragma Assert (TW = DW);
      pragma Assert (H = Natural (T.Lines.Length));
      pragma Assert (W >= TW or else Text'Length = 0);
      for L of T.Lines loop
         declare
            LW : constant Natural := Tui.Text.Width (L);
         begin
            pragma Assert (LW = Tui.Text.Display_Width (L));
            for S of L.Spans loop
               declare
                  SW : constant Natural := Tui.Text.Width (S);
                  Patched : constant Tui.Text.Span :=
                    Tui.Text.Patch_Style
                      (S, Fuzz_Support.Style_From_Byte (Style_Byte));
               begin
                  pragma Assert (SW = Tui.Text.Display_Width (S));
                  pragma Assert (Tui.Text.Width (Patched) = SW);
                  pragma Assert
                    (Tui.Text.Width (Tui.Text.Reset_Style (Patched)) = SW);
               end;
            end loop;
         end;
      end loop;
   end;
end Fuzz_Unicode;
