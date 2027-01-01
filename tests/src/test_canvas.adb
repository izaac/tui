with AUnit;
with AUnit.Assertions;
with Tui.Buffer;
with Tui.Canvas;
with Tui.Geometry;
with Tui.Style;
with Tui.Terminal;
with Tui.Testing;

package body Test_Canvas is

   use AUnit.Assertions;
   use type Tui.Style.Named_Color;
   use type Tui.Canvas.Marker;
   use type Tui.Geometry.Coordinate;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Origin_Bit'Access, "origin bit");
      Register_Routine (T, Test_High_Mask_Encoding'Access, "high mask");
      Register_Routine (T, Test_Horizontal_Line'Access, "horizontal line");
      Register_Routine (T, Test_Diagonal_Line'Access, "diagonal line");
      Register_Routine (T, Test_Clip'Access, "clip");
      Register_Routine (T, Test_Clear'Access, "clear");
      Register_Routine
        (T, Test_Full_Diagonal_Encoding'Access, "full diagonal encoding");
      Register_Routine
        (T, Test_Markers'Access, "marker glyph mapping and set marker");
      Register_Routine
        (T, Test_Shapes'Access, "rectangle, circle and clipping shapes");
      Register_Routine
        (T, Test_Snapshot_Markers'Access, "canvas markers snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      (AUnit.Format ("Tui.Canvas"));

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Origin_Bit
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Assert (Tui.Canvas.To_Cell (C, 1, 1) = " ", "empty cell");
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "dot set");
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A0#),
               Character'Val (16#81#)], "origin mask");
   end Test_Origin_Bit;

   procedure Test_High_Mask_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      --  Dot (0,3) sets bit 6 (mask 64): second byte advances to A1.
      Tui.Canvas.Set_Dot (C, 0, 3);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A1#),
               Character'Val (16#80#)], "mask 64 encoding");
      --  Dot (1,3) adds bit 7 (mask 192): E2 A3 80.
      Tui.Canvas.Set_Dot (C, 1, 3);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#A3#),
               Character'Val (16#80#)], "mask 192 encoding");
   end Test_High_Mask_Encoding;

   procedure Test_Horizontal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 2);
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 3, 0);
      for X in 0 .. 3 loop
         Assert (Tui.Canvas.Is_Set (C, Tui.Canvas.Dot_Size (X), 0),
                 "horizontal dot");
      end loop;
   end Test_Horizontal_Line;

   procedure Test_Diagonal_Line
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 2);
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 3, 3);
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "start");
      Assert (Tui.Canvas.Is_Set (C, 3, 3), "end");
      Assert (Tui.Canvas.Is_Set (C, 1, 1), "middle");
   end Test_Diagonal_Line;

   procedure Test_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Tui.Canvas.Draw_Line (C, -4, -4, 6, 6);
      --  No exception, and dots inside the bounds are set.
      Assert (Tui.Canvas.Is_Set (C, 0, 0), "clipped line hits origin");
   end Test_Clip;

   procedure Test_Clear
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (1, 1);
   begin
      Tui.Canvas.Set_Dot (C, 1, 3);
      Assert (Tui.Canvas.Is_Set (C, 1, 3), "set before clear");
      Tui.Canvas.Clear (C);
      Assert (not Tui.Canvas.Is_Set (C, 1, 3), "cleared");
   end Test_Clear;

   procedure Test_Full_Diagonal_Encoding
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (20, 60);
      Seen : Natural := 0;
   begin
      Tui.Canvas.Draw_Line (C, 0, 0, 119, 79);
      for R in 1 .. 20 loop
         for Col in 1 .. 60 loop
            declare
               S : constant String :=
                 Tui.Canvas.To_Cell
                   (C, Tui.Canvas.Dot_Size (R), Tui.Canvas.Dot_Size (Col));
            begin
               Assert (S'Length in 1 | 3, "cell length");
               if S /= " " then
                  Seen := Seen + 1;
               end if;
            end;
         end loop;
      end loop;
      Assert (Seen >= 60, "line cells present");
   end Test_Full_Diagonal_Encoding;

   function Named
     (C : Tui.Style.Named_Color) return Tui.Style.Optional_Color
   is
     (Tui.Style.To_Optional (Tui.Style.Named (C)));

   function Fg (C : Tui.Style.Named_Color) return Tui.Style.Style is
     ((Fg        => Named (C),
       Bg        => Tui.Style.Default_Style.Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   procedure Test_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas;
   begin
      Assert (Tui.Canvas.Resolution_X (Tui.Canvas.Braille) = 2
              and then Tui.Canvas.Resolution_Y (Tui.Canvas.Braille) = 4,
              "braille resolution is 2x4");
      Assert (Tui.Canvas.Resolution_X (Tui.Canvas.Quadrant) = 2
              and then Tui.Canvas.Resolution_Y (Tui.Canvas.Quadrant) = 2,
              "quadrant resolution is 2x2");
      Assert (Tui.Canvas.Resolution_Y (Tui.Canvas.HalfBlock) = 2,
              "half block resolution is 1x2");
      Assert (Tui.Canvas.Resolution_X (Tui.Canvas.Block) = 1
              and then Tui.Canvas.Resolution_Y (Tui.Canvas.Dot) = 1,
              "single cell markers are 1x1");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.Block);
      Assert (Tui.Canvas.Marker_Of (C) = Tui.Canvas.Block,
              "marker stored");
      Assert (Tui.Canvas.To_Cell (C, 1, 1) = " ", "block empty");
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#88#)], "block glyph full block");
      Tui.Canvas.Draw_Line (C, 0, 0, 99, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#88#)], "clip keeps single cell");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.Bar);
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#84#)], "bar glyph lower half block");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.Dot);
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#80#),
               Character'Val (16#A2#)], "dot glyph bullet");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.HalfBlock);
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#80#)], "half block upper glyph");
      Tui.Canvas.Clear (C);
      Tui.Canvas.Set_Dot (C, 0, 1);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#84#)], "half block lower glyph");
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#88#)], "half block both pixels");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.Quadrant);
      Tui.Canvas.Set_Dot (C, 0, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#98#)], "quadrant top-left");
      Tui.Canvas.Set_Dot (C, 1, 0);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#80#)], "quadrant top row");
      Tui.Canvas.Set_Dot (C, 0, 1);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#9B#)], "quadrant three corners");
      Tui.Canvas.Set_Dot (C, 1, 1);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) =
              [Character'Val (16#E2#), Character'Val (16#96#),
               Character'Val (16#88#)], "quadrant full");

      C := Tui.Canvas.Create (1, 1, Tui.Canvas.Braille);
      Tui.Canvas.Set_Dot (C, 1, 3);
      Tui.Canvas.Set_Marker (C, Tui.Canvas.Block);
      Assert (Tui.Canvas.Marker_Of (C) = Tui.Canvas.Block
              and then not Tui.Canvas.Is_Set (C, 0, 0)
              and then Tui.Canvas.To_Cell (C, 1, 1) = " ",
              "Set_Marker changes grid and clears dots");
      Tui.Canvas.Set_Dot (C, 5, 5);
      Assert (Tui.Canvas.To_Cell (C, 1, 1) = " ",
              "out of range dot ignored");
      Assert (Tui.Canvas.To_Cell (C, 0, 0) = " "
              and then Tui.Canvas.To_Cell (C, 2, 1) = " "
              and then Tui.Canvas.To_Cell (C, 1, 2) = " ",
              "To_Cell out of range is blank");

      declare
         E : constant Tui.Canvas.Canvas := Tui.Canvas.Create (0, 0);
      begin
         Assert (Tui.Canvas.Rows_Of (E) = 0
                 and then Tui.Canvas.Cols_Of (E) = 0,
                 "empty canvas dimensions");
         Assert (Tui.Canvas.To_Cell (E, 1, 1) = " ",
                 "empty canvas To_Cell is blank");
      end;
   end Test_Markers;

   procedure Test_Shapes
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      C : Tui.Canvas.Canvas := Tui.Canvas.Create (3, 4, Tui.Canvas.Block);
   begin
      Tui.Canvas.Draw_Rectangle (C, 0, 0, 3, 2);
      Assert (Tui.Canvas.Is_Set (C, 0, 0)
              and then Tui.Canvas.Is_Set (C, 3, 2)
              and then Tui.Canvas.Is_Set (C, 1, 0)
              and then Tui.Canvas.Is_Set (C, 0, 1),
              "rectangle outline set");
      Assert (not Tui.Canvas.Is_Set (C, 1, 1)
              and then not Tui.Canvas.Is_Set (C, 2, 1),
              "rectangle interior clear");
      Tui.Canvas.Fill_Rectangle (C, 3, 2, 0, 0);
      Assert (Tui.Canvas.Is_Set (C, 1, 1)
              and then Tui.Canvas.Is_Set (C, 2, 1),
              "Fill_Rectangle reversed corners fills interior");

      Tui.Canvas.Clear (C);
      Tui.Canvas.Fill_Rectangle (C, -5, -5, 1, 1);
      Assert (Tui.Canvas.Is_Set (C, 0, 0)
              and then Tui.Canvas.Is_Set (C, 1, 1)
              and then not Tui.Canvas.Is_Set (C, 2, 2),
              "Fill_Rectangle clips at grid edges");
      Tui.Canvas.Clear (C);
      Tui.Canvas.Fill_Rectangle (C, 10, 10, 20, 20);
      Assert (not Tui.Canvas.Is_Set (C, 1, 1),
              "Fill_Rectangle outside grid unchanged");
      Tui.Canvas.Set_Point (C, -1, 0);
      Tui.Canvas.Set_Point (C, 0, -1);
      Tui.Canvas.Set_Point (C, 100, 100);
      Assert (not Tui.Canvas.Is_Set (C, 0, 0),
              "Set_Point clips out of range");

      declare
         Cir : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (5, 9, Tui.Canvas.Block);
      begin
         Tui.Canvas.Draw_Circle (Cir, 4, 2, 2);
         Assert (Tui.Canvas.Is_Set (Cir, 2, 2)
                 and then Tui.Canvas.Is_Set (Cir, 6, 2)
                 and then Tui.Canvas.Is_Set (Cir, 4, 0)
                 and then Tui.Canvas.Is_Set (Cir, 4, 4),
                 "circle outline extremes set");
         Assert (not Tui.Canvas.Is_Set (Cir, 4, 2),
                 "circle outline center clear");
         Tui.Canvas.Fill_Circle (Cir, 4, 2, 2);
         Assert (Tui.Canvas.Is_Set (Cir, 4, 2)
                 and then Tui.Canvas.Is_Set (Cir, 3, 1)
                 and then not Tui.Canvas.Is_Set (Cir, 0, 0),
                 "filled circle center set, corner clear");

         Tui.Canvas.Clear (Cir);
         Tui.Canvas.Draw_Circle (Cir, 4, 2, -3);
         Tui.Canvas.Fill_Circle (Cir, 4, 2, -1);
         Assert (not Tui.Canvas.Is_Set (Cir, 4, 2),
                 "negative radius ignored");
         Tui.Canvas.Draw_Circle (Cir, Integer'Last, Integer'Last,
                                Integer'Last);
         Tui.Canvas.Fill_Circle (Cir, Integer'First, Integer'First,
                                Integer'Last);
         Assert (Tui.Canvas.Rows_Of (Cir) = 5,
                 "extreme circle inputs are safe");
      end;

      declare
         Big : Tui.Canvas.Canvas := Tui.Canvas.Create (2, 2);
      begin
         Tui.Canvas.Draw_Line
           (Big, Integer'First, Integer'First,
            Integer'Last, Integer'Last);
         Tui.Canvas.Draw_Line (Big, -1000000000, 0, -999999999, 0);
         Assert (Tui.Canvas.Is_Set (Big, 0, 0),
                 "extreme diagonal line clips and draws safely");
      end;
   end Test_Shapes;

   procedure Put_Canvas
     (B  : in out Tui.Buffer.Buffer;
      Cv : Tui.Canvas.Canvas;
      X0 : Tui.Geometry.Coordinate;
      Y0 : Tui.Geometry.Coordinate;
      St : Tui.Style.Style)
   is
      Rows : constant Natural := Tui.Canvas.Rows_Of (Cv);
      Cols : constant Natural := Tui.Canvas.Cols_Of (Cv);
   begin
      for Row in 1 .. Rows loop
         for Col in 1 .. Cols loop
            declare
               Sym : constant String := Tui.Canvas.To_Cell
                 (Cv, Tui.Canvas.Dot_Size (Row),
                  Tui.Canvas.Dot_Size (Col));
               X : constant Tui.Geometry.Coordinate :=
                 X0 + Tui.Geometry.Coordinate (Col - 1);
               Y : constant Tui.Geometry.Coordinate :=
                 Y0 + Tui.Geometry.Coordinate (Row - 1);
            begin
               if Sym /= " " and then Tui.Geometry.Contains
                 (Tui.Buffer.Area (B), X, Y)
               then
                  Tui.Buffer.Set
                    (B, X, Y,
                     (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String
                        (Sym),
                      Style  => St,
                      Skip   => False));
               end if;
            end;
         end loop;
      end loop;
   end Put_Canvas;

   procedure Draw_Markers (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
   begin
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (3, 5, Tui.Canvas.Braille);
      begin
         Tui.Canvas.Draw_Line (C, 0, 0, 9, 11);
         Tui.Canvas.Draw_Circle (C, 5, 5, 4);
         Put_Canvas (B, C, 1, 0, Fg (Tui.Style.Light_Cyan));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (3, 5, Tui.Canvas.Block);
      begin
         Tui.Canvas.Draw_Rectangle (C, 0, 0, 4, 2);
         Put_Canvas (B, C, 7, 0, Fg (Tui.Style.Light_Green));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (3, 5, Tui.Canvas.Dot);
      begin
         Tui.Canvas.Draw_Line (C, 0, 2, 4, 0);
         Tui.Canvas.Set_Dot (C, 2, 1);
         Put_Canvas (B, C, 13, 0, Fg (Tui.Style.Light_Yellow));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (3, 5, Tui.Canvas.Bar);
      begin
         Tui.Canvas.Fill_Rectangle (C, 0, 1, 4, 2);
         Put_Canvas (B, C, 19, 0, Fg (Tui.Style.Light_Red));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (2, 6, Tui.Canvas.HalfBlock);
      begin
         Tui.Canvas.Fill_Circle (C, 5, 3, 4);
         Put_Canvas (B, C, 1, 4, Fg (Tui.Style.Light_Magenta));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (2, 6, Tui.Canvas.Quadrant);
      begin
         Tui.Canvas.Draw_Line (C, 0, 0, 11, 3);
         Put_Canvas (B, C, 9, 4, Fg (Tui.Style.Light_Blue));
      end;
      declare
         C : Tui.Canvas.Canvas :=
           Tui.Canvas.Create (2, 6, Tui.Canvas.Block);
      begin
         Tui.Canvas.Fill_Circle (C, 5, 1, 3);
         Put_Canvas (B, C, 17, 4, Fg (Tui.Style.Light_Green));
      end;
   end Draw_Markers;

   procedure Test_Snapshot_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 24, Height => 6);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Markers'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/canvas_markers.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/canvas_markers.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Markers;

end Test_Canvas;