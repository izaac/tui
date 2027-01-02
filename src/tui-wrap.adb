with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Tui.Style;
with Tui.Unicode;

package body Tui.Wrap is

   use Ada.Strings.Unbounded;
   use type Tui.Style.Style;

   type Unit is record
      First    : Natural := 0;
      Last     : Natural := 0;
      Width    : Natural := 0;
      Style    : Tui.Style.Style := Tui.Style.Default_Style;
      Is_Space : Boolean := False;
   end record;

   package Unit_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unit);

   type Token is record
      First    : Positive := 1;
      Last     : Positive := 1;
      Width    : Natural := 0;
      Is_Space : Boolean := False;
   end record;

   package Token_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Token);

   function Flatten_Line (L : Tui.Text.Line) return String;

   function Flatten_Line (L : Tui.Text.Line) return String is
      Buf : Unbounded_String := Null_Unbounded_String;
   begin
      for S of L.Spans loop
         Append (Buf, S.Content);
      end loop;
      return To_String (Buf);
   end Flatten_Line;

   function Wrap_Line
     (L         : Tui.Text.Line;
      Max_Width : Natural;
      Mode      : Wrap_Mode := Trim) return Tui.Text.Line_Vectors.Vector
   is
      Result : Tui.Text.Line_Vectors.Vector;

      procedure Append_Empty;

      procedure Append_Empty is
         Empty_Line : Tui.Text.Line;
      begin
         Empty_Line.Align := L.Align;
         Empty_Line.Style := L.Style;
         Result.Append (Empty_Line);
      end Append_Empty;
   begin
      if Mode = None then
         Result.Append (L);
         return Result;
      end if;

      if Max_Width = 0 then
         Append_Empty;
         return Result;
      end if;

      declare
         Flat    : constant String := Flatten_Line (L);
         Units   : Unit_Vectors.Vector;
         Tokens  : Token_Vectors.Vector;
         Current : Tui.Text.Line :=
           (Spans => Tui.Text.Span_Vectors.Empty_Vector,
            Align => L.Align,
            Style => L.Style);
         Cur_Content   : Unbounded_String := Null_Unbounded_String;
         Cur_Style     : Tui.Style.Style := Tui.Style.Default_Style;
         Has_Span      : Boolean := False;
         Cur_W         : Natural := 0;
         Has_Word      : Boolean := False;
         Has_Pending   : Boolean := False;
         Pending_First : Positive := 1;
         Pending_Last  : Positive := 1;
         Pending_Width : Natural := 0;
         Next_Base     : Natural := 0;
         I             : Natural;

         procedure Flush_Span;
         procedure Put_Unit (U : Unit);
         procedure Finish_Line;
         procedure Append_Token (Tk : Token);
         procedure Append_Long_Word (Tk : Token);
         procedure Place_Word (Tk : Token);
         procedure Place_Spaces
           (First : Positive;
            Last  : Positive);

         procedure Flush_Span is
         begin
            if Has_Span then
               Current.Spans.Append
                 (Tui.Text.To_Span (To_String (Cur_Content), Cur_Style));
               Cur_Content := Null_Unbounded_String;
               Has_Span := False;
            end if;
         end Flush_Span;

         procedure Put_Unit (U : Unit) is
            First_Idx : constant Positive :=
              Flat'First + U.First;
            Last_Idx  : constant Positive :=
              Flat'First + U.Last;
         begin
            if Has_Span and then Cur_Style = U.Style then
               Append (Cur_Content, Flat (First_Idx .. Last_Idx));
            else
               Flush_Span;
               Cur_Content := To_Unbounded_String
                 (Flat (First_Idx .. Last_Idx));
               Cur_Style := U.Style;
               Has_Span := True;
            end if;
            Cur_W := Cur_W + U.Width;
         end Put_Unit;

         procedure Finish_Line is
         begin
            Flush_Span;
            Result.Append (Current);
            Current :=
              (Spans => Tui.Text.Span_Vectors.Empty_Vector,
               Align => L.Align,
               Style => L.Style);
            Cur_W := 0;
            Has_Word := False;
         end Finish_Line;

         procedure Append_Token (Tk : Token) is
         begin
            for K in Tk.First .. Tk.Last loop
               Put_Unit (Units (K));
            end loop;
            if not Tk.Is_Space then
               Has_Word := True;
            end if;
         end Append_Token;

         procedure Append_Long_Word (Tk : Token) is
         begin
            for K in Tk.First .. Tk.Last loop
               declare
                  U : constant Unit := Units (K);
               begin
                  if Cur_W > 0 and then Cur_W + U.Width > Max_Width then
                     Finish_Line;
                  end if;
                  Put_Unit (U);
                  Has_Word := True;
               end;
            end loop;
         end Append_Long_Word;

         procedure Place_Word (Tk : Token) is
         begin
            if Tk.Width <= Max_Width then
               Append_Token (Tk);
            else
               Append_Long_Word (Tk);
            end if;
         end Place_Word;

         procedure Place_Spaces
           (First : Positive;
            Last  : Positive)
         is
         begin
            for K in First .. Last loop
               declare
                  U : constant Unit := Units (K);
               begin
                  if Cur_W > 0 and then Cur_W + U.Width > Max_Width then
                     Finish_Line;
                  end if;
                  Put_Unit (U);
               end;
            end loop;
         end Place_Spaces;

      begin
         --  Split each span into base glyph units with trailing combining
         --  marks attached, preserving the span style on each base unit.
         for S of L.Spans loop
            declare
               Content : constant String := To_String (S.Content);
               Pos     : Positive;
               Len     : Natural;
               Code    : Natural;
               W       : Natural;
               Byte_Len : Natural;
               Base    : constant Natural := Next_Base;
            begin
               if Content'Length > 0 then
                  Next_Base := Next_Base + Content'Length;
                  Pos := Content'First;
                  while Pos <= Content'Last loop
                     Len := Tui.Unicode.UTF8_Length (Content, Pos);
                     Code := Tui.Unicode.Decode_At (Content, Pos);
                     W := Tui.Unicode.Code_Point_Width (Code);
                     Byte_Len := Natural'Min
                       (Len, Content'Last - Pos + 1);
                     declare
                        Byte_First : constant Natural :=
                          Base + (Pos - Content'First);
                        Byte_Last  : constant Natural :=
                          Byte_First + Byte_Len - 1;
                     begin
                        if W = 0 then
                           if Natural (Units.Length) = 0 then
                              Units.Append
                                (Unit'
                                   (First    => Byte_First,
                                    Last     => Byte_Last,
                                    Width    => 0,
                                    Style    => S.Style,
                                    Is_Space => False));
                           else
                              declare
                                 Idx : constant Positive :=
                                   Positive (Units.Last_Index);
                                 U   : Unit := Units (Idx);
                              begin
                                 U.Last := Byte_Last;
                                 Units.Replace_Element (Idx, U);
                              end;
                           end if;
                        elsif Code = 16#20# then
                           Units.Append
                             (Unit'
                                (First    => Byte_First,
                                 Last     => Byte_Last,
                                 Width    => W,
                                 Style    => S.Style,
                                 Is_Space => True));
                        else
                           Units.Append
                             (Unit'
                                (First    => Byte_First,
                                 Last     => Byte_Last,
                                 Width    => W,
                                 Style    => S.Style,
                                 Is_Space => False));
                        end if;
                     end;

                     exit when Len >= Content'Last - Pos + 1;
                     Pos := Pos + Len;
                  end loop;
               end if;
            end;
         end loop;

         if Natural (Units.Length) = 0 then
            Append_Empty;
            return Result;
         end if;

         --  Group consecutive spaces into one token and consecutive
         --  non-space units into word tokens.
         I := 1;
         while I <= Natural (Units.Length) loop
            declare
               J     : Natural := I;
               Sp    : constant Boolean := Units (I).Is_Space;
               Width : Natural := 0;
            begin
               while J <= Natural (Units.Length)
                 and then Units (J).Is_Space = Sp
               loop
                  Width := Width + Units (J).Width;
                  J := J + 1;
               end loop;
               Tokens.Append
                 (Token'
                    (First    => I,
                     Last     => J - 1,
                     Width    => Width,
                     Is_Space => Sp));
               I := J;
            end;
         end loop;

         if Mode = Trim then
            for Tk of Tokens loop
               if Tk.Is_Space then
                  if Cur_W > 0 then
                     Has_Pending := True;
                     Pending_First := Tk.First;
                     Pending_Last := Tk.Last;
                     Pending_Width := Tk.Width;
                  end if;
               else
                  if Cur_W > 0
                    and then
                       Cur_W
                       + (if Has_Pending then Pending_Width else 0)
                       + Tk.Width <= Max_Width
                  then
                     if Has_Pending then
                        for K in Pending_First .. Pending_Last loop
                           Put_Unit (Units (K));
                        end loop;
                        Has_Pending := False;
                     end if;
                     Place_Word (Tk);
                  else
                     if Cur_W > 0 then
                        Finish_Line;
                     end if;
                     Has_Pending := False;
                     Place_Word (Tk);
                  end if;
               end if;
            end loop;
         else
            for Tk of Tokens loop
               if Tk.Is_Space then
                  Place_Spaces (Tk.First, Tk.Last);
               elsif Cur_W = 0 then
                  Place_Word (Tk);
               elsif Cur_W + Tk.Width <= Max_Width then
                  Append_Token (Tk);
               elsif Has_Word then
                  Finish_Line;
                  Place_Word (Tk);
               else
                  Append_Long_Word (Tk);
               end if;
            end loop;
         end if;

         Finish_Line;
      end;
      return Result;
   end Wrap_Line;

   function Wrap_Text
     (T         : Tui.Text.Text;
      Max_Width : Natural;
      Mode      : Wrap_Mode := Trim) return Tui.Text.Text
   is
      Result : Tui.Text.Text;
   begin
      Result.Align := T.Align;
      Result.Style := T.Style;
      for L of T.Lines loop
         for Wrapped_Line of Wrap_Line (L, Max_Width, Mode) loop
            Result.Lines.Append (Wrapped_Line);
         end loop;
      end loop;
      return Result;
   end Wrap_Text;

end Tui.Wrap;
