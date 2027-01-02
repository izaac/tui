--  AFL++ harness for pure ANSI/SGR style serialization. Derives styles
--  from input bytes, encodes them with Style_To_SGR, CUP, Move_To and
--  Clear_Region_Sequence and checks escape framing and bounds, then
--  sweeps every modifier bit pattern with named, indexed and RGB colors.

with Fuzz_Support;
with Tui.Backends;
with Tui.Backends.ANSI;
with Tui.Geometry;
with Tui.Style;

procedure Fuzz_Ansi is
   ESC : constant Character := Character'Val (27);

   Data  : constant String := Fuzz_Support.Read_Stdin;
   Limit : constant Natural := Natural'Min (Data'Length, 256);

   function Byte_At (Index : Natural) return Natural
   is (Fuzz_Support.Byte_At (Data, Index, 0));
begin
   pragma Assert
     (Tui.Backends.ANSI.Style_To_SGR (Tui.Style.Default_Style) = "");
   pragma Assert
     (Tui.Backends.ANSI.Style_To_SGR (Tui.Style.Reset_Style) = "");

   for I in 1 .. Limit loop
      declare
         Index : constant Natural := I - 1;
         B : constant Character := Data (Data'First + Index);
         S : constant Tui.Style.Style :=
           Fuzz_Support.Style_From_Byte (B);
         Encoded : constant String :=
           Tui.Backends.ANSI.Style_To_SGR (S);
         Row : constant Positive :=
           Positive (Byte_At (Index) mod 255 + 1);
         Col : constant Positive :=
           Positive (Byte_At (Index + 7) mod 255 + 1);
         CUP_Text : constant String :=
           Tui.Backends.ANSI.CUP (Row, Col);
         Move_Text : constant String :=
           Tui.Backends.ANSI.Move_To
             (X => Tui.Geometry.Coordinate (Col - 1),
              Y => Tui.Geometry.Coordinate (Row - 1));
      begin
         pragma Assert (Encoded'Length <= 128);
         if Encoded'Length > 0 then
            pragma Assert (Encoded (Encoded'First) = ESC);
            pragma Assert (Encoded (Encoded'First + 1) = '[');
            pragma Assert (Encoded (Encoded'Last) = 'm');
         end if;
         pragma Assert (Tui.Backends.ANSI.Style_To_SGR (S) = Encoded);
         pragma Assert (CUP_Text'Length > 0);
         pragma Assert (CUP_Text (CUP_Text'First) = ESC);
         pragma Assert (CUP_Text (CUP_Text'Last) = 'H');
         pragma Assert (Move_Text = CUP_Text);
         for Kind in Tui.Backends.Clear_Type loop
            declare
               Seq : constant String :=
                 Tui.Backends.ANSI.Clear_Region_Sequence (Kind);
            begin
               pragma Assert (Seq'Length >= 3);
               pragma Assert (Seq (Seq'First) = ESC);
               pragma Assert (Seq (Seq'First + 1) = '[');
               pragma Assert (Seq (Seq'Last) in 'J' | 'K');
            end;
         end loop;
      end;
   end loop;

   for Bits in 0 .. 511 loop
      declare
         S : Tui.Style.Style := Tui.Style.Default_Style;
         Idx : Natural := 0;
      begin
         for M in Tui.Style.Modifier loop
            if (Bits / (2 ** Idx)) mod 2 = 1 then
               S.Modifiers := Tui.Style.With_Modifier (S.Modifiers, M);
            end if;
            Idx := Idx + 1;
         end loop;
         S.Fg := Tui.Style.To_Optional
           (Tui.Style.Named
              (Tui.Style.Named_Color'Val (Bits mod 16)));
         S.Bg := Tui.Style.To_Optional
           (Tui.Style.Indexed (Tui.Style.Color_Component (Bits mod 256)));
         S.Underline := Tui.Style.To_Optional
           (Tui.Style.Rgb
              (Tui.Style.Color_Component (Bits mod 256),
               Tui.Style.Color_Component ((Bits * 3) mod 256),
               Tui.Style.Color_Component ((Bits * 7) mod 256)));
         declare
            Encoded : constant String :=
              Tui.Backends.ANSI.Style_To_SGR (S);
         begin
            pragma Assert (Encoded'Length <= 128);
            pragma Assert (Encoded (Encoded'First) = ESC);
            pragma Assert (Encoded (Encoded'Last) = 'm');
         end;
      end;
   end loop;
end Fuzz_Ansi;
