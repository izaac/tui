with Ada.Streams;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Text_Streams;

package body Fuzz_Support is

   use type Ada.Streams.Stream_Element_Offset;

   function Read_Stdin return String is
      Stream : constant Ada.Text_IO.Text_Streams.Stream_Access :=
        Ada.Text_IO.Text_Streams.Stream
          (Ada.Text_IO.Standard_Input);
      Buffer : Ada.Streams.Stream_Element_Array (1 .. 1024);
      Last   : Ada.Streams.Stream_Element_Offset;
      Result : String (1 .. Max_Input);
      Len    : Natural := 0;
   begin
      loop
         Ada.Streams.Read (Stream.all, Buffer, Last);
         exit when Last < Buffer'First;
         for I in Buffer'First .. Last loop
            exit when Len = Max_Input;
            Len := Len + 1;
            Result (Len) := Character'Val (Natural (Buffer (I)));
         end loop;
         exit when Len = Max_Input;
      end loop;
      return Result (1 .. Len);
   end Read_Stdin;

   function Byte_At
     (S       : String;
      Index   : Natural;
      Default : Natural := 0) return Natural
   is
   begin
      if S'Length = 0 then
         return Default;
      end if;
      return Character'Pos (S (S'First + Index mod S'Length));
   end Byte_At;

   function Cyclic
     (S      : String;
      Start  : Natural;
      Length : Natural) return String
   is
      Result : String (1 .. Length);
   begin
      for I in 1 .. Length loop
         Result (I) :=
           Character'Val (Byte_At (S, Start + I - 1, Default => 32));
      end loop;
      return Result;
   end Cyclic;

   function Style_From_Byte (B : Character) return Tui.Style.Style is
      V : constant Natural := Character'Pos (B);
      S : Tui.Style.Style := Tui.Style.Default_Style;
      M : Tui.Style.Modifier_Set := Tui.Style.No_Modifiers;
   begin
      case V mod 4 is
         when 0 =>
            S.Fg := Tui.Style.To_Optional (Tui.Style.Reset_Color);
         when 1 =>
            S.Fg := Tui.Style.To_Optional
              (Tui.Style.Named
                 (Tui.Style.Named_Color'Val (V mod 16)));
         when 2 =>
            S.Fg := Tui.Style.To_Optional
              (Tui.Style.Indexed (Tui.Style.Color_Component (V)));
         when others =>
            S.Fg := Tui.Style.To_Optional
              (Tui.Style.Rgb
                 (Tui.Style.Color_Component (V),
                  Tui.Style.Color_Component ((V * 3) mod 256),
                  Tui.Style.Color_Component ((V * 7) mod 256)));
      end case;

      case (V / 4) mod 3 is
         when 0 =>
            S.Bg := Tui.Style.To_Optional (Tui.Style.Reset_Color);
         when 1 =>
            S.Bg := Tui.Style.To_Optional
              (Tui.Style.Indexed
                 (Tui.Style.Color_Component ((V + 97) mod 256)));
         when others =>
            S.Bg := Tui.Style.To_Optional
              (Tui.Style.Named
                 (Tui.Style.Named_Color'Val ((V / 2) mod 16)));
      end case;

      if V mod 5 = 0 then
         S.Underline := Tui.Style.To_Optional
           (Tui.Style.Named (Tui.Style.White));
      end if;

      for Md in Tui.Style.Modifier loop
         declare
            Bit : constant Natural :=
              2 ** (Tui.Style.Modifier'Pos (Md) mod 6);
         begin
            if (V / Bit) mod 2 = 1 then
               M (Md) := True;
            end if;
         end;
      end loop;
      S.Modifiers := M;
      return S;
   end Style_From_Byte;

   function Styled_Line
     (S     : String;
      Seed  : Natural;
      Align : Tui.Text.Alignment) return Tui.Text.Line
   is
      L     : Tui.Text.Line;
      Pos   : Natural := 0;
      Chunk : constant := 4;
   begin
      L.Align := Align;
      L.Style := Style_From_Byte (Character'Val (Seed mod 256));
      if S'Length = 0 then
         Tui.Text.Push_Span (L, Tui.Text.To_Span ("", L.Style));
         return L;
      end if;
      while Pos < S'Length loop
         declare
            First : constant Positive :=
              Positive (S'First + Pos);
            Last  : constant Positive :=
              Positive'Min (S'Last, First + Chunk - 1);
            St    : constant Tui.Style.Style :=
              Style_From_Byte (S (First));
         begin
            Tui.Text.Push_Span
              (L, Tui.Text.To_Span (S (First .. Last), St));
            Pos := Pos + Natural (Last - First + 1);
         end;
      end loop;
      return L;
   end Styled_Line;

   function Styled_Text
     (S     : String;
      Align : Tui.Text.Alignment;
      Seed  : Natural) return Tui.Text.Text
   is
      T : Tui.Text.Text := Tui.Text.To_Text (S, Align);
   begin
      T.Style := Style_From_Byte (Character'Val (Seed mod 256));
      for I in 1 .. Natural (T.Lines.Length) loop
         declare
            L : constant Tui.Text.Line := T.Lines (I);
            Content : constant String :=
              Ada.Strings.Unbounded.To_String (L.Spans (1).Content);
            New_Line : constant Tui.Text.Line :=
              Styled_Line (Content, Seed + I, Align);
         begin
            T.Lines.Replace_Element (I, New_Line);
         end;
      end loop;
      return T;
   end Styled_Text;

end Fuzz_Support;
