--  AFL++ harness for Tui.Canvas markers and shapes. Derives a bounded
--  canvas size, marker, points, lines, rectangles, circles, clears and
--  marker changes from the input and checks cell glyph and bounds safety.

with Fuzz_Support;
with Tui.Canvas;

procedure Fuzz_Canvas is
   use type Tui.Canvas.Marker;

   Data : constant String := Fuzz_Support.Read_Stdin;

   function Byte_At (Index : Natural; Default : Natural := 0)
      return Natural
   is (Fuzz_Support.Byte_At (Data, Index, Default));

   function Coord (Index : Natural) return Integer
   is (Integer (Byte_At (Index) mod 65) - 32);

   function Radius (Index : Natural) return Integer
   is (Integer (Byte_At (Index) mod 12));

   Rows : constant Natural := Byte_At (0) mod 9;
   Cols : constant Natural := Byte_At (1) mod 9;
   Mark : constant Tui.Canvas.Marker :=
     Tui.Canvas.Marker'Val (Byte_At (2) mod 6);
   C : Tui.Canvas.Canvas :=
     Tui.Canvas.Create
       (Tui.Canvas.Dot_Size (Rows), Tui.Canvas.Dot_Size (Cols), Mark);

   procedure Probe;

   procedure Probe is
   begin
      pragma Assert (Tui.Canvas.Rows_Of (C) = Rows);
      pragma Assert (Tui.Canvas.Cols_Of (C) = Cols);
      pragma Assert (Tui.Canvas.To_Cell (C, 0, 0) = " ");
      pragma Assert
        (Tui.Canvas.To_Cell
           (C, Tui.Canvas.Dot_Size (Rows + 1),
            Tui.Canvas.Dot_Size (Cols + 1)) = " ");
      pragma Assert
        (not Tui.Canvas.Is_Set
           (C,
            Tui.Canvas.Dot_Size
              (Tui.Canvas.Cols_Of (C)
               * Tui.Canvas.Resolution_X
                 (Tui.Canvas.Marker_Of (C))),
            Tui.Canvas.Dot_Size
              (Tui.Canvas.Rows_Of (C)
               * Tui.Canvas.Resolution_Y
                 (Tui.Canvas.Marker_Of (C)))));
      if Rows > 0 and then Cols > 0 then
         for R in 1 .. Rows loop
            for Col in 1 .. Cols loop
               declare
                  Glyph : constant String := Tui.Canvas.To_Cell
                    (C, Tui.Canvas.Dot_Size (R),
                     Tui.Canvas.Dot_Size (Col));
                  Set : constant Boolean := Tui.Canvas.Is_Set
                    (C,
                     Tui.Canvas.Dot_Size
                       ((Col - 1) * Tui.Canvas.Resolution_X
                          (Tui.Canvas.Marker_Of (C))),
                     Tui.Canvas.Dot_Size
                       ((R - 1) * Tui.Canvas.Resolution_Y
                          (Tui.Canvas.Marker_Of (C))));
               begin
                  pragma Assert (Glyph'Length in 1 .. 4);
                  if Set then
                     pragma Assert (Tui.Canvas.Rows_Of (C) = Rows);
                  end if;
               end;
            end loop;
         end loop;
      end if;
   end Probe;
begin
   Probe;
   for I in 0 .. 7 loop
      declare
         Base : constant Natural := 3 + I * 13;
         Op   : constant Natural := Byte_At (Base) mod 8;
      begin
         case Op is
            when 0 =>
               Tui.Canvas.Set_Point
                 (C, Coord (Base + 1), Coord (Base + 2));
            when 1 =>
               Tui.Canvas.Draw_Line
                 (C,
                  Coord (Base + 1), Coord (Base + 2),
                  Coord (Base + 3), Coord (Base + 4));
            when 2 =>
               Tui.Canvas.Draw_Rectangle
                 (C,
                  Coord (Base + 1), Coord (Base + 2),
                  Coord (Base + 3), Coord (Base + 4));
            when 3 =>
               Tui.Canvas.Fill_Rectangle
                 (C,
                  Coord (Base + 1), Coord (Base + 2),
                  Coord (Base + 3), Coord (Base + 4));
            when 4 =>
               Tui.Canvas.Draw_Circle
                 (C, Coord (Base + 1), Coord (Base + 2),
                  Radius (Base + 3));
            when 5 =>
               Tui.Canvas.Fill_Circle
                 (C, Coord (Base + 1), Coord (Base + 2),
                  Radius (Base + 3));
            when 6 =>
               Tui.Canvas.Clear (C);
            when others =>
               declare
                  New_Mark : constant Tui.Canvas.Marker :=
                    Tui.Canvas.Marker'Val
                      (Byte_At (Base + 1) mod 6);
               begin
                  Tui.Canvas.Set_Marker (C, New_Mark);
                  pragma Assert (Tui.Canvas.Marker_Of (C) = New_Mark);
               end;
         end case;
         Tui.Canvas.Set_Dot
           (C,
            Tui.Canvas.Dot_Size (Byte_At (Base + 5) mod 9),
            Tui.Canvas.Dot_Size (Byte_At (Base + 6) mod 9));
         Probe;
      end;
   end loop;
end Fuzz_Canvas;
