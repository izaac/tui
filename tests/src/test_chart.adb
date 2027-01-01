with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Unchecked_Conversion;
with AUnit.Assertions;
with Interfaces;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Terminal;
with Tui.Testing;
with Tui.Text;
with Tui.Widgets;
with Tui.Widgets.Block;
with Tui.Widgets.Chart;

package body Test_Chart is

   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Tui.Widgets.Chart;

   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;
   use type Tui.Text.Alignment;
   use type Tui.Style.Named_Color;

   Full : constant String := Tui.Symbols.Img (Tui.Symbols.Bar_Full);

   --  Test-only IEEE seeds. Validity checks are suppressed only while
   --  constructing these non-finite Floats from bit patterns, plus in the
   --  two test procedures that feed them to Chart; Chart library code
   --  scopes its own validity suppression separately.
   package IEEE_Test_Values is
      pragma Suppress (Validity_Check);
      function Float_From_Bits (Bits : Interfaces.Unsigned_32)
         return Float;
      function Nan_Val return Float;
      function Pos_Inf return Float;
      function Neg_Inf return Float;
   end IEEE_Test_Values;

   package body IEEE_Test_Values is
      pragma Suppress (Validity_Check);

      function Float_From_Bits (Bits : Interfaces.Unsigned_32)
         return Float
      is
         function Conv is new Ada.Unchecked_Conversion
           (Interfaces.Unsigned_32, Float);
      begin
         return Conv (Bits);
      end Float_From_Bits;

      Nan_C : constant Float := Float_From_Bits (16#7FC00000#);
      Pos_C : constant Float := Float_From_Bits (16#7F800000#);
      Neg_C : constant Float := Float_From_Bits (16#FF800000#);

      function Nan_Val return Float is (Nan_C);
      function Pos_Inf return Float is (Pos_C);
      function Neg_Inf return Float is (Neg_C);
   end IEEE_Test_Values;

   use IEEE_Test_Values;

   function Named
     (C : Tui.Style.Named_Color) return Tui.Style.Optional_Color
   is
     (Tui.Style.To_Optional (Tui.Style.Named (C)));

   function Style_Of
     (Fg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Fg;
      Bg : Tui.Style.Optional_Color := Tui.Style.Default_Style.Bg)
      return Tui.Style.Style
   is
     ((Fg        => Fg,
       Bg        => Bg,
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   function Fg_Style (C : Tui.Style.Named_Color)
      return Tui.Style.Style
   is
     (Style_Of (Fg => Named (C)));

   function Blank_Buffer
     (Area : Tui.Geometry.Rect) return Tui.Buffer.Buffer
   is
      B : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Buffer.Fill
        (B,
         (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (" "),
          Style  => Tui.Style.Default_Style,
          Skip   => False));
      return B;
   end Blank_Buffer;

   function Z_Buffer
     (Area : Tui.Geometry.Rect) return Tui.Buffer.Buffer
   is
      B : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Buffer.Fill
        (B,
         (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String ("Z"),
          Style  => Tui.Style.Default_Style,
          Skip   => False));
      return B;
   end Z_Buffer;

   function Sym
     (B : Tui.Buffer.Buffer;
      X : Natural;
      Y : Natural) return String
   is
     (Tui.Buffer.Symbol_Strings.To_String
        (Tui.Buffer.Get
           (B, Tui.Geometry.Coordinate (X),
            Tui.Geometry.Coordinate (Y)).Symbol));

   function Has_Text (B : Tui.Buffer.Buffer; Needle : String)
      return Boolean
   is
      T : constant String := Tui.Testing.To_Text (B);
   begin
      return Ada.Strings.Fixed.Index (T, Needle) > 0;
   end Has_Text;

   function Vector_Of (D : Dataset) return Dataset_Vectors.Vector is
      V : Dataset_Vectors.Vector;
   begin
      V.Append (D);
      return V;
   end Vector_Of;

   function Vector_Of
     (D1, D2 : Dataset) return Dataset_Vectors.Vector
   is
      V : Dataset_Vectors.Vector;
   begin
      V.Append (D1);
      V.Append (D2);
      return V;
   end Vector_Of;

   function Bounded_Chart
     (D               : Dataset;
      X_Min, X_Max    : Float;
      Y_Min, Y_Max    : Float) return Chart
   is
      XA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => X_Min, Max => X_Max);
      YA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => Y_Min, Max => Y_Max);
   begin
      return Make
        (Datasets      => Vector_Of (D),
         X_Axis        => XA,
         Y_Axis        => YA,
         Hidden_Legend => True);
   end Bounded_Chart;

   function With_Labels_3
     (A            : Axis;
      L1, L2, L3   : String) return Axis
   is
      R : Axis := A;
   begin
      R := Add_Label (R, L1);
      R := Add_Label (R, L2);
      R := Add_Label (R, L3);
      return R;
   end With_Labels_3;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Builders_And_Safe_Render'Access,
         "Chart builders and safe rendering");
      Register_Routine
        (T, Test_Bounds_And_Nonfinite'Access,
         "Chart bounds, auto bounds and non-finite values");
      Register_Routine
        (T, Test_Graph_Types_And_Markers'Access,
         "Chart graph types and markers");
      Register_Routine
        (T, Test_Layout_Axes_Legend'Access,
         "Chart axes, labels, titles and legend layout");
      Register_Routine
        (T, Test_Block_And_Clipping'Access,
         "Chart block, styles and clipping");
      Register_Routine
        (T, Test_Oversized_Canvas_Clamp'Access,
         "Chart oversized area clamps canvas per marker resolution");
      Register_Routine
        (T, Test_Snapshot_Basic'Access,
         "Chart basic line and scatter snapshot");
      Register_Routine
        (T, Test_Snapshot_Bars'Access,
         "Chart bars snapshot");
      Register_Routine
        (T, Test_Snapshot_Legend'Access,
         "Chart legend snapshot");
      Register_Routine
        (T, Test_Snapshot_Axes_Labels'Access,
         "Chart axes and labels snapshot");
      Register_Routine
        (T, Test_Snapshot_Block_Area'Access,
         "Chart block and area snapshot");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Chart");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Builders_And_Safe_Render
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      D  : Dataset := Make_Dataset (Name => "d");
      E  : constant Dataset := Make_Dataset;
      D2 : Dataset;
      A  : Axis := Make_Axis;
      C  : Chart;
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 4);
      Buf : Tui.Buffer.Buffer;
      St  : constant Tui.Style.Style :=
        Style_Of (Fg => Named (Tui.Style.Light_Green),
                  Bg => Named (Tui.Style.Black));
      XA : constant Axis :=
        Make_Axis (Title => "x", Has_Bounds => True,
                   Min => 0.0, Max => 9.0);
      YA : constant Axis :=
        Make_Axis (Title => "y", Has_Bounds => True,
                   Min => -1.0, Max => 1.0);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.Rounded);
   begin
      Assert (To_String (E.Name) = ""
              and then Natural (E.Data.Length) = 0
              and then E.Kind = Scatter
              and then E.Plot_Marker = Dot
              and then E.Fill_To_Y = 0.0,
              "Make_Dataset defaults");
      Assert (To_String (D.Name) = "d", "dataset name set");
      D := Add_Point (D, 1.0, 2.0);
      D := Add_Point (D, 3.0, 4.0);
      Assert (Natural (D.Data.Length) = 2
              and then D.Data (1).X = 1.0
              and then D.Data (2).Y = 4.0,
              "Add_Point appends points");
      D2 := Set_Name (D, "renamed");
      D2 := Set_Data (D2, Data_Vectors.Empty_Vector);
      Assert (To_String (D2.Name) = "renamed"
              and then Natural (D2.Data.Length) = 0
              and then Natural (D.Data.Length) = 2,
              "Set_Name and Set_Data return updated copies");
      D2 := Add_Point (Make_Dataset, 0.0, 0.0);
      D2 := Set_Graph_Type (D2, Line);
      D2 := Set_Marker (D2, Braille);
      D2 := Set_Style (D2, Fg_Style (Tui.Style.Light_Cyan));
      D2 := Set_Fill_To_Y (D2, -2.5);
      Assert (D2.Kind = Line and then D2.Plot_Marker = Braille
              and then D2.Fill_To_Y = -2.5
              and then D2.Style.Fg.Set,
              "dataset builders update fields");

      Assert (not A.Has_Bounds
              and then Natural (A.Labels.Length) = 0
              and then To_String (A.Title) = "",
              "Make_Axis defaults");
      A := Set_Title (A, "t");
      A := Set_Bounds (A, -1.0, 2.0);
      Assert (To_String (A.Title) = "t" and then A.Has_Bounds
              and then A.Min = -1.0 and then A.Max = 2.0,
              "axis title and bounds");
      A := Clear_Bounds (A);
      Assert (not A.Has_Bounds, "Clear_Bounds disables explicit bounds");
      A := Add_Label (A, "one");
      A := Add_Label (A, "two");
      Assert (Natural (A.Labels.Length) = 2
              and then To_String (A.Labels (1)) = "one",
              "Add_Label appends labels");
      A := Set_Label_Alignment (A, Tui.Text.Right);
      A := Set_Style (A, Fg_Style (Tui.Style.Cyan));
      Assert (A.Label_Alignment = Tui.Text.Right and then A.Style.Fg.Set,
              "axis alignment and style");

      C := Make;
      C := Add_Dataset (C, D);
      C := Set_Datasets (C, Vector_Of (D, D2));
      C := Set_X_Axis (C, XA);
      C := Set_Y_Axis (C, YA);
      C := Set_X_Bounds (C, 0.0, 5.0);
      C := Set_Y_Bounds (C, 0.0, 5.0);
      C := Set_Legend_Position (C, Bottom_Left);
      C := Set_Hidden_Legend (C, True);
      C := Set_Block (C, Blk);
      C := Set_Style (C, St);
      C := Set_Hidden_Legend (C, True);

      --  Empty chart clears the area and applies base style.
      Buf := Z_Buffer (Area);
      C := Make (Style => St);
      Tui.Widgets.Draw (C, Area, Buf);
      Assert (Sym (Buf, 0, 0) = " " and then Sym (Buf, 7, 3) = " ",
              "empty chart clears content area");
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Bg.Value.Name
                = Tui.Style.Black,
              "empty chart applies base style");
      Assert (Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Set
              and then Tui.Buffer.Get (Buf, 0, 0).Style.Fg.Value.Name
                = Tui.Style.Light_Green,
              "empty chart applies foreground style");

      --  Zero-sized areas leave the buffer untouched.
      declare
         Small : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 4, Height => 2);
         B2 : Tui.Buffer.Buffer := Z_Buffer (Small);
      begin
         Tui.Widgets.Draw
           (C, (X => 0, Y => 0, Width => 0, Height => 2), B2);
         Tui.Widgets.Draw
           (C, (X => 0, Y => 0, Width => 4, Height => 0), B2);
         Assert (Sym (B2, 0, 0) = "Z" and then Sym (B2, 3, 1) = "Z",
                 "zero area leaves buffer untouched");
      end;

      --  Offset area only touches cells inside the area.
      declare
         Big : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 8, Height => 5);
         B3 : Tui.Buffer.Buffer := Z_Buffer (Big);
         Sub : constant Tui.Geometry.Rect :=
           (X => 2, Y => 1, Width => 4, Height => 3);
      begin
         Tui.Widgets.Draw (Make, Sub, B3);
         Assert (Sym (B3, 0, 0) = "Z" and then Sym (B3, 7, 4) = "Z"
                 and then Sym (B3, 1, 1) = "Z",
                 "cells outside offset area untouched");
         Assert (Sym (B3, 2, 1) = " " and then Sym (B3, 5, 3) = " ",
                 "cells inside offset area cleared");
      end;

      --  Area larger than buffer is clipped safely.
      declare
         Tiny_Buf : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 3, Height => 2);
         B4 : Tui.Buffer.Buffer := Z_Buffer (Tiny_Buf);
         Dp : Dataset := Make_Dataset (Mark => Block);
      begin
         Dp := Add_Point (Dp, 0.0, 1.0);
         Tui.Widgets.Draw
           (Bounded_Chart (Dp, 0.0, 1.0, 0.0, 1.0),
            (X => 0, Y => 0, Width => 10, Height => 10), B4);
         Assert (Sym (B4, 0, 0) = Full,
                 "oversized chart clips to buffer safely");
      end;

      --  Tiny 1x1 chart with all elements is safe.
      declare
         One : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 1);
         B5 : Tui.Buffer.Buffer := Blank_Buffer (One);
         Dp : Dataset := Make_Dataset (Name => "n");
      begin
         Dp := Add_Point (Dp, 0.0, 0.0);
         Tui.Widgets.Draw
           (Make
              (Datasets => Vector_Of (Dp),
               X_Axis   => With_Labels_3
                 (Make_Axis (Title => "high", Has_Bounds => True,
                             Min => 0.0, Max => 1.0), "0", "1", "2"),
               Y_Axis   => With_Labels_3
                 (Make_Axis (Title => "wide", Has_Bounds => True,
                             Min => 0.0, Max => 1.0), "0", "1", "2")),
            One, B5);
         Assert (Tui.Buffer.Area (B5) = One,
                 "tiny chart renders without error");
      end;
   end Test_Builders_And_Safe_Render;

   procedure Test_Bounds_And_Nonfinite
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      --  This test supplies NaN/Infinity seeds to Chart APIs.
      pragma Suppress (Validity_Check);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 3);
      D : Dataset;
      Buf : Tui.Buffer.Buffer;
   begin
      --  Explicit bounds map corners exactly.
      D := Make_Dataset (Mark => Block);
      D := Add_Point (D, 0.0, -1.0);
      D := Add_Point (D, 4.0, 1.0);
      D := Add_Point (D, 2.0, 0.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 4.0, -1.0, 1.0), Area, Buf);
      Assert (Sym (Buf, 0, 2) = Full
              and then Sym (Buf, 4, 0) = Full
              and then Sym (Buf, 2, 1) = Full,
              "explicit bounds map data corners and center");
      Assert (Sym (Buf, 1, 1) = " ",
              "unoccupied cells stay blank");

      --  Auto bounds from negative and positive data.
      D := Make_Dataset (Mark => Block);
      D := Add_Point (D, -2.0, -4.0);
      D := Add_Point (D, 2.0, 4.0);
      D := Add_Point (D, 0.0, 0.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw
        (Make (Datasets => Vector_Of (D), Hidden_Legend => True),
         Area, Buf);
      Assert (Sym (Buf, 0, 2) = Full
              and then Sym (Buf, 4, 0) = Full
              and then Sym (Buf, 2, 1) = Full,
              "auto bounds include negative and positive data");

      --  Single point zero range expands around the value.
      D := Make_Dataset (Mark => Block);
      D := Add_Point (D, 5.0, 5.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw
        (Make (Datasets => Vector_Of (D), Hidden_Legend => True),
         Area, Buf);
      Assert (Sym (Buf, 2, 1) = Full and then Sym (Buf, 0, 2) = " ",
              "single point expands zero range and maps center");

      --  Explicit equal bounds expand safely.
      declare
         XA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 2.0, Max => 2.0);
         YA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 7.0, Max => 7.0);
      begin
         D := Make_Dataset (Mark => Block);
         D := Add_Point (D, 2.0, 7.0);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D), X_Axis => XA,
                  Y_Axis => YA, Hidden_Legend => True), Area, Buf);
         Assert (Sym (Buf, 2, 1) = Full,
                 "explicit zero range expands without division by zero");
      end;

      --  Reversed explicit bounds are normalized.
      declare
         XA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 4.0, Max => 0.0);
         YA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 1.0, Max => -1.0);
      begin
         D := Make_Dataset (Mark => Block);
         D := Add_Point (D, 0.0, -1.0);
         D := Add_Point (D, 4.0, 1.0);
         D := Add_Point (D, 2.0, 0.0);
         Buf := Blank_Buffer (Area);
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D), X_Axis => XA,
                  Y_Axis => YA, Hidden_Legend => True), Area, Buf);
         Assert (Sym (Buf, 0, 2) = Full and then Sym (Buf, 4, 0) = Full,
                 "reversed bounds are swapped safely");
      end;

      --  Non-finite points are ignored for bounds and rendering.
      D := Make_Dataset (Mark => Block);
      D := Add_Point (D, Nan_Val, 0.0);
      D := Add_Point (D, 0.0, Pos_Inf);
      D := Add_Point (D, 1.0, 1.0);
      D := Add_Point (D, 2.0, Neg_Inf);
      D := Add_Point (D, 3.0, 3.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw
        (Make (Datasets => Vector_Of (D), Hidden_Legend => True),
         Area, Buf);
      Assert (Sym (Buf, 0, 2) = Full and then Sym (Buf, 4, 0) = Full,
              "finite points map using finite-only auto bounds");
      Assert (Sym (Buf, 2, 1) = " ",
              "non-finite points are not plotted");

      D := Make_Dataset (Mark => Block);
      D := Add_Point (D, Nan_Val, Pos_Inf);
      D := Add_Point (D, Neg_Inf, Nan_Val);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw
        (Make (Datasets => Vector_Of (D), Hidden_Legend => True),
         Area, Buf);
      Assert (Sym (Buf, 0, 0) = " " and then Sym (Buf, 4, 2) = " ",
              "all non-finite data renders blank safely");

      --  Non-finite explicit bounds fall back to auto bounds.
      declare
         XA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => Nan_Val, Max => 10.0);
         YA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 0.0, Max => Pos_Inf);
         Buf2 : Tui.Buffer.Buffer := Blank_Buffer (Area);
      begin
         D := Make_Dataset (Mark => Block);
         D := Add_Point (D, 1.0, 1.0);
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D), X_Axis => XA,
                  Y_Axis => YA, Hidden_Legend => True), Area, Buf2);
         Assert (Sym (Buf2, 2, 1) = Full,
                 "non-finite explicit bounds fall back to auto");
      end;
   end Test_Bounds_And_Nonfinite;

   procedure Test_Graph_Types_And_Markers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      --  This test supplies NaN/Infinity seeds to Chart APIs.
      pragma Suppress (Validity_Check);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 5);
      Buf : Tui.Buffer.Buffer;
      D : Dataset;
      Nonblank : Natural;
   begin
      --  Scatter only draws points.
      D := Make_Dataset (Kind => Scatter, Mark => Block);
      D := Add_Point (D, 0.0, 0.0);
      D := Add_Point (D, 7.0, 4.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 7.0, 0.0, 4.0), Area, Buf);
      Assert (Sym (Buf, 0, 4) = Full and then Sym (Buf, 7, 0) = Full,
              "scatter draws points at corners");
      Assert (Sym (Buf, 1, 3) = " " and then Sym (Buf, 3, 2) = " ",
              "scatter does not connect points");

      --  Line connects consecutive points.
      D := Set_Graph_Type (D, Line);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 7.0, 0.0, 4.0), Area, Buf);
      Assert (Sym (Buf, 0, 4) = Full and then Sym (Buf, 7, 0) = Full,
              "line keeps endpoints");
      Assert (Sym (Buf, 1, 3) = Full,
              "line draws intermediate Bresenham cell");
      Nonblank := 0;
      for Y in 0 .. 4 loop
         for X in 0 .. 7 loop
            if Sym (Buf, X, Y) /= " " then
               Nonblank := Nonblank + 1;
            end if;
         end loop;
      end loop;
      Assert (Nonblank > 2, "line draws more cells than endpoints");

      --  Non-finite point breaks line segments.
      D := Make_Dataset (Kind => Line, Mark => Block);
      D := Add_Point (D, 0.0, 0.0);
      D := Add_Point (D, Nan_Val, 2.0);
      D := Add_Point (D, 7.0, 4.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 7.0, 0.0, 4.0), Area, Buf);
      Assert (Sym (Buf, 0, 4) = Full and then Sym (Buf, 7, 0) = Full
              and then Sym (Buf, 1, 3) = " ",
              "non-finite point breaks line without connecting");

      --  Bar draws vertical segment from y=0 to point.
      D := Make_Dataset (Kind => Bar, Mark => Block);
      D := Add_Point (D, 2.0, 4.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 7.0, 0.0, 4.0), Area, Buf);
      for Y in 0 .. 4 loop
         Assert (Sym (Buf, 2, Y) = Full,
                 "bar fills column from baseline to value");
      end loop;
      Assert (Sym (Buf, 1, 2) = " ", "bar leaves other columns blank");

      D := Make_Dataset (Kind => Bar, Mark => Block);
      D := Add_Point (D, 3.0, 0.0);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 7.0, 0.0, 4.0), Area, Buf);
      Assert (Sym (Buf, 3, 4) = Full and then Sym (Buf, 3, 3) = " ",
              "zero-height bar draws single baseline cell");

      --  Area fills between line and Fill_To_Y.
      declare
         A5 : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 5);
         ABuf : Tui.Buffer.Buffer;
      begin
         D := Make_Dataset (Kind => Tui.Widgets.Chart.Area, Mark => Block);
         D := Add_Point (D, 0.0, 4.0);
         D := Add_Point (D, 4.0, 4.0);
         D := Set_Fill_To_Y (D, 0.0);
         ABuf := Blank_Buffer (A5);
         Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 4.0, 0.0, 4.0),
                           A5, ABuf);
         for Y in 0 .. 4 loop
            for X in 0 .. 4 loop
               Assert (Sym (ABuf, X, Y) = Full,
                       "area fills top line down to baseline");
            end loop;
         end loop;

         D := Make_Dataset (Kind => Tui.Widgets.Chart.Area, Mark => Block);
         D := Add_Point (D, 0.0, 2.0);
         D := Add_Point (D, 4.0, 2.0);
         D := Set_Fill_To_Y (D, 0.0);
         ABuf := Blank_Buffer (A5);
         Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 4.0, 0.0, 4.0),
                           A5, ABuf);
         Assert (Sym (ABuf, 2, 2) = Full and then Sym (ABuf, 2, 4) = Full,
                 "area fills below mid line");
         Assert (Sym (ABuf, 2, 1) = " " and then Sym (ABuf, 0, 0) = " ",
                 "area leaves cells above line blank");

         D := Set_Fill_To_Y (D, -100.0);
         ABuf := Blank_Buffer (A5);
         Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 4.0, 0.0, 4.0),
                           A5, ABuf);
         Assert (Sym (ABuf, 2, 4) = Full,
                 "area baseline below bounds clamps to axis minimum");

         D := Set_Fill_To_Y (D, Nan_Val);
         ABuf := Blank_Buffer (A5);
         Tui.Widgets.Draw (Bounded_Chart (D, 0.0, 4.0, 0.0, 4.0),
                           A5, ABuf);
         Assert (Sym (ABuf, 2, 4) = Full,
                 "non-finite area baseline falls back safely");
      end;

      --  Every supported marker maps its glyph.
      declare
         M_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 5, Height => 3);
         procedure Check_Marker (M : Marker; Expected : String)
         is
            Dm : Dataset := Make_Dataset (Mark => M);
            Mb : Tui.Buffer.Buffer;
         begin
            Dm := Add_Point (Dm, 0.0, 0.0);
            Mb := Blank_Buffer (M_Area);
            Tui.Widgets.Draw
              (Bounded_Chart (Dm, 0.0, 4.0, 0.0, 2.0), M_Area, Mb);
            Assert (Sym (Mb, 0, 2) = Expected,
                    "marker glyph at bottom-left");
         end Check_Marker;
      begin
         Check_Marker (Block, Full);
         Check_Marker (Dot,
           [Character'Val (16#E2#), Character'Val (16#80#),
            Character'Val (16#A2#)]);
         Check_Marker (Bar,
           [Character'Val (16#E2#), Character'Val (16#96#),
            Character'Val (16#84#)]);
         Check_Marker (HalfBlock,
           [Character'Val (16#E2#), Character'Val (16#96#),
            Character'Val (16#84#)]);
         Check_Marker (Quadrant,
           [Character'Val (16#E2#), Character'Val (16#96#),
            Character'Val (16#96#)]);
         Check_Marker (Braille,
           [Character'Val (16#E2#), Character'Val (16#A1#),
            Character'Val (16#80#)]);
      end;
   end Test_Graph_Types_And_Markers;

   procedure Test_Layout_Axes_Legend
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 12);
      Buf : Tui.Buffer.Buffer;
      D : Dataset := Make_Dataset (Name => "line", Kind => Line,
                                   Mark => Braille);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind      => Tui.Widgets.Block.Rounded,
           Padding   => (Horizontal => 1, Vertical => 1),
           Top_Title => "Chart");
      XA : constant Axis :=
        With_Labels_3
          (Make_Axis (Title => "X Axis", Has_Bounds => True,
                      Min => 0.0, Max => 10.0, Label_Alignment =>
                        Tui.Text.Left), "0", "5", "10");
      YA : constant Axis :=
        With_Labels_3
          (Make_Axis (Title => "Y Axis", Has_Bounds => True,
                      Min => 0.0, Max => 10.0, Label_Alignment =>
                        Tui.Text.Right), "0", "5", "10");
      Base : constant Tui.Style.Style :=
        Style_Of (Fg => Named (Tui.Style.White),
                  Bg => Named (Tui.Style.Black));
      C : Chart;
   begin
      D := Add_Point (D, 0.0, 0.0);
      D := Add_Point (D, 10.0, 10.0);
      C := Make
        (Datasets => Vector_Of (D), X_Axis => XA, Y_Axis => YA,
         Block => Blk, Style => Base);
      Buf := Blank_Buffer (Area);
      Tui.Widgets.Draw (C, Area, Buf);
      Assert (Sym (Buf, 0, 0) = Tui.Symbols.Img
              (Tui.Symbols.Border_Rounded.Top_Left),
              "rounded block border drawn");
      Assert (Has_Text (Buf, "Chart"), "block title visible");
      Assert (Has_Text (Buf, "X Axis") and then Has_Text (Buf, "Y Axis"),
              "axis titles visible");
      Assert (Has_Text (Buf, "line"), "named dataset appears in legend");
      Assert (Sym (Buf, 5, 8) = Tui.Symbols.Img
              (Tui.Symbols.Line_Normal.Horizontal),
              "x axis horizontal line drawn");
      Assert (Sym (Buf, 4, 8) = Tui.Symbols.Img
              (Tui.Symbols.Line_Normal.Bottom_Left),
              "axis corner drawn");
      Assert (Sym (Buf, 4, 2) = Tui.Symbols.Img
              (Tui.Symbols.Line_Normal.Vertical),
              "y axis vertical line drawn");
      Assert (Tui.Buffer.Get (Buf, 2, 9).Style.Bg.Set
              and then Tui.Buffer.Get (Buf, 2, 9).Style.Bg.Value.Name
                = Tui.Style.Black,
              "inner area carries chart base style");

      --  All legend positions fit and show the name.
      declare
         L_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 30, Height => 12);
         D2 : Dataset := Make_Dataset (Name => "ser", Kind => Line,
                                       Mark => Dot);
         XA2 : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 0.0, Max => 10.0);
         YA2 : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 0.0, Max => 10.0);
      begin
         D2 := Add_Point (D2, 0.0, 0.0);
         D2 := Add_Point (D2, 10.0, 10.0);
         for Pos in Legend_Position loop
            declare
               LC : constant Chart :=
                 Set_Legend_Position
                   (Make (Datasets => Vector_Of (D2), X_Axis => XA2,
                          Y_Axis => YA2), Pos);
               LB : Tui.Buffer.Buffer := Blank_Buffer (L_Area);
            begin
               Tui.Widgets.Draw (LC, L_Area, LB);
               Assert (Has_Text (LB, "ser"),
                       "legend visible at every position");
            end;
         end loop;
         declare
            Hidden : constant Chart :=
              Set_Hidden_Legend
                (Make (Datasets => Vector_Of (D2), X_Axis => XA2,
                       Y_Axis => YA2), True);
            HB : Tui.Buffer.Buffer := Blank_Buffer (L_Area);
         begin
            Tui.Widgets.Draw (Hidden, L_Area, HB);
            Assert (not Has_Text (HB, "ser"),
                    "hidden legend not rendered");
         end;
         declare
            Small : constant Tui.Geometry.Rect :=
              (X => 0, Y => 0, Width => 4, Height => 2);
            SB : Tui.Buffer.Buffer := Blank_Buffer (Small);
         begin
            Tui.Widgets.Draw
              (Make (Datasets => Vector_Of (D2), X_Axis => XA2,
                     Y_Axis => YA2), Small, SB);
            Assert (not Has_Text (SB, "ser"),
                    "legend hidden when it does not fit");
         end;
      end;

      --  Single label is not rendered.
      declare
         One_Label : constant Axis :=
           Add_Label
             (Make_Axis (Has_Bounds => True, Min => 0.0, Max => 1.0),
              "only");
         L_Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 20, Height => 6);
         LB : Tui.Buffer.Buffer := Blank_Buffer (L_Area);
         D3 : Dataset := Make_Dataset (Mark => Block);
      begin
         D3 := Add_Point (D3, 0.0, 0.0);
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D3), X_Axis => One_Label,
                  Y_Axis => Make_Axis (Has_Bounds => True,
                                       Min => 0.0, Max => 1.0),
                  Hidden_Legend => True), L_Area, LB);
         Assert (not Has_Text (LB, "only"),
                 "single axis label is not rendered");
      end;

      --  Tiny area with every element stays safe.
      declare
         Tiny : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 2, Height => 2);
         TB : Tui.Buffer.Buffer := Blank_Buffer (Tiny);
      begin
         Tui.Widgets.Draw (C, Tiny, TB);
         Assert (Tui.Buffer.Area (TB) = Tiny,
                 "tiny chart with labels, titles and legend is safe");
      end;
   end Test_Layout_Axes_Legend;

   procedure Test_Block_And_Clipping
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.Rounded);
      Base : constant Tui.Style.Style :=
        Style_Of (Fg => Named (Tui.Style.White),
                  Bg => Named (Tui.Style.Black));
      D : Dataset := Make_Dataset (Mark => Block, Style =>
                                   Fg_Style (Tui.Style.Light_Green));
   begin
      D := Add_Point (D, 0.0, 0.0);
      D := Add_Point (D, 4.0, 4.0);

      --  Empty inner of a tiny block still draws border safely.
      declare
         One : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 1, Height => 1);
         B : Tui.Buffer.Buffer := Blank_Buffer (One);
      begin
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D), Block => Blk,
                  Hidden_Legend => True), One, B);
         Assert (Sym (B, 0, 0) = Tui.Symbols.Img
                 (Tui.Symbols.Border_Rounded.Bottom_Right),
                 "1x1 block renders corner safely");
      end;

      --  Base style patches onto inner area and dataset style on glyphs.
      declare
         Area : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 10, Height => 5);
         B : Tui.Buffer.Buffer := Blank_Buffer (Area);
         XA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 0.0, Max => 4.0);
         YA : constant Axis :=
           Make_Axis (Has_Bounds => True, Min => 0.0, Max => 4.0);
         Cell : Tui.Buffer.Cell;
      begin
         Tui.Widgets.Draw
           (Make (Datasets => Vector_Of (D), X_Axis => XA,
                  Y_Axis => YA, Style => Base, Hidden_Legend => True),
            Area, B);
         Cell := Tui.Buffer.Get (B, 0, 4);
         Assert (Sym (B, 0, 4) = Full
                 and then Cell.Style.Fg.Set
                 and then Cell.Style.Fg.Value.Name
                   = Tui.Style.Light_Green
                 and then Cell.Style.Bg.Set
                 and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
                 "dataset glyph carries dataset over base style");
         Cell := Tui.Buffer.Get (B, 9, 4);
         Assert (Cell.Style.Bg.Set
                 and then Cell.Style.Bg.Value.Name = Tui.Style.Black,
                 "blank chart cell carries base background");
      end;

      --  Area offset clips drawing to area; oversized area clips to buffer.
      declare
         Big : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 12, Height => 7);
         B : Tui.Buffer.Buffer := Z_Buffer (Big);
         Sub : constant Tui.Geometry.Rect :=
           (X => 1, Y => 1, Width => 8, Height => 4);
         C : constant Chart :=
           Make
             (Datasets => Vector_Of
                (Set_Name (D, "a long legend name")),
              X_Axis => With_Labels_3
                (Make_Axis (Title => "Long Title", Has_Bounds => True,
                            Min => 0.0, Max => 4.0), "0", "2", "4"),
              Y_Axis => With_Labels_3
                (Make_Axis (Title => "Other", Has_Bounds => True,
                            Min => 0.0, Max => 4.0), "0", "2", "4"),
              Block => Blk, Style => Base);
         Small : constant Tui.Geometry.Rect :=
           (X => 0, Y => 0, Width => 3, Height => 2);
         SB : Tui.Buffer.Buffer := Z_Buffer (Small);
      begin
         Tui.Widgets.Draw (C, Sub, B);
         Assert (Sym (B, 0, 0) = "Z" and then Sym (B, 11, 6) = "Z"
                 and then Sym (B, 9, 1) = "Z"
                 and then Sym (B, 1, 5) = "Z",
                 "cells outside area untouched with block and labels");
         Assert (Sym (B, 1, 1) = Tui.Symbols.Img
                 (Tui.Symbols.Border_Rounded.Top_Left),
                 "block corner drawn inside area");
         Tui.Widgets.Draw
           (C, (X => 0, Y => 0, Width => 10, Height => 10), SB);
         Assert (Tui.Buffer.Area (SB) = Small,
                 "chart larger than buffer clips safely");
      end;
   end Test_Block_And_Clipping;

   procedure Test_Oversized_Canvas_Clamp
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);

      function Test_Res_X (M : Marker) return Positive is
        (if M = Braille or else M = Quadrant then 2 else 1);

      function Test_Res_Y (M : Marker) return Positive is
      begin
         case M is
            when Braille =>
               return 4;
            when Quadrant | HalfBlock =>
               return 2;
            when others =>
               return 1;
         end case;
      end Test_Res_Y;

      Wide_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4097, Height => 1);
      Tall_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 1, Height => 4097);
   begin
      --  Dot_Size is 0 .. 4096, so Braille grids above 2048 cells wide
      --  or 1024 cells tall used to map to dot coordinates > 4096 and
      --  raise Constraint_Error. Every marker clamps its cell dimensions
      --  so the dot grid stays representable and the plot clips cleanly.
      for M in Marker loop
         declare
            Max_Cols : constant Natural :=
              4096 / Test_Res_X (M);
            Max_Rows : constant Natural :=
              4096 / Test_Res_Y (M);
            D  : Dataset := Make_Dataset (Mark => M, Kind => Scatter);
            WB : Tui.Buffer.Buffer;
            HB : Tui.Buffer.Buffer;
            XA : constant Axis :=
              Make_Axis (Has_Bounds => True, Min => 0.0, Max => 1.0);
            YA : constant Axis :=
              Make_Axis (Has_Bounds => True, Min => 0.0, Max => 1.0);
         begin
            D := Add_Point (D, 1.0, 0.0);
            WB := Blank_Buffer (Wide_Area);
            Tui.Widgets.Draw
              (Make (Datasets => Vector_Of (D), X_Axis => XA,
                     Y_Axis => YA, Hidden_Legend => True),
               Wide_Area, WB);
            Assert (Sym (WB, Max_Cols - 1, 0) /= " ",
                    "wide chart draws at clamped right edge");
            Assert (Sym (WB, Max_Cols, 0) = " ",
                    "wide chart leaves cells past clamp blank");

            D := Make_Dataset (Mark => M, Kind => Scatter);
            D := Add_Point (D, 0.0, 0.0);
            HB := Blank_Buffer (Tall_Area);
            Tui.Widgets.Draw
              (Make (Datasets => Vector_Of (D), X_Axis => XA,
                     Y_Axis => YA, Hidden_Legend => True),
               Tall_Area, HB);
            Assert (Sym (HB, 0, Max_Rows - 1) /= " ",
                    "tall chart draws at clamped bottom edge");
            Assert (Sym (HB, 0, Max_Rows) = " ",
                    "tall chart leaves cells past clamp blank");
         end;
      end loop;
   end Test_Oversized_Canvas_Clamp;

   --  Snapshots

   function Build_Basic return Chart is
      D1 : Dataset := Make_Dataset
        (Kind => Line, Mark => Braille,
         Style => Fg_Style (Tui.Style.Light_Cyan));
      D2 : Dataset := Make_Dataset
        (Kind => Scatter, Mark => Dot,
         Style => Fg_Style (Tui.Style.Light_Yellow));
      XA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => 0.0, Max => 8.0);
      YA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => 0.0, Max => 4.0);
   begin
      D1 := Add_Point (D1, 0.0, 0.0);
      D1 := Add_Point (D1, 1.0, 2.0);
      D1 := Add_Point (D1, 2.0, 1.0);
      D1 := Add_Point (D1, 3.0, 3.0);
      D1 := Add_Point (D1, 4.0, 2.0);
      D1 := Add_Point (D1, 5.0, 4.0);
      D1 := Add_Point (D1, 6.0, 1.5);
      D1 := Add_Point (D1, 7.0, 3.0);
      D1 := Add_Point (D1, 8.0, 2.5);
      D2 := Add_Point (D2, 1.0, 3.5);
      D2 := Add_Point (D2, 2.5, 0.5);
      D2 := Add_Point (D2, 4.0, 3.8);
      D2 := Add_Point (D2, 6.5, 0.8);
      return Make
        (Datasets => Vector_Of (D1, D2), X_Axis => XA, Y_Axis => YA,
         Hidden_Legend => True);
   end Build_Basic;

   procedure Draw_Basic (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Build_Basic, R, B);
   end Draw_Basic;

   procedure Test_Snapshot_Basic
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 32, Height => 10);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Basic'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_basic.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_basic.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Basic;

   function Build_Bars return Chart is
      D : Dataset := Make_Dataset
        (Kind => Bar, Mark => Block,
         Style => Fg_Style (Tui.Style.Light_Green));
      XA : Axis :=
        Make_Axis (Title => "x", Has_Bounds => True,
                   Min => 0.0, Max => 5.0);
      YA : Axis :=
        Make_Axis (Title => "y", Has_Bounds => True,
                   Min => 0.0, Max => 5.0,
                   Label_Alignment => Tui.Text.Right);
   begin
      D := Add_Point (D, 0.0, 2.0);
      D := Add_Point (D, 1.0, 4.0);
      D := Add_Point (D, 2.0, 1.0);
      D := Add_Point (D, 3.0, 5.0);
      D := Add_Point (D, 4.0, 3.0);
      D := Add_Point (D, 5.0, 2.0);
      XA := With_Labels_3 (XA, "0", "2", "5");
      YA := With_Labels_3 (YA, "0", "3", "5");
      return Make
        (Datasets => Vector_Of (D), X_Axis => XA, Y_Axis => YA,
         Hidden_Legend => True);
   end Build_Bars;

   procedure Draw_Bars (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Build_Bars, R, B);
   end Draw_Bars;

   procedure Test_Snapshot_Bars
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 32, Height => 10);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Bars'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_bars.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_bars.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Bars;

   function Build_Legend return Chart is
      D1 : Dataset := Make_Dataset
        (Name => "sine", Kind => Line, Mark => Braille,
         Style => Fg_Style (Tui.Style.Light_Cyan));
      D2 : Dataset := Make_Dataset
        (Name => "cosine", Kind => Scatter, Mark => Dot,
         Style => Fg_Style (Tui.Style.Light_Magenta));
      D3 : Dataset := Make_Dataset
        (Kind => Scatter, Mark => Bar,
         Style => Fg_Style (Tui.Style.Dark_Gray));
      XA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => 0.0, Max => 8.0);
      YA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => -3.0, Max => 3.0);
   begin
      D1 := Add_Point (D1, 0.0, 0.0);
      D1 := Add_Point (D1, 1.0, 2.0);
      D1 := Add_Point (D1, 2.0, -1.0);
      D1 := Add_Point (D1, 3.0, 1.0);
      D1 := Add_Point (D1, 4.0, 3.0);
      D1 := Add_Point (D1, 5.0, 0.0);
      D1 := Add_Point (D1, 6.0, -2.0);
      D1 := Add_Point (D1, 7.0, 1.0);
      D1 := Add_Point (D1, 8.0, 0.0);
      D2 := Add_Point (D2, 0.0, 3.0);
      D2 := Add_Point (D2, 2.0, 1.0);
      D2 := Add_Point (D2, 4.0, -1.0);
      D2 := Add_Point (D2, 6.0, 2.0);
      D2 := Add_Point (D2, 8.0, 3.0);
      D3 := Add_Point (D3, 1.0, -2.5);
      D3 := Add_Point (D3, 3.0, -1.5);
      D3 := Add_Point (D3, 5.0, -2.5);
      D3 := Add_Point (D3, 7.0, -1.5);
      declare
         V : Dataset_Vectors.Vector;
      begin
         V.Append (D1);
         V.Append (D2);
         V.Append (D3);
         return Make (Datasets => V, X_Axis => XA, Y_Axis => YA);
      end;
   end Build_Legend;

   procedure Draw_Legend (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Build_Legend, R, B);
   end Draw_Legend;

   procedure Test_Snapshot_Legend
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 12);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Legend'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_legend.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_legend.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Legend;

   function Build_Axes_Labels return Chart is
      D : Dataset := Make_Dataset
        (Kind => Line, Mark => Braille,
         Style => Fg_Style (Tui.Style.Light_Cyan));
      XA : Axis :=
        Make_Axis (Title => "time", Has_Bounds => True,
                   Min => 0.0, Max => 10.0);
      YA : Axis :=
        Make_Axis (Title => "value", Has_Bounds => True,
                   Min => 0.0, Max => 20.0,
                   Label_Alignment => Tui.Text.Right,
                   Style => Fg_Style (Tui.Style.Light_Yellow));
   begin
      D := Add_Point (D, 0.0, 0.0);
      D := Add_Point (D, 2.0, 5.0);
      D := Add_Point (D, 4.0, 10.0);
      D := Add_Point (D, 6.0, 15.0);
      D := Add_Point (D, 8.0, 20.0);
      D := Add_Point (D, 10.0, 12.0);
      XA := With_Labels_3 (XA, "0", "5", "10");
      YA := With_Labels_3 (YA, "0", "10", "20");
      return Make
        (Datasets => Vector_Of (D), X_Axis => XA, Y_Axis => YA,
         Hidden_Legend => True);
   end Build_Axes_Labels;

   procedure Draw_Axes_Labels (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Build_Axes_Labels, R, B);
   end Draw_Axes_Labels;

   procedure Test_Snapshot_Axes_Labels
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 40, Height => 12);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Axes_Labels'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_axes_labels.txt",
         Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_axes_labels.svg",
         Tui.Testing.To_SVG (B));
   end Test_Snapshot_Axes_Labels;

   function Build_Block_Area return Chart is
      Blk : constant Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make
          (Kind         => Tui.Widgets.Block.Rounded,
           Padding      => (Horizontal => 1, Vertical => 1),
           Top_Title    => "Area",
           Title_Align  => Tui.Text.Center,
           Border_Style => Fg_Style (Tui.Style.Light_Cyan),
           Title_Style  => Fg_Style (Tui.Style.Light_Yellow));
      D : Dataset := Make_Dataset
        (Name => "area", Kind => Tui.Widgets.Chart.Area, Mark => Braille,
         Fill_To_Y => 0.0, Style => Fg_Style (Tui.Style.Light_Green));
      XA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => 0.0, Max => 8.0);
      YA : constant Axis :=
        Make_Axis (Has_Bounds => True, Min => 0.0, Max => 4.0);
      Base : constant Tui.Style.Style :=
        Style_Of (Fg => Named (Tui.Style.White),
                  Bg => Named (Tui.Style.Black));
   begin
      D := Add_Point (D, 0.0, 1.0);
      D := Add_Point (D, 2.0, 3.0);
      D := Add_Point (D, 4.0, 2.0);
      D := Add_Point (D, 6.0, 4.0);
      D := Add_Point (D, 8.0, 1.0);
      return Make
        (Datasets => Vector_Of (D), X_Axis => XA, Y_Axis => YA,
         Block => Blk, Style => Base, Hidden_Legend => True);
   end Build_Block_Area;

   procedure Draw_Block_Area (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Build_Block_Area, R, B);
   end Draw_Block_Area;

   procedure Test_Snapshot_Block_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 36, Height => 12);
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area, Draw_Block_Area'Access);
   begin
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_block_area.txt", Tui.Testing.To_Text (B));
      Tui.Testing.Check_Snapshot
        ("snapshots/tui/chart_block_area.svg", Tui.Testing.To_SVG (B));
   end Test_Snapshot_Block_Area;

end Test_Chart;
