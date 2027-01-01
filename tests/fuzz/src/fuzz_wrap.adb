--  AFL++ harness for Tui.Wrap. The first byte is Max_Width, the second
--  selects the wrap mode, the rest is wrapped as styled text.

with Ada.Strings.Unbounded;
with Fuzz_Support;
with Tui.Style;
with Tui.Text;
with Tui.Wrap;

procedure Fuzz_Wrap is
   use type Tui.Style.Style;
   use type Tui.Text.Alignment;
   use type Tui.Wrap.Wrap_Mode;

   Data      : constant String := Fuzz_Support.Read_Stdin;
   Max_Width : constant Natural :=
     (if Data'Length > 0 then Character'Pos (Data (Data'First)) else 0);
   Mode      : constant Tui.Wrap.Wrap_Mode :=
     (if Data'Length > 1 then
        Tui.Wrap.Wrap_Mode'Val
          (Character'Pos (Data (Data'First + 1)) mod 3)
      else
        Tui.Wrap.Trim);
   Text_Bytes : constant String :=
     (if Data'Length > 2 then Data (Data'First + 2 .. Data'Last) else "");
   Align     : constant Tui.Text.Alignment :=
     Tui.Text.Alignment'Val (Max_Width mod 3);
   T         : constant Tui.Text.Text :=
     Fuzz_Support.Styled_Text (Text_Bytes, Align, Max_Width);

   procedure Check_Line
     (L         : Tui.Text.Line;
      Width     : Natural;
      W_Mode    : Tui.Wrap.Wrap_Mode;
      Out_Lines : Tui.Text.Line_Vectors.Vector);

   procedure Check_Line
     (L         : Tui.Text.Line;
      Width     : Natural;
      W_Mode    : Tui.Wrap.Wrap_Mode;
      Out_Lines : Tui.Text.Line_Vectors.Vector)
   is
   begin
      pragma Assert (not Out_Lines.Is_Empty);
      for Out_Line of Out_Lines loop
         declare
            OW : constant Natural := Tui.Text.Width (Out_Line);
         begin
            pragma Assert
              (OW <= Width
               or else Width < 2
               or else W_Mode = Tui.Wrap.None);
            pragma Assert (Out_Line.Align = L.Align);
            pragma Assert (Out_Line.Style = L.Style);
            if Width = 0 and then W_Mode /= Tui.Wrap.None then
               pragma Assert (OW = 0);
            end if;
         end;
      end loop;
      if W_Mode = Tui.Wrap.None then
         pragma Assert
           (Natural (Out_Lines (1).Spans.Length)
            = Natural (L.Spans.Length));
         for I in 1 .. Natural (L.Spans.Length) loop
            pragma Assert
              (Ada.Strings.Unbounded.To_String
                 (Out_Lines (1).Spans (I).Content)
               = Ada.Strings.Unbounded.To_String (L.Spans (I).Content));
            pragma Assert (Out_Lines (1).Spans (I).Style = L.Spans (I).Style);
         end loop;
      end if;
   end Check_Line;

   Sweep_Src : constant Tui.Text.Line :=
     Fuzz_Support.Styled_Line
       (Fuzz_Support.Cyclic
          (Text_Bytes, 0, Natural'Min (Text_Bytes'Length, 48)),
        Max_Width, Align);
begin
   for L of T.Lines loop
      Check_Line (L, Max_Width, Mode,
                  Tui.Wrap.Wrap_Line (L, Max_Width, Mode));
   end loop;

   declare
      Wrapped : constant Tui.Text.Text :=
        Tui.Wrap.Wrap_Text (T, Max_Width, Mode);
   begin
      pragma Assert (Wrapped.Align = T.Align);
      pragma Assert (Wrapped.Style = T.Style);
      pragma Assert (not Wrapped.Lines.Is_Empty);
      for L of Wrapped.Lines loop
         declare
            LW : constant Natural := Tui.Text.Width (L);
         begin
            pragma Assert
              (LW <= Max_Width
               or else Max_Width < 2
               or else Mode = Tui.Wrap.None);
            pragma Assert (L.Align = T.Align);
         end;
      end loop;
   end;

   --  Bounded width sweep on a short, styled slice.
   for W in 1 .. 20 loop
      for M in Tui.Wrap.Wrap_Mode loop
         declare
            Out_Lines : constant Tui.Text.Line_Vectors.Vector :=
              Tui.Wrap.Wrap_Line (Sweep_Src, W, M);
         begin
            Check_Line (Sweep_Src, W, M, Out_Lines);
         end;
      end loop;
   end loop;
end Fuzz_Wrap;
