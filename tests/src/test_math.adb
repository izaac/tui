with AUnit.Assertions;
with Tui.Buffer;
with Tui.Canvas;
with Tui.Canvas_Math;
with Tui.Chart_Math;
with Tui.Gauge_Math;
with Tui.Geometry;
with Tui.Marker_Math;
with Tui.Math;
with Tui.Scrollbar_Math;
with Tui.Sparkline_Math;
with Tui.Style;
with Tui.Text;
with Tui.Widgets.Chart;
with Tui.Widgets.Render_Support;

package body Test_Math is

   use AUnit.Assertions;
   use type Tui.Canvas.Marker;
   use type Tui.Geometry.Coordinate;
   use type Tui.Widgets.Chart.Marker;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Scrollbar_Math'Access,
         "Scrollbar math scaling, clamping and overflow boundaries");
      Register_Routine
        (T, Test_Canvas_Math'Access,
         "Canvas math resolutions, bit mapping, clipping and line steps");
      Register_Routine
        (T, Test_Chart_Math'Access,
         "Chart math marker limits, cell clamps and coordinate clamps");
      Register_Routine
        (T, Test_Gauge_Math'Access,
         "Gauge math eighths, clamping and centered label offsets");
      Register_Routine
        (T, Test_Sparkline_Math'Access,
         "Sparkline math scaling, visibility and direction indices");
      Register_Routine
        (T, Test_Saturating_Math'Access,
         "Shared saturating and clamping math boundaries");
      Register_Routine
        (T, Test_Marker_Consistency'Access,
         "Shared marker table mapping consistency across all markers");
      Register_Routine
        (T, Test_Widget_Support'Access,
         "Widget render support formatting, alignment and glyphs");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Math");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Scrollbar_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package S renames Tui.Scrollbar_Math;
      Len, Start, After : Natural;
   begin
      Assert (S.Mul_Div (0, 10, 3) = 0, "zero product");
      Assert (S.Mul_Div (7, 5, 3) = 11, "floor quotient");
      Assert (S.Mul_Div (Natural'Last, 1, 1) = Natural'Last,
              "identity max");
      Assert (S.Mul_Div (Natural'Last, Natural'Last, 1) = Natural'Last,
              "saturating max product");
      Assert
        (S.Mul_Div (Natural'Last, Natural'Last, Natural'Last) =
           Natural'Last,
         "max ratio stays in range");

      Assert (S.Thumb_Length (0, 10, 100) = 1, "zero viewport floor");
      Assert (S.Thumb_Length (100, 10, 100) = 10, "full viewport fills");
      Assert (S.Thumb_Length (250, 10, 100) = 10, "oversized clamps");
      Assert (S.Thumb_Length (25, 10, 100) = 2, "proportional thumb");
      Assert (S.Thumb_Length (1, 1, 1) = 1, "single cell track");
      Assert
        (S.Thumb_Length
           (Natural'Last, Natural'Last, Natural'Last) = Natural'Last,
         "max inputs clamp to track");

      S.Thumb_Bounds (25, 10, 100, 50, Len, Start, After);
      Assert (Len = 2 and then Start = 4 and then After = 4,
              "scrollbar travel mapping");
      S.Thumb_Bounds (25, 10, 100, 99, Len, Start, After);
      Assert (Start = 8 and then After = 0, "end position reaches travel");
      S.Thumb_Bounds (25, 10, 100, 1000, Len, Start, After);
      Assert (Start = 8 and then After = 0, "position clamps to max");
      S.Thumb_Bounds (1, 1, 1, 5, Len, Start, After);
      Assert (Len = 1 and then Start = 0 and then After = 0,
              "single cell has no travel");
      S.Thumb_Bounds
        (Natural'Last, Natural'Last, Natural'Last, Natural'Last,
         Len, Start, After);
      Assert (Len = Natural'Last and then Start = 0 and then After = 0,
              "max thumb bounds stay safe");
   end Test_Scrollbar_Math;

   procedure Test_Canvas_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package C renames Tui.Canvas_Math;
      Row, Col, OX, OY : Natural;
      PX, PY : Natural;
      LX, RX, TY, BY : Natural;
      Ok : Boolean;
      DX, DY, SX, SY, Err : Long_Long_Integer;
      Step : C.Line_Step;
   begin
      Assert (C.Resolution_X (C.Braille) = 2, "braille x");
      Assert (C.Resolution_Y (C.Braille) = 4, "braille y");
      Assert (C.Resolution_X (C.Quadrant) = 2, "quadrant x");
      Assert (C.Resolution_Y (C.Quadrant) = 2, "quadrant y");
      Assert (C.Resolution_X (C.HalfBlock) = 1, "half block x");
      Assert (C.Resolution_Y (C.HalfBlock) = 2, "half block y");
      Assert (C.Resolution_X (C.Block) = 1, "block x");
      Assert (C.Resolution_Y (C.Block) = 1, "block y");

      Assert (C.Max_Grid_X (0, C.Braille) = -1, "empty x");
      Assert (C.Max_Grid_Y (0, C.Braille) = -1, "empty y");
      Assert (C.Max_Grid_X (4096, C.Braille) = 8191, "braille max x");
      Assert (C.Max_Grid_Y (4096, C.Braille) = 16383, "braille max y");
      Assert (C.Max_Grid_X (4096, C.Block) = 4095, "block max x");
      Assert (C.Max_Grid_Y (4096, C.Dot) = 4095, "dot max y");

      C.Cell_Bits (0, 0, 2, 4, Row, Col, OX, OY);
      Assert (Row = 1 and then Col = 1 and then OX = 0 and then OY = 0,
              "origin cell bits");
      C.Cell_Bits (1, 3, 2, 4, Row, Col, OX, OY);
      Assert (Row = 1 and then Col = 1 and then OX = 1 and then OY = 3,
              "top right braille bits");
      C.Cell_Bits (4096, 4096, 2, 4, Row, Col, OX, OY);
      Assert (Row = 1025 and then Col = 2049
              and then OX = 0 and then OY = 0,
              "max dot cell bits");
      Assert (C.Bit_Index (1, 3, 2) = 7, "max bit index");
      Assert (C.Bit_Index (0, 0, 1) = 0, "min bit index");

      C.Clip_Point (0, 0, 0, 0, PX, PY, Ok);
      Assert (Ok and then PX = 0 and then PY = 0, "point corner");
      C.Clip_Point (8191, 16383, 8191, 16383, PX, PY, Ok);
      Assert (Ok and then PX = 8191 and then PY = 16383,
              "point max corner");
      C.Clip_Point (-1, 0, 8191, 16383, PX, PY, Ok);
      Assert (not Ok and then PX = 0 and then PY = 0,
              "negative point clipped");
      C.Clip_Point (8192, 0, 8191, 16383, PX, PY, Ok);
      Assert (not Ok, "oversized x clipped");
      C.Clip_Point (0, 0, -1, 16383, PX, PY, Ok);
      Assert (not Ok, "empty grid point clipped");

      C.Clip_Rectangle
        (10, 20, 0, 5, 100, 100, LX, RX, TY, BY, Ok);
      Assert (Ok and then LX = 0 and then RX = 10
              and then TY = 5 and then BY = 20,
              "reversed rectangle clipped");
      C.Clip_Rectangle
        (-10, -10, 200, 200, 100, 100, LX, RX, TY, BY, Ok);
      Assert (Ok and then LX = 0 and then RX = 100
              and then TY = 0 and then BY = 100,
              "oversized rectangle clipped");
      C.Clip_Rectangle
        (50, 50, 60, 60, 10, 10, LX, RX, TY, BY, Ok);
      Assert (not Ok and then LX = 0 and then RX = 0
              and then TY = 0 and then BY = 0,
              "outside rectangle rejected");
      C.Clip_Rectangle
        (4, 4, 4, 4, 4, 4, LX, RX, TY, BY, Ok);
      Assert (Ok and then LX = 4 and then RX = 4
              and then TY = 4 and then BY = 4,
              "single cell rectangle");
      C.Clip_Rectangle
        (0, 0, 1, 1, -1, 10, LX, RX, TY, BY, Ok);
      Assert (not Ok, "empty max rectangle rejected");

      C.Line_State (0, 0, 3, 3, DX, DY, SX, SY, Err);
      Assert (DX = 3 and then DY = -3 and then SX = 1 and then SY = 1
              and then Err = 0,
              "diagonal line state");
      C.Line_State (3, 3, 0, 0, DX, DY, SX, SY, Err);
      Assert (DX = 3 and then DY = -3 and then SX = -1 and then SY = -1
              and then Err = 0,
              "reverse diagonal line state");
      C.Line_State (5, 2, 5, 7, DX, DY, SX, SY, Err);
      Assert (DX = 0 and then DY = -5 and then SX = -1 and then SY = 1
              and then Err = -5,
              "vertical line state");

      Step := C.Advance (0, 0, 0, 3, -3, 1, 1);
      Assert (Step.X = 1 and then Step.Y = 1 and then Step.Err = 0,
              "diagonal advance");
      Step := C.Advance (0, 0, 3, 3, 0, 1, -1);
      Assert (Step.X = 1 and then Step.Y = 0 and then Step.Err = 3,
              "horizontal advance");
      Step := C.Advance (16383, 16383, 100000, 16383, -16383, -1, -1);
      Assert (Step.X = 16382 and then Step.Y = 16383
              and then Step.Err = 83617,
              "boundary advance");
   end Test_Canvas_Math;

   procedure Test_Chart_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package C renames Tui.Chart_Math;
   begin
      Assert (C.Res_X (C.Braille) = 2 and then C.Res_Y (C.Braille) = 4,
              "braille chart resolution");
      Assert (C.Res_X (C.Dot) = 1 and then C.Res_Y (C.Dot) = 1,
              "dot chart resolution");
      Assert (C.Res_X (C.Block) = 1 and then C.Res_Y (C.Block) = 1,
              "block chart resolution");
      Assert (C.Res_X (C.Bar) = 1 and then C.Res_Y (C.Bar) = 1,
              "bar chart resolution");
      Assert (C.Res_X (C.HalfBlock) = 1
              and then C.Res_Y (C.HalfBlock) = 2,
              "half block chart resolution");
      Assert (C.Res_X (C.Quadrant) = 2
              and then C.Res_Y (C.Quadrant) = 2,
              "quadrant chart resolution");

      Assert (C.Max_Cols (C.Braille) = 2048, "braille max cols");
      Assert (C.Max_Rows (C.Braille) = 1024, "braille max rows");
      Assert (C.Max_Cols (C.Quadrant) = 2048, "quadrant max cols");
      Assert (C.Max_Rows (C.Quadrant) = 2048, "quadrant max rows");
      Assert (C.Max_Cols (C.HalfBlock) = 4096, "half block max cols");
      Assert (C.Max_Rows (C.HalfBlock) = 2048, "half block max rows");
      Assert (C.Max_Cols (C.Dot) = 4096, "dot max cols");
      Assert (C.Max_Rows (C.Dot) = 4096, "dot max rows");

      Assert (C.Clamp_Cells (0, 4096) = 0, "zero cell dim");
      Assert (C.Clamp_Cells (5000, 4096) = 4096, "oversized cell dim");
      Assert (C.Clamp_Cells (10, 4096) = 10, "in range cell dim");
      Assert (C.Clamp_Cells (10, 0) = 0, "zero max cell dim");
      Assert (C.Clamp_Cells (Natural'Last, 4096) = 4096,
              "max cell dim clamp");

      Assert (C.Grid_Dots (0, 4) = 0, "zero grid dots");
      Assert (C.Grid_Dots (1024, 4) = 4096, "braille grid dots");
      Assert (C.Grid_Dots (2048, 2) = 4096, "quadrant grid dots");
      Assert (C.Grid_Dots (4096, 1) = 4096, "single dot grid");
      Assert (C.Grid_Dots (4096, 4) = 16384, "max grid dots");

      Assert (C.Clamp_Coordinate (Long_Long_Integer'First) = 0,
              "min coordinate clamps");
      Assert (C.Clamp_Coordinate (-1) = 0, "negative coordinate clamps");
      Assert (C.Clamp_Coordinate (0) = 0, "zero coordinate");
      Assert
        (C.Clamp_Coordinate (Long_Long_Integer (Tui.Geometry.Coordinate'Last))
           = Tui.Geometry.Coordinate'Last,
         "max coordinate");
      Assert
        (C.Clamp_Coordinate
           (Long_Long_Integer (Tui.Geometry.Coordinate'Last) + 1)
           = Tui.Geometry.Coordinate'Last,
         "above max coordinate clamps");
      Assert (C.Clamp_Coordinate (Long_Long_Integer'Last)
              = Tui.Geometry.Coordinate'Last,
              "huge coordinate clamps");
      Assert (C.Clamp_Coordinate (42) = 42, "in range coordinate");
   end Test_Chart_Math;

   procedure Test_Gauge_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package G renames Tui.Gauge_Math;
      Clamped, Offset : Natural;
   begin
      Assert (G.Max_Eighths (0) = 0, "zero max eighths");
      Assert (G.Max_Eighths (1) = 8, "single cell max eighths");
      Assert (G.Max_Eighths (10) = 80, "ten cells max eighths");
      Assert
        (G.Max_Eighths (Natural'Last) =
           Long_Long_Integer (Natural'Last) * 8,
         "max width eighths");

      Assert (G.Clamp_Eighths (0, 80) = 0, "zero eighths");
      Assert (G.Clamp_Eighths (40, 80) = 40, "within eighths");
      Assert (G.Clamp_Eighths (80, 80) = 80, "equal eighths");
      Assert (G.Clamp_Eighths (81, 80) = 80, "oversized eighths");
      Assert (G.Clamp_Eighths (0, 0) = 0, "zero max eighths clamp");
      Assert (G.Clamp_Eighths (Long_Long_Integer'Last,
                               Long_Long_Integer'Last)
              = Long_Long_Integer'Last,
              "max eighths clamp");

      Assert (G.Full_Cells (0) = 0 and then G.Partial_Level (0) = 0,
              "zero eighth parts");
      Assert (G.Full_Cells (7) = 0 and then G.Partial_Level (7) = 7,
              "seventh partial");
      Assert (G.Full_Cells (8) = 1 and then G.Partial_Level (8) = 0,
              "one full cell");
      Assert (G.Full_Cells (15) = 1 and then G.Partial_Level (15) = 7,
              "one and seven eighths");
      Assert
        (G.Full_Cells (Natural'Last) = Natural'Last / 8
         and then G.Partial_Level (Natural'Last) = 7,
         "max eighth parts");

      Assert (G.Clamp_Cells (5, 10) = 5, "cell below width");
      Assert (G.Clamp_Cells (10, 10) = 10, "cell equals width");
      Assert (G.Clamp_Cells (11, 10) = 10, "cell above width");
      Assert (G.Clamp_Cells (5, 0) = 0, "zero width clamp");
      Assert (G.Clamp_Cells (Natural'Last, Natural'Last) = Natural'Last,
              "max cell clamp");

      G.Center_Label (10, 4, Clamped, Offset);
      Assert (Clamped = 4 and then Offset = 3, "centered even offset");
      G.Center_Label (5, 2, Clamped, Offset);
      Assert (Clamped = 2 and then Offset = 1, "centered odd offset");
      G.Center_Label (4, 10, Clamped, Offset);
      Assert (Clamped = 4 and then Offset = 0, "clipped label");
      G.Center_Label (4, 4, Clamped, Offset);
      Assert (Clamped = 4 and then Offset = 0, "exact label width");
      G.Center_Label (6, 0, Clamped, Offset);
      Assert (Clamped = 0 and then Offset = 3, "empty label offset");
      G.Center_Label (0, 0, Clamped, Offset);
      Assert (Clamped = 0 and then Offset = 0, "zero width label");
      G.Center_Label (Natural'Last, 0, Clamped, Offset);
      Assert (Clamped = 0 and then Offset = Natural'Last / 2,
              "max width empty label");
   end Test_Gauge_Math;

   procedure Test_Sparkline_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package S renames Tui.Sparkline_Math;
   begin
      Assert (S.Scale_Level (0, 0) = 1, "zero max zero amount");
      Assert (S.Scale_Level (7, 0) = 1, "zero max maps low");
      Assert (S.Scale_Level (Natural'Last, 0) = 1,
              "zero max max amount");
      Assert (S.Scale_Level (0, 10) = 1, "zero amount maps low");
      Assert (S.Scale_Level (1, 10) = 1, "floor zero maps low");
      Assert (S.Scale_Level (2, 10) = 1, "floor one maps low");
      Assert (S.Scale_Level (3, 10) = 2, "floor two maps level two");
      Assert (S.Scale_Level (10, 10) = 8, "equal maps top");
      Assert (S.Scale_Level (11, 10) = 8, "oversized maps top");
      Assert (S.Scale_Level (19, 10) = 8, "large maps top");
      Assert (S.Scale_Level (5, 3) = 8, "floor saturates top");
      Assert (S.Scale_Level (2, 3) = 5, "floor division");
      Assert
        (S.Scale_Level (Natural'Last, Natural'Last) = 8,
         "max inputs scale top");
      Assert (S.Scale_Level (Natural'Last, 1) = 8,
              "max amount over one scales top");

      Assert (S.Visible_Count (0, 10) = 0, "zero count");
      Assert (S.Visible_Count (5, 10) = 5, "count below width");
      Assert (S.Visible_Count (10, 10) = 10, "count equals width");
      Assert (S.Visible_Count (11, 10) = 10, "count above width");
      Assert (S.Visible_Count (5, 0) = 0, "zero width");
      Assert (S.Visible_Count (Natural'Last, Natural'Last) = Natural'Last,
              "max visible count");

      Assert (S.Display_Index (0, 1, True) = 0, "single left index");
      Assert (S.Display_Index (0, 1, False) = 0, "single right index");
      Assert (S.Display_Index (0, 10, True) = 0, "left first");
      Assert (S.Display_Index (9, 10, True) = 9, "left last");
      Assert (S.Display_Index (0, 10, False) = 9, "right first");
      Assert (S.Display_Index (9, 10, False) = 0, "right last");
      Assert (S.Display_Index (Natural'Last - 1, Natural'Last, False) = 0,
              "max width right last");
      Assert (S.Display_Index (Natural'Last - 1, Natural'Last, True) =
              Natural'Last - 1,
              "max width left last");
   end Test_Sparkline_Math;

   procedure Test_Saturating_Math
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package M renames Tui.Math;
   begin
      Assert (M.Add_Sat (0, 0) = 0, "add zero");
      Assert (M.Add_Sat (1, 2) = 3, "add small");
      Assert (M.Add_Sat (Natural'Last, 0) = Natural'Last, "add max zero");
      Assert (M.Add_Sat (Natural'Last, 1) = Natural'Last,
              "add max one saturates");
      Assert (M.Add_Sat (Natural'Last - 1, 2) = Natural'Last,
              "add crosses max saturates");
      Assert (M.Add_Sat (Natural'Last, Natural'Last) = Natural'Last,
              "add max max saturates");

      Assert (M.Sub_Sat (5, 2) = 3, "sub small");
      Assert (M.Sub_Sat (2, 2) = 0, "sub equal");
      Assert (M.Sub_Sat (2, 5) = 0, "sub underflow clamps zero");
      Assert (M.Sub_Sat (Natural'Last, 1) = Natural'Last - 1,
              "sub max one");
      Assert (M.Sub_Sat (0, Natural'Last) = 0, "sub zero max");

      Assert (M.Mul_Sat (0, Natural'Last) = 0, "mul zero");
      Assert (M.Mul_Sat (Natural'Last, 0) = 0, "mul max zero");
      Assert (M.Mul_Sat (3, 4) = 12, "mul small");
      Assert (M.Mul_Sat (Natural'Last, 1) = Natural'Last,
              "mul identity max");
      Assert (M.Mul_Sat (Natural'Last, 2) = Natural'Last,
              "mul overflow saturates");
      Assert (M.Mul_Sat (3, Natural'Last) = Natural'Last,
              "mul reverse overflow saturates");

      Assert (M.Clamp_Natural (5, 10) = 5, "natural clamp below");
      Assert (M.Clamp_Natural (10, 10) = 10, "natural clamp equal");
      Assert (M.Clamp_Natural (11, 10) = 10, "natural clamp above");
      Assert (M.Clamp_Natural (Natural'Last, 0) = 0,
              "natural clamp zero max");

      Assert (M.Clamp_Nonneg (-5, 10) = 0, "nonneg clamp negative");
      Assert (M.Clamp_Nonneg (0, 10) = 0, "nonneg clamp zero");
      Assert (M.Clamp_Nonneg (5, 10) = 5, "nonneg clamp inside");
      Assert (M.Clamp_Nonneg (10, 10) = 10, "nonneg clamp equal");
      Assert (M.Clamp_Nonneg (11, 10) = 10, "nonneg clamp above");
      Assert (M.Clamp_Nonneg (0, 0) = 0, "nonneg clamp zero max");
      Assert (M.Clamp_Nonneg (Long_Long_Integer'Last,
                              Long_Long_Integer'Last)
              = Long_Long_Integer'Last,
              "nonneg clamp max inputs");

      Assert (M.Clamp_Coordinate (-7) = 0, "coordinate negative clamp");
      Assert (M.Clamp_Coordinate
                (Long_Long_Integer (Tui.Geometry.Coordinate'Last) + 1)
              = Tui.Geometry.Coordinate'Last,
              "coordinate high clamp");
   end Test_Saturating_Math;

   procedure Test_Marker_Consistency
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package MM renames Tui.Marker_Math;

      function Expected_X (C : Tui.Canvas.Marker) return Positive is
        (if C = Tui.Canvas.Braille or else C = Tui.Canvas.Quadrant
         then 2 else 1);

      function Expected_Y (C : Tui.Canvas.Marker) return Positive is
      begin
         case C is
            when Tui.Canvas.Braille =>
               return 4;
            when Tui.Canvas.Quadrant | Tui.Canvas.HalfBlock =>
               return 2;
            when others =>
               return 1;
         end case;
      end Expected_Y;

      function Shared_For (C : Tui.Widgets.Chart.Marker)
        return MM.Marker
      is
      begin
         case C is
            when Tui.Widgets.Chart.Braille =>
               return MM.Braille;
            when Tui.Widgets.Chart.Dot =>
               return MM.Dot;
            when Tui.Widgets.Chart.Block =>
               return MM.Block;
            when Tui.Widgets.Chart.Bar =>
               return MM.Bar;
            when Tui.Widgets.Chart.HalfBlock =>
               return MM.HalfBlock;
            when Tui.Widgets.Chart.Quadrant =>
               return MM.Quadrant;
         end case;
      end Shared_For;
   begin
      for C in Tui.Canvas.Marker loop
         declare
            Shared : constant MM.Marker :=
              MM.From_Position (Tui.Canvas.Marker'Pos (C));
            EX : constant Positive := Expected_X (C);
            EY : constant Positive := Expected_Y (C);
         begin
            Assert (Tui.Canvas.Resolution_X (C) = EX
                    and then Tui.Canvas.Resolution_Y (C) = EY,
                    "canvas marker resolution");
            Assert (MM.Resolution_X (Shared) = EX
                    and then MM.Resolution_Y (Shared) = EY,
                    "shared table agrees with canvas marker");
            Assert (Tui.Canvas_Math.Resolution_X (Shared) = EX
                    and then Tui.Canvas_Math.Resolution_Y (Shared) = EY,
                    "canvas math agrees with shared table");
            Assert (Tui.Chart_Math.Res_X (Shared) = EX
                    and then Tui.Chart_Math.Res_Y (Shared) = EY,
                    "chart math agrees with shared table");
            Assert (MM.Max_Cols (Shared) = 4096 / EX
                    and then MM.Max_Rows (Shared) = 4096 / EY,
                    "shared limits agree with resolutions");
         end;
      end loop;
      for C in Tui.Widgets.Chart.Marker loop
         declare
            Shared : constant MM.Marker := Shared_For (C);
            EX : constant Positive :=
              (if C = Tui.Widgets.Chart.Braille
                   or else C = Tui.Widgets.Chart.Quadrant
               then 2 else 1);
            EY : constant Positive :=
              (if C = Tui.Widgets.Chart.Braille then 4
               elsif C = Tui.Widgets.Chart.Quadrant
                 or else C = Tui.Widgets.Chart.HalfBlock
               then 2 else 1);
         begin
            Assert (MM.Resolution_X (Shared) = EX
                    and then MM.Resolution_Y (Shared) = EY,
                    "chart marker maps to shared table resolution");
            Assert (Tui.Chart_Math.Res_X (Shared) = EX
                    and then Tui.Chart_Math.Res_Y (Shared) = EY,
                    "chart math agrees for chart marker");
         end;
      end loop;
   end Test_Marker_Consistency;

   procedure Test_Widget_Support
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      package R renames Tui.Widgets.Render_Support;
   begin
      Assert (R.Clamp_Ratio (0.5) = 0.5, "ratio inside");
      Assert (R.Clamp_Ratio (-0.25) = 0.0, "ratio below clamps");
      Assert (R.Clamp_Ratio (1.25) = 1.0, "ratio above clamps");

      Assert (R.Percent_Text (0.0) = "0%", "percent zero");
      Assert (R.Percent_Text (0.424) = "42%", "percent rounded");
      Assert (R.Percent_Text (1.0) = "100%", "percent full");
      Assert (R.Percent_Text (0.0, Pad_Number_To => 3) = "  0%",
              "percent padded zero");
      Assert (R.Percent_Text (0.5, Pad_Number_To => 3) = " 50%",
              "percent padded half");
      Assert (R.Percent_Text (1.0, Pad_Number_To => 3) = "100%",
              "percent padded full");

      Assert (R.Align_Offset (Tui.Text.Left, 10, 4) = 0,
              "left offset");
      Assert (R.Align_Offset (Tui.Text.Center, 10, 4) = 3,
              "center offset");
      Assert (R.Align_Offset (Tui.Text.Right, 10, 4) = 6,
              "right offset");
      Assert (R.Align_Offset (Tui.Text.Center, 10, 12) = 0,
              "overflow offset is zero");
      Assert (R.Align_Offset (Tui.Text.Right, 10, 10) = 0,
              "exact fit offset is zero");

      Assert (R.Align_Skip (Tui.Text.Left, 4, 10) = 0,
              "left skip");
      Assert (R.Align_Skip (Tui.Text.Center, 4, 10) = 3,
              "center skip");
      Assert (R.Align_Skip (Tui.Text.Right, 4, 10) = 6,
              "right skip");
      Assert (R.Align_Skip (Tui.Text.Center, 10, 4) = 0,
              "fit skip is zero");

      declare
         Init : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 2, Height => 1);
         B : Tui.Buffer.Buffer := Tui.Buffer.Create (Init);
         Area : constant Tui.Geometry.Rect := Init;
      begin
         R.Draw_Glyph (B, 0, 0, "X", Tui.Style.Default_Style);
         Assert (Tui.Buffer.Symbol_Strings.To_String
                   (Tui.Buffer.Get (B, 0, 0).Symbol) = "X",
                 "draw glyph writes cell");
         R.Draw_Glyph (B, Area, 1, 0, "Y",
                       Tui.Style.Default_Style);
         Assert (Tui.Buffer.Symbol_Strings.To_String
                   (Tui.Buffer.Get (B, 1, 0).Symbol) = "Y",
                 "clipped draw glyph writes cell");
      end;
   end Test_Widget_Support;

end Test_Math;
