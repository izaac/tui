--  AFL++ harness for Tui.Buffer operations and Diff. Derives buffer and
--  clip rectangles, coordinates, cells, strings and spans from bytes and
--  checks every diff coordinate stays inside the buffer area.

with Fuzz_Support;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;

procedure Fuzz_Buffer is
   use type Tui.Geometry.Coordinate;

   Data : constant String := Fuzz_Support.Read_Stdin;

   Wide_Bytes : constant String :=
     [Character'Val (16#E7#),
      Character'Val (16#95#),
      Character'Val (16#8C#)];
   Combining_Bytes : constant String :=
     [Character'Val (16#CC#),
      Character'Val (16#81#)];
   Emoji_Bytes : constant String :=
     [Character'Val (16#F0#),
      Character'Val (16#9F#),
      Character'Val (16#98#),
      Character'Val (16#80#)];
   Malformed_Bytes : constant String :=
     [Character'Val (16#FF#),
      Character'Val (16#80#)];

   function Byte_At (Index : Natural; Default : Natural := 0) return Natural
   is (Fuzz_Support.Byte_At (Data, Index, Default));

   function Style_At (Index : Natural) return Tui.Style.Style
   is (Fuzz_Support.Style_From_Byte
         (Character'Val (Byte_At (Index) mod 256)));

   function Rect_Of
     (X, Y, W, H : Natural) return Tui.Geometry.Rect
   is ((X      => Tui.Geometry.Coordinate (X),
        Y      => Tui.Geometry.Coordinate (Y),
        Width  => Tui.Geometry.Coordinate (W),
        Height => Tui.Geometry.Coordinate (H)));

   function Symbol_For (Sel : Natural) return String;

   function Symbol_For (Sel : Natural) return String is
   begin
      case Sel mod 8 is
         when 0 => return "";
         when 1 => return " ";
         when 2 => return "A";
         when 3 => return Wide_Bytes;
         when 4 => return "e" & Combining_Bytes;
         when 5 => return Emoji_Bytes;
         when 6 => return "0123456789abcdef";
         when others => return Malformed_Bytes;
      end case;
   end Symbol_For;

   function Cell_For
     (Symbol_Sel, Style_Sel, Skip_Sel : Natural) return Tui.Buffer.Cell;

   function Cell_For
     (Symbol_Sel, Style_Sel, Skip_Sel : Natural) return Tui.Buffer.Cell
   is
   begin
      return
        (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String
           (Symbol_For (Symbol_Sel)),
         Style  => Style_At (Style_Sel),
         Skip   => Skip_Sel mod 4 = 0);
   end Cell_For;

   function Coord_X
     (B : Tui.Buffer.Buffer; Raw : Natural)
      return Tui.Geometry.Coordinate;

   function Coord_X
     (B : Tui.Buffer.Buffer; Raw : Natural)
      return Tui.Geometry.Coordinate
   is
      A : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
   begin
      if A.Width = 0 then
         return A.X;
      end if;
      return A.X + Tui.Geometry.Coordinate
        (Raw mod Natural (A.Width));
   end Coord_X;

   function Coord_Y
     (B : Tui.Buffer.Buffer; Raw : Natural)
      return Tui.Geometry.Coordinate;

   function Coord_Y
     (B : Tui.Buffer.Buffer; Raw : Natural)
      return Tui.Geometry.Coordinate
   is
      A : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
   begin
      if A.Height = 0 then
         return A.Y;
      end if;
      return A.Y + Tui.Geometry.Coordinate
        (Raw mod Natural (A.Height));
   end Coord_Y;

   procedure Check_Diff
     (Previous, Current : Tui.Buffer.Buffer);

   procedure Check_Diff
     (Previous, Current : Tui.Buffer.Buffer)
   is
      Area    : constant Tui.Geometry.Rect := Tui.Buffer.Area (Current);
      Changes : constant Tui.Buffer.Change_Vectors.Vector :=
        Tui.Buffer.Diff (Previous, Current);
      Cells   : constant Natural :=
        Natural (Area.Width) * Natural (Area.Height);
   begin
      for C of Changes loop
         pragma Assert (Tui.Geometry.Contains (Area, C.X, C.Y));
      end loop;
      pragma Assert (Natural (Changes.Length) <= Cells);
      if Tui.Geometry.Is_Empty (Area) then
         pragma Assert (Changes.Is_Empty);
      end if;
   end Check_Diff;

   Initial : constant Tui.Geometry.Rect :=
     Rect_Of (Byte_At (0) mod 5,
              Byte_At (1) mod 5,
              Byte_At (2) mod 31,
              Byte_At (3) mod 31);
   Previous : Tui.Buffer.Buffer := Tui.Buffer.Create (Initial);
   Current  : Tui.Buffer.Buffer := Tui.Buffer.Create (Initial);
   Ops      : constant Natural := 24 + Byte_At (4) mod 16;
begin
   for I in 0 .. Ops - 1 loop
      declare
         Base : constant Natural := 5 + I * 9;
         A    : constant Tui.Geometry.Rect := Tui.Buffer.Area (Current);
         W    : constant Natural := Natural (A.Width);
         H    : constant Natural := Natural (A.Height);
         Op   : constant Natural := Byte_At (Base) mod 11;
      begin
         case Op is
            when 0 =>
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    Coord_X (Current, Byte_At (Base + 1));
                  Y : constant Tui.Geometry.Coordinate :=
                    Coord_Y (Current, Byte_At (Base + 2));
               begin
                  if Tui.Geometry.Contains (A, X, Y) then
                     Tui.Buffer.Set
                       (Current, X, Y,
                        Cell_For (Byte_At (Base + 3),
                                  Base + 4,
                                  Byte_At (Base + 5)));
                  end if;
               end;

            when 1 =>
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    Coord_X (Current, Byte_At (Base + 1));
                  Y : constant Tui.Geometry.Coordinate :=
                    Coord_Y (Current, Byte_At (Base + 2));
                  S : constant String :=
                    Fuzz_Support.Cyclic
                      (Data, Base + 6, Byte_At (Base + 3) mod 17);
               begin
                  if Tui.Geometry.Contains (A, X, Y) then
                     Tui.Buffer.Set_String
                       (Current, X, Y, S, Style_At (Base + 4));
                  end if;
               end;

            when 2 =>
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    A.X + Tui.Geometry.Coordinate
                      (Byte_At (Base + 1) mod (W + 1));
                  Y : constant Tui.Geometry.Coordinate :=
                    A.Y + Tui.Geometry.Coordinate
                      (Byte_At (Base + 2) mod (H + 1));
                  S : constant Tui.Text.Span :=
                    Tui.Text.To_Span
                      (Fuzz_Support.Cyclic
                         (Data, Base + 3, Byte_At (Base + 4) mod 16),
                       Style_At (Base + 5));
               begin
                  Tui.Buffer.Set_Span (Current, X, Y, S);
               end;

            when 3 =>
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    A.X + Tui.Geometry.Coordinate
                      (Byte_At (Base + 1) mod (W + 1));
                  Y : constant Tui.Geometry.Coordinate :=
                    A.Y + Tui.Geometry.Coordinate
                      (Byte_At (Base + 2) mod (H + 1));
                  L : constant Tui.Text.Line :=
                    Fuzz_Support.Styled_Line
                      (Fuzz_Support.Cyclic
                         (Data, Base + 3, Byte_At (Base + 4) mod 20),
                       Base + 5,
                       Tui.Text.Alignment'Val
                         (Byte_At (Base + 6) mod 3));
               begin
                  Tui.Buffer.Set_Line
                    (Current, X, Y, L,
                     Max_Width => Byte_At (Base + 7) mod 20);
               end;

            when 4 =>
               declare
                  Clip : constant Tui.Geometry.Rect :=
                    Rect_Of
                      (Natural (A.X) + Byte_At (Base + 1) mod 12,
                       Natural (A.Y) + Byte_At (Base + 2) mod 12,
                       Byte_At (Base + 3) mod 20,
                       Byte_At (Base + 4) mod 12);
                  X : constant Tui.Geometry.Coordinate :=
                    A.X + Tui.Geometry.Coordinate
                      (Byte_At (Base + 5) mod (W + 2));
                  Y : constant Tui.Geometry.Coordinate :=
                    A.Y + Tui.Geometry.Coordinate
                      (Byte_At (Base + 6) mod (H + 2));
                  L : constant Tui.Text.Line :=
                    Fuzz_Support.Styled_Line
                      (Fuzz_Support.Cyclic
                         (Data, Base + 7, Byte_At (Base + 8) mod 24),
                       Base + 1,
                       Tui.Text.Alignment'Val
                         (Byte_At (Base + 2) mod 3));
               begin
                  Tui.Buffer.Set_Line_Clipped
                    (Current, X, Y, L, Clip,
                     Max_Width  => Byte_At (Base + 3) mod 24,
                     Skip_Cells => Byte_At (Base + 4) mod 8);
               end;

            when 5 =>
               declare
                  R : constant Tui.Geometry.Rect :=
                    Rect_Of
                      (Natural (A.X) + Byte_At (Base + 1) mod 8,
                       Natural (A.Y) + Byte_At (Base + 2) mod 8,
                       Byte_At (Base + 3) mod 12,
                       Byte_At (Base + 4) mod 12);
               begin
                  Tui.Buffer.Set_Style (Current, R, Style_At (Base + 5));
               end;

            when 6 =>
               declare
                  R : constant Tui.Geometry.Rect :=
                    Rect_Of
                      (Natural (A.X) + Byte_At (Base + 1) mod 8,
                       Natural (A.Y) + Byte_At (Base + 2) mod 8,
                       Byte_At (Base + 3) mod 12,
                       Byte_At (Base + 4) mod 12);
               begin
                  Tui.Buffer.Clear_Area (Current, R);
                  Check_Diff (Previous, Current);
               end;

            when 7 =>
               Tui.Buffer.Fill
                 (Current,
                  Cell_For (Byte_At (Base + 1),
                            Base + 2,
                            Byte_At (Base + 3)));

            when 8 =>
               declare
                  New_Area : constant Tui.Geometry.Rect :=
                    Rect_Of
                      (Byte_At (Base + 1) mod 4,
                       Byte_At (Base + 2) mod 4,
                       Byte_At (Base + 3) mod 31,
                       Byte_At (Base + 4) mod 31);
               begin
                  Tui.Buffer.Resize (Current, New_Area);
                  Tui.Buffer.Resize (Previous, New_Area);
               end;

            when 9 =>
               declare
                  X : constant Tui.Geometry.Coordinate :=
                    Coord_X (Current, Byte_At (Base + 1));
                  Y : constant Tui.Geometry.Coordinate :=
                    Coord_Y (Current, Byte_At (Base + 2));
               begin
                  if Tui.Geometry.Contains (A, X, Y) then
                     declare
                        C : constant Tui.Buffer.Cell :=
                          Tui.Buffer.Get (Current, X, Y);
                     begin
                        pragma Assert
                          (Tui.Buffer.Symbol_Strings.Length (C.Symbol) <= 32);
                     end;
                  end if;
               end;

            when others =>
               Tui.Buffer.Swap (Previous, Current);
         end case;
      end;
   end loop;

   Check_Diff (Previous, Current);

   declare
      Self_Changes : constant Tui.Buffer.Change_Vectors.Vector :=
        Tui.Buffer.Diff (Current, Current);
      A : constant Tui.Geometry.Rect := Tui.Buffer.Area (Current);
   begin
      for C of Self_Changes loop
         pragma Assert (Tui.Geometry.Contains (A, C.X, C.Y));
      end loop;
   end;
end Fuzz_Buffer;
