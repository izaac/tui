package body Tui.Unicode is

   pragma SPARK_Mode (On);

   procedure Decode_Step
     (S    : String;
      I    : Positive;
      Code : out Natural;
      Len  : out Natural) with
      Pre  => I in S'Range,
      Post => Len in 1 .. 4 and then Code <= 16#10FFFF#;

   procedure Decode_Step
     (S    : String;
      I    : Positive;
      Code : out Natural;
      Len  : out Natural)
   is
      Remaining : constant Natural := S'Last - I;
      B0        : constant Natural := Character'Pos (S (I));
      B1        : Natural := 0;
      B2        : Natural := 0;
      B3        : Natural := 0;
      Value     : Natural;
   begin
      Code := B0;
      Len := 1;

      if B0 < 16#80# then
         return;
      end if;

      if B0 in 16#C2# .. 16#DF# and then Remaining >= 1 then
         B1 := Character'Pos (S (I + 1));
         if B1 in 16#80# .. 16#BF# then
            Code := (B0 mod 16#20#) * 64 + (B1 mod 16#40#);
            Len := 2;
         end if;
         return;
      end if;

      if B0 in 16#E0# .. 16#EF# and then Remaining >= 2 then
         B1 := Character'Pos (S (I + 1));
         B2 := Character'Pos (S (I + 2));
         if B1 in 16#80# .. 16#BF#
           and then B2 in 16#80# .. 16#BF#
         then
            Value :=
              (B0 mod 16#10#) * 4096
              + (B1 mod 16#40#) * 64
              + (B2 mod 16#40#);
            if Value in 16#800# .. 16#D7FF#
              or else Value in 16#E000# .. 16#FFFF#
            then
               Code := Value;
               Len := 3;
            end if;
         end if;
         return;
      end if;

      if B0 in 16#F0# .. 16#F4# and then Remaining >= 3 then
         B1 := Character'Pos (S (I + 1));
         B2 := Character'Pos (S (I + 2));
         B3 := Character'Pos (S (I + 3));
         if B1 in 16#80# .. 16#BF#
           and then B2 in 16#80# .. 16#BF#
           and then B3 in 16#80# .. 16#BF#
         then
            Value :=
              (B0 mod 16#08#) * 262144
              + (B1 mod 16#40#) * 4096
              + (B2 mod 16#40#) * 64
              + (B3 mod 16#40#);
            if Value in 16#10000# .. 16#10FFFF# then
               Code := Value;
               Len := 4;
            end if;
         end if;
         return;
      end if;
   end Decode_Step;

   function UTF8_Length
     (S : String;
      I : Positive) return Natural
   is
      Code : Natural;
      Len  : Natural;
   begin
      Decode_Step (S, I, Code, Len);
      return Len;
   end UTF8_Length;

   function Decode_At
     (S : String;
      I : Positive) return Natural
   is
      Code : Natural;
      Len  : Natural;
   begin
      Decode_Step (S, I, Code, Len);
      return Code;
   end Decode_At;

   function Is_Zero_Width (Code : Natural) return Boolean;

   function Is_Zero_Width (Code : Natural) return Boolean is
   begin
      if Code in 16#0300# .. 16#036F#
        or else Code in 16#0483# .. 16#0489#
        or else Code in 16#0591# .. 16#05BD#
        or else Code = 16#05BF#
        or else Code in 16#05C1# .. 16#05C2#
        or else Code in 16#05C4# .. 16#05C5#
        or else Code = 16#05C7#
        or else Code in 16#0610# .. 16#061A#
        or else Code in 16#064B# .. 16#065F#
        or else Code = 16#0670#
        or else Code in 16#06D6# .. 16#06DC#
        or else Code in 16#06DF# .. 16#06E4#
        or else Code in 16#06E7# .. 16#06E8#
        or else Code in 16#06EA# .. 16#06ED#
        or else Code = 16#0711#
        or else Code in 16#0730# .. 16#074A#
        or else Code in 16#07A6# .. 16#07B0#
        or else Code in 16#07EB# .. 16#07F3#
        or else Code in 16#0816# .. 16#082D#
        or else Code in 16#0859# .. 16#085B#
        or else Code in 16#08D3# .. 16#0902#
        or else Code in 16#093A# .. 16#093C#
        or else Code in 16#0941# .. 16#0948#
        or else Code = 16#094D#
        or else Code in 16#0951# .. 16#0957#
        or else Code in 16#0962# .. 16#0963#
        or else Code = 16#0981#
        or else Code = 16#09BC#
        or else Code in 16#09C1# .. 16#09C4#
        or else Code = 16#09CD#
        or else Code in 16#09E2# .. 16#09E3#
        or else Code in 16#0A01# .. 16#0A02#
        or else Code = 16#0A3C#
        or else Code in 16#0A41# .. 16#0A42#
        or else Code in 16#0A47# .. 16#0A48#
        or else Code in 16#0A4B# .. 16#0A4D#
        or else Code = 16#0A51#
        or else Code in 16#0A70# .. 16#0A71#
        or else Code = 16#0A75#
        or else Code in 16#0A81# .. 16#0A82#
        or else Code = 16#0ABC#
        or else Code in 16#0AC1# .. 16#0AC5#
        or else Code in 16#0AC7# .. 16#0AC8#
        or else Code = 16#0ACD#
        or else Code in 16#0AE2# .. 16#0AE3#
        or else Code = 16#0B01#
        or else Code = 16#0B3C#
        or else Code = 16#0B3F#
        or else Code in 16#0B41# .. 16#0B44#
        or else Code = 16#0B4D#
        or else Code = 16#0B56#
        or else Code in 16#0B62# .. 16#0B63#
        or else Code = 16#0B82#
        or else Code = 16#0BC0#
        or else Code = 16#0BCD#
        or else Code = 16#0C00#
        or else Code = 16#0C04#
        or else Code in 16#0C3E# .. 16#0C40#
        or else Code in 16#0C46# .. 16#0C48#
        or else Code in 16#0C4A# .. 16#0C4D#
        or else Code in 16#0C55# .. 16#0C56#
        or else Code in 16#0C62# .. 16#0C63#
        or else Code = 16#0C81#
        or else Code = 16#0CBC#
        or else Code = 16#0CBF#
        or else Code = 16#0CC6#
        or else Code in 16#0CCC# .. 16#0CCD#
        or else Code in 16#0CE2# .. 16#0CE3#
        or else Code in 16#0D00# .. 16#0D01#
        or else Code in 16#0D3B# .. 16#0D3C#
        or else Code in 16#0D41# .. 16#0D44#
        or else Code = 16#0D4D#
        or else Code in 16#0D62# .. 16#0D63#
        or else Code = 16#0D81#
        or else Code = 16#0DCA#
        or else Code in 16#0DD2# .. 16#0DD4#
        or else Code = 16#0DD6#
        or else Code = 16#0E31#
        or else Code in 16#0E34# .. 16#0E3A#
        or else Code in 16#0E47# .. 16#0E4E#
        or else Code = 16#0EB1#
        or else Code in 16#0EB4# .. 16#0EBC#
        or else Code in 16#0EC8# .. 16#0ECD#
        or else Code in 16#0F18# .. 16#0F19#
        or else Code = 16#0F35#
        or else Code = 16#0F37#
        or else Code = 16#0F39#
        or else Code in 16#0F71# .. 16#0F7E#
        or else Code in 16#0F80# .. 16#0F84#
        or else Code in 16#0F86# .. 16#0F87#
        or else Code in 16#0F8D# .. 16#0FBC#
        or else Code = 16#0FC6#
        or else Code in 16#102D# .. 16#1030#
        or else Code in 16#1032# .. 16#1037#
        or else Code in 16#1039# .. 16#103A#
        or else Code in 16#103D# .. 16#103E#
        or else Code in 16#1058# .. 16#1059#
        or else Code in 16#105E# .. 16#1060#
        or else Code in 16#1071# .. 16#1074#
        or else Code = 16#1082#
        or else Code in 16#1085# .. 16#1086#
        or else Code = 16#108D#
        or else Code = 16#109D#
        or else Code in 16#135D# .. 16#135F#
        or else Code in 16#1712# .. 16#1714#
        or else Code in 16#1732# .. 16#1734#
        or else Code in 16#1752# .. 16#1753#
        or else Code in 16#1772# .. 16#1773#
        or else Code in 16#17B4# .. 16#17B5#
        or else Code in 16#17B7# .. 16#17BD#
        or else Code = 16#17C6#
        or else Code in 16#17C9# .. 16#17D3#
        or else Code = 16#17DD#
        or else Code in 16#180B# .. 16#180D#
        or else Code in 16#1885# .. 16#1886#
        or else Code = 16#18A9#
        or else Code in 16#1920# .. 16#1922#
        or else Code in 16#1927# .. 16#1928#
        or else Code = 16#1932#
        or else Code in 16#1939# .. 16#193B#
        or else Code in 16#1A17# .. 16#1A18#
        or else Code = 16#1A1B#
        or else Code = 16#1A56#
        or else Code in 16#1A58# .. 16#1A5E#
        or else Code = 16#1A60#
        or else Code = 16#1A62#
        or else Code in 16#1A65# .. 16#1A6C#
        or else Code in 16#1A73# .. 16#1A7C#
        or else Code = 16#1A7F#
        or else Code in 16#1AB0# .. 16#1ACE#
        or else Code in 16#1DC0# .. 16#1DFF#
        or else Code in 16#200B# .. 16#200F#
        or else Code in 16#20D0# .. 16#20F0#
        or else Code in 16#2CEF# .. 16#2CF1#
        or else Code = 16#2D7F#
        or else Code in 16#2DE0# .. 16#2DFF#
        or else Code in 16#302A# .. 16#302D#
        or else Code in 16#3099# .. 16#309A#
        or else Code in 16#A66F# .. 16#A672#
        or else Code in 16#A674# .. 16#A67D#
        or else Code in 16#A69E# .. 16#A69F#
        or else Code in 16#A6F0# .. 16#A6F1#
        or else Code = 16#A802#
        or else Code = 16#A806#
        or else Code = 16#A80B#
        or else Code in 16#A825# .. 16#A826#
        or else Code in 16#A8C4# .. 16#A8C5#
        or else Code in 16#A8E0# .. 16#A8F1#
        or else Code in 16#A926# .. 16#A92D#
        or else Code in 16#A947# .. 16#A951#
        or else Code in 16#A980# .. 16#A982#
        or else Code = 16#A9B3#
        or else Code in 16#A9B6# .. 16#A9B9#
        or else Code in 16#A9BC# .. 16#A9BD#
        or else Code = 16#A9CD#
        or else Code = 16#A9E5#
        or else Code in 16#AA29# .. 16#AA2E#
        or else Code in 16#AA31# .. 16#AA32#
        or else Code in 16#AA35# .. 16#AA36#
        or else Code = 16#AA43#
        or else Code = 16#AA4C#
        or else Code = 16#AA7C#
        or else Code = 16#AAB0#
        or else Code in 16#AAB2# .. 16#AAB4#
        or else Code in 16#AAB7# .. 16#AAB8#
        or else Code in 16#AABE# .. 16#AABF#
        or else Code = 16#AAC1#
        or else Code in 16#AAEC# .. 16#AAED#
        or else Code = 16#AAF6#
        or else Code = 16#ABE5#
        or else Code = 16#ABE8#
        or else Code = 16#ABED#
        or else Code = 16#FB1E#
        or else Code in 16#FE00# .. 16#FE0F#
        or else Code in 16#FE20# .. 16#FE2F#
        or else Code = 16#FEFF#
        or else Code in 16#1D167# .. 16#1D169#
        or else Code in 16#1D17B# .. 16#1D182#
        or else Code in 16#1D185# .. 16#1D18B#
        or else Code in 16#1D1AA# .. 16#1D1AD#
        or else Code in 16#1E8D0# .. 16#1E8D6#
        or else Code in 16#E0100# .. 16#E01EF#
      then
         return True;
      end if;
      return False;
   end Is_Zero_Width;

   function Is_Wide (Code : Natural) return Boolean;

   function Is_Wide (Code : Natural) return Boolean is
   begin
      if Code in 16#1100# .. 16#115F#
        or else Code in 16#231A# .. 16#231B#
        or else Code in 16#2329# .. 16#232A#
        or else Code in 16#23E9# .. 16#23EC#
        or else Code = 16#23F0#
        or else Code = 16#23F3#
        or else Code in 16#25FD# .. 16#25FE#
        or else Code in 16#2614# .. 16#2615#
        or else Code in 16#2648# .. 16#2653#
        or else Code = 16#267F#
        or else Code = 16#2693#
        or else Code = 16#26A1#
        or else Code in 16#26AA# .. 16#26AB#
        or else Code in 16#26BD# .. 16#26BE#
        or else Code in 16#26C4# .. 16#26C5#
        or else Code = 16#26CE#
        or else Code = 16#26D4#
        or else Code = 16#26EA#
        or else Code in 16#26F2# .. 16#26F3#
        or else Code = 16#26F5#
        or else Code = 16#26FA#
        or else Code = 16#26FD#
        or else Code = 16#2705#
        or else Code in 16#270A# .. 16#270B#
        or else Code = 16#2728#
        or else Code = 16#274C#
        or else Code = 16#274E#
        or else Code in 16#2753# .. 16#2755#
        or else Code = 16#2757#
        or else Code in 16#2795# .. 16#2797#
        or else Code = 16#27B0#
        or else Code = 16#27BF#
        or else Code in 16#2B1B# .. 16#2B1C#
        or else Code = 16#2B50#
        or else Code = 16#2B55#
        or else Code in 16#2E80# .. 16#2E99#
        or else Code in 16#2E9B# .. 16#2EF3#
        or else Code in 16#2F00# .. 16#2FD5#
        or else Code in 16#2FF0# .. 16#2FFB#
        or else Code in 16#3000# .. 16#303E#
        or else Code in 16#3041# .. 16#3096#
        or else Code in 16#3099# .. 16#30FF#
        or else Code in 16#3105# .. 16#312F#
        or else Code in 16#3131# .. 16#318E#
        or else Code in 16#3190# .. 16#31E3#
        or else Code in 16#31F0# .. 16#321E#
        or else Code in 16#3220# .. 16#3247#
        or else Code in 16#3250# .. 16#4DBF#
        or else Code in 16#4E00# .. 16#9FFF#
        or else Code in 16#A000# .. 16#A48C#
        or else Code in 16#A490# .. 16#A4C6#
        or else Code in 16#A960# .. 16#A97C#
        or else Code in 16#AC00# .. 16#D7A3#
        or else Code in 16#F900# .. 16#FAFF#
        or else Code in 16#FE10# .. 16#FE19#
        or else Code in 16#FE30# .. 16#FE52#
        or else Code in 16#FE54# .. 16#FE66#
        or else Code in 16#FE68# .. 16#FE6B#
        or else Code in 16#FF01# .. 16#FF60#
        or else Code in 16#FFE0# .. 16#FFE6#
        or else Code in 16#16FE0# .. 16#16FE4#
        or else Code in 16#16FF0# .. 16#16FF1#
        or else Code in 16#17000# .. 16#187F7#
        or else Code in 16#18800# .. 16#18CD5#
        or else Code in 16#18D00# .. 16#18D08#
        or else Code in 16#1B000# .. 16#1B11E#
        or else Code in 16#1B120# .. 16#1B122#
        or else Code = 16#1B132#
        or else Code in 16#1B150# .. 16#1B152#
        or else Code = 16#1B155#
        or else Code in 16#1B164# .. 16#1B167#
        or else Code in 16#1B170# .. 16#1B2FB#
        or else Code = 16#1F004#
        or else Code = 16#1F0CF#
        or else Code = 16#1F18E#
        or else Code in 16#1F191# .. 16#1F19A#
        or else Code in 16#1F200# .. 16#1F202#
        or else Code in 16#1F210# .. 16#1F23B#
        or else Code in 16#1F240# .. 16#1F248#
        or else Code in 16#1F250# .. 16#1F251#
        or else Code in 16#1F260# .. 16#1F265#
        or else Code in 16#1F300# .. 16#1F64F#
        or else Code in 16#1F680# .. 16#1F6FF#
        or else Code in 16#1F7E0# .. 16#1F7EB#
        or else Code = 16#1F7F0#
        or else Code in 16#1F900# .. 16#1F9FF#
        or else Code in 16#1FA70# .. 16#1FAFF#
        or else Code in 16#20000# .. 16#2FFFD#
        or else Code in 16#30000# .. 16#3FFFD#
      then
         return True;
      end if;
      return False;
   end Is_Wide;

   function Code_Point_Width (Code : Natural) return Natural is
   begin
      if Is_Zero_Width (Code) then
         return 0;
      elsif Is_Wide (Code) then
         return 2;
      else
         return 1;
      end if;
   end Code_Point_Width;

   function Display_Width (S : String) return Natural is
      Total     : Natural := 0;
      I         : Positive := 1;
      Remaining : Natural;
      Len       : Natural;
   begin
      if S'Length = 0 then
         return 0;
      end if;
      I := S'First;
      while I <= S'Last loop
         pragma Loop_Invariant (I in S'Range);
         pragma Loop_Invariant
           (Total <= 2 * Natural (I - S'First));
         pragma Loop_Invariant (Total <= Natural'Last - 2);
         pragma Loop_Variant (Decreases => S'Last - I);
         Remaining := S'Last - I;
         Len := UTF8_Length (S, I);
         Total := Total + Code_Point_Width (Decode_At (S, I));
         exit when Len > Remaining;
         I := I + Len;
      end loop;
      return Total;
   end Display_Width;

   function Glyph_Width (S : String) return Natural is
   begin
      if S'Length = 0 then
         return 0;
      end if;
      return Code_Point_Width (Decode_At (S, S'First));
   end Glyph_Width;

end Tui.Unicode;
