with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;

package body Test_Buffer is
   use AUnit.Assertions;
   use Tui.Buffer;
   use type Ada.Containers.Count_Type;
   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;
   use type Tui.Style.Named_Color;
   use type Tui.Style.Style;

   function Red_Bold return Tui.Style.Style is
   begin
      return Tui.Style.With_Modifier
        ((Fg        => Tui.Style.To_Optional (Tui.Style.Named (Tui.Style.Red)),
          Bg        => Tui.Style.Default_Style.Bg,
          Underline => Tui.Style.Default_Style.Underline,
          Modifiers => Tui.Style.No_Modifiers),
         Tui.Style.Bold);
   end Red_Bold;

   function Blue_Style return Tui.Style.Style is
     ((Fg        => Tui.Style.Default_Style.Fg,
       Bg        => Tui.Style.To_Optional (Tui.Style.Named (Tui.Style.Blue)),
       Underline => Tui.Style.Default_Style.Underline,
       Modifiers => Tui.Style.No_Modifiers));

   function Make_Cell
     (Ch : Character; Skip : Boolean := False) return Cell
   is
     ((Symbol => Symbol_Strings.To_Bounded_String (String'(1 => Ch)),
       Style  => Tui.Style.Default_Style,
       Skip   => Skip));

   function Sym (C : Cell) return String is
     (Symbol_Strings.To_String (C.Symbol));

   function Is_Blank (C : Cell) return Boolean is
     (Sym (C) = " " and then C.Style = Tui.Style.Default_Style
      and then not C.Skip);

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Diff_Changed_Only'Access,
         "Diff emits only changed cells");
      Register_Routine
        (T, Test_Diff_Identical_Empty'Access,
         "Identical buffers give empty diff");
      Register_Routine
        (T, Test_Diff_Skip'Access,
         "Diff honors Skip in Current");
      Register_Routine
        (T, Test_Diff_Empty_Area'Access,
         "Diff of empty-area buffers is empty");
      Register_Routine
        (T, Test_Diff_Style_Only'Access,
         "Diff emits style-only changes");
      Register_Routine
        (T, Test_Set_String_Clip'Access,
         "Set_String clips at right edge");
      Register_Routine
        (T, Test_Set_String_Right_Edge'Access,
         "Set_String exact right edge");
      Register_Routine
        (T, Test_Resize_Overlap'Access,
         "Resize keeps overlapping cells");
      Register_Routine
        (T, Test_Resize_Shrink'Access,
         "Resize shrink drops outside content");
      Register_Routine
        (T, Test_Resize_Shifted_Origin'Access,
         "Resize keeps overlap by global coordinates");
      Register_Routine
        (T, Test_Set_Span_UTF8_Cells'Access,
         "Set_Span writes UTF-8 glyphs into single cells");
      Register_Routine
        (T, Test_Set_Style_Intersection'Access,
         "Set_Style patches only the intersection");
      Register_Routine
        (T, Test_Clear_Area_Intersection'Access,
         "Clear_Area clears only the intersection");
      Register_Routine
        (T, Test_Set_Line_Spans_Clipped'Access,
         "Set_Line writes styled spans clipped at right edge");
      Register_Routine
        (T, Test_Set_Line_Max_Width'Access,
         "Set_Line truncates at Max_Width");
      Register_Routine
        (T, Test_Set_Span_Wide_Glyph'Access,
         "Set_Span places wide glyphs across two cells");
      Register_Routine
        (T, Test_Set_Span_Combining'Access,
         "Set_Span attaches combining marks");
      Register_Routine
        (T, Test_Set_Span_Wide_Edge_Clip'Access,
         "Wide glyphs clip cleanly at the edge");
      Register_Routine
        (T, Test_Overwrite_Wide_Partners'Access,
         "Overwriting wide cells repairs partners");
      Register_Routine
        (T, Test_Diff_Wide_Cells'Access,
         "Diff handles wide cells and Skip");
      Register_Routine
        (T, Test_Resize_Wide_Truncate_Right'Access,
         "Resize clears a wide glyph truncated at the right edge");
      Register_Routine
        (T, Test_Resize_Wide_Orphan_Left'Access,
         "Resize clears an orphan Skip continuation at the left edge");
      Register_Routine
        (T, Test_Resize_Wide_Shift_Grow'Access,
         "Resize repositions and grows wide cells safely");
      Register_Routine
        (T, Test_Resize_Wide_Diff'Access,
         "Diff after Resize has no orphan Skip cells");
      Register_Routine
        (T, Test_Create_Empty_Invariant'Access,
         "Create and Resize initialize empty-symbol default cells");
      Register_Routine
        (T, Test_Swap_Exchanges_State'Access,
         "Swap exchanges buffer areas and cells without aliasing");
      Register_Routine
        (T, Test_Fill_Bulk_Row'Access,
         "Fill sets every cell across rows");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_Buffer");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_Diff_Changed_Only
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area  : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 3, Height => 2);
      Prev  : constant Buffer := Create (Area);
      Cur   : Buffer := Create (Area);
      D     : Change_Vectors.Vector;
   begin
      Set (Cur, 1, 0, Make_Cell ('a'));
      Set (Cur, 2, 1, Make_Cell ('b'));
      D := Diff (Prev, Cur);
      Assert (D.Length = 2, "expected exactly two changes");
      Assert (D (1).X = 1 and then D (1).Y = 0
              and then Sym (D (1).Value) = "a",
              "first changed cell");
      Assert (D (2).X = 2 and then D (2).Y = 1
              and then Sym (D (2).Value) = "b",
              "second changed cell");
   end Test_Diff_Changed_Only;

   procedure Test_Diff_Identical_Empty
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 2);
      B    : Buffer := Create (Area);
      Copy : constant Buffer := B;
      D    : Change_Vectors.Vector;
   begin
      Set (B, 0, 0, Make_Cell ('x'));
      D := Diff (Copy, B);
      Assert (D.Length = 1, "deep copy must keep old cell");
      D := Diff (B, B);
      Assert (D.Length = 0, "identical buffers give empty diff");
   end Test_Diff_Identical_Empty;

   procedure Test_Diff_Skip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 3, Height => 1);
      Prev : constant Buffer := Create (Area);
      Cur  : Buffer := Create (Area);
      D    : Change_Vectors.Vector;
   begin
      Set (Cur, 0, 0, Make_Cell ('s', Skip => True));
      Set (Cur, 2, 0, Make_Cell ('y'));
      D := Diff (Prev, Cur);
      Assert (D.Length = 1, "Skip cell must not be emitted");
      Assert (D (1).X = 2 and then Sym (D (1).Value) = "y",
              "non-Skip change still emitted");
   end Test_Diff_Skip;

   procedure Test_Diff_Empty_Area
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Empty_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 0, Height => 0);
      Prev : constant Buffer := Create (Empty_Area);
      Cur  : constant Buffer := Create (Empty_Area);
      D    : Change_Vectors.Vector;
   begin
      D := Diff (Prev, Cur);
      Assert (D.Length = 0, "empty area gives empty diff");
   end Test_Diff_Empty_Area;

   procedure Test_Diff_Style_Only
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 1);
      Prev : constant Buffer := Create (Area);
      Cur  : Buffer := Create (Area);
      Cell : Tui.Buffer.Cell := Make_Cell ('a');
      D    : Change_Vectors.Vector;
   begin
      Cell.Style.Fg := Tui.Style.To_Optional
        (Tui.Style.Named (Tui.Style.Red));
      Set (Cur, 0, 0, Cell);
      D := Diff (Prev, Cur);
      Assert (D.Length = 1, "style-only change must be emitted");
      Assert (D (1).X = 0 and then Sym (D (1).Value) = "a",
              "style-only change keeps symbol");
      Assert (D (1).Value.Style.Fg.Set
              and then D (1).Value.Style.Fg.Value.Name
                = Tui.Style.Red,
              "style-only change carries new style");
   end Test_Diff_Style_Only;

   procedure Test_Set_String_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 2);
      B    : Buffer := Create (Area);
   begin
      Set_String (B, 2, 0, "abcd");
      Assert (Sym (Get (B, 2, 0)) = "a", "first written char");
      Assert (Sym (Get (B, 3, 0)) = "b", "second written char");
      Assert (Sym (Get (B, 0, 0)) = "", "unwritten cell stays empty");
   end Test_Set_String_Clip;

   procedure Test_Set_String_Right_Edge
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 2);
      B    : Buffer := Create (Area);
   begin
      Set_String (B, 0, 0, "abcd");
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = "b"
              and then Sym (Get (B, 2, 0)) = "c"
              and then Sym (Get (B, 3, 0)) = "d",
              "exact-width write fills 0..3");

      B := Create (Area);
      Set_String (B, 0, 0, "abcde");
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 3, 0)) = "d",
              "overflow write clips to width 4");
   end Test_Set_String_Right_Edge;

   procedure Test_Resize_Overlap
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Small : Buffer := Create ((X => 0, Y => 0, Width => 3, Height => 2));
      Big   : Buffer;
   begin
      Set (Small, 1, 1, Make_Cell ('z'));
      Big := Small;
      Resize (Big, (X => 0, Y => 0, Width => 4, Height => 3));
      Assert (Sym (Get (Big, 1, 1)) = "z", "overlap cell kept");
      Assert (Sym (Get (Big, 3, 2)) = "", "new cell is cleared");
      Assert (Sym (Get (Small, 1, 1)) = "z",
              "resize must not mutate copy");
   end Test_Resize_Overlap;

   procedure Test_Resize_Shrink
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer := Create ((X => 0, Y => 0, Width => 4, Height => 2));
   begin
      Set (B, 0, 0, Make_Cell ('a'));
      Set (B, 3, 1, Make_Cell ('z'));
      Resize (B, (X => 0, Y => 0, Width => 2, Height => 2));
      Assert (Sym (Get (B, 0, 0)) = "a", "overlap cell kept");
      Assert (Sym (Get (B, 1, 1)) = "", "other overlap cell cleared");
      Resize (B, (X => 0, Y => 0, Width => 4, Height => 2));
      Assert (Sym (Get (B, 3, 1)) = "",
              "cell outside new area was dropped");
   end Test_Resize_Shrink;

   procedure Test_Resize_Shifted_Origin
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      B : Buffer := Create ((X => 0, Y => 0, Width => 3, Height => 3));
   begin
      Set (B, 2, 1, Make_Cell ('q'));
      Set (B, 1, 2, Make_Cell ('p'));
      Set (B, 0, 0, Make_Cell ('x'));
      Resize (B, (X => 1, Y => 1, Width => 3, Height => 3));
      Assert (Sym (Get (B, 2, 1)) = "q",
              "shifted overlap cell kept at global coords");
      Assert (Sym (Get (B, 1, 2)) = "p",
              "second shifted overlap cell kept");
      Assert (Sym (Get (B, 1, 1)) = "", "unwritten overlap cell empty");
      Assert (Area (B) = (X => 1, Y => 1, Width => 3, Height => 3),
              "region updated to new area");
   end Test_Resize_Shifted_Origin;

   procedure Test_Set_Span_UTF8_Cells
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area     : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 2);
      B        : Buffer := Create (Area);
      Box      : constant String := Tui.Symbols.UTF8 (16#2500#);
      Braille  : constant String := Tui.Symbols.UTF8 (16#28FF#);
      Bad_Cell : constant String := [1 => Character'Val (16#FF#)];
      Style    : constant Tui.Style.Style := Red_Bold;
   begin
      Assert (Box'Length = 3 and then Braille'Length = 3,
              "test glyphs are three-byte UTF-8");

      Set_Span (B, 0, 0, Tui.Text.To_Span (Box & Braille, Style));

      Assert (Sym (Get (B, 0, 0)) = Box,
              "first glyph occupies one cell with all three bytes");
      Assert (Sym (Get (B, 1, 0)) = Braille,
              "second glyph lands in the next cell");
      Assert (Sym (Get (B, 2, 0)) = "",
              "no extra cell written after two glyphs");
      Assert (Get (B, 0, 0).Style = Style and then
              not Get (B, 0, 0).Skip,
              "Set_Span applies span style and clears Skip");

      Set_Span (B, 3, 0, Tui.Text.To_Span (Box & "z", Style));
      Assert (Sym (Get (B, 3, 0)) = Box,
              "glyph at last column is written whole");

      Set_Span (B, 0, 1, Tui.Text.To_Span (Bad_Cell, Style));
      Assert (Sym (Get (B, 0, 1)) = Bad_Cell and then
              Sym (Get (B, 1, 1)) = "",
              "malformed byte becomes one cell byte");
   end Test_Set_Span_UTF8_Cells;

   procedure Test_Set_Style_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area    : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 3);
      B       : Buffer := Create (Area);
      Overlay : constant Tui.Style.Style := Red_Bold;
      Patched : Cell;
   begin
      Set_String (B, 0, 0, "abcd");
      Set_String (B, 0, 1, "efgh");
      Set_String (B, 0, 2, "ijkl");
      Patched := Get (B, 1, 0);
      Patched.Style := Blue_Style;
      Set (B, 1, 0, Patched);

      Set_Style (B, (X => 1, Y => 0, Width => 2, Height => 2), Overlay);

      Assert (Get (B, 1, 0).Style.Fg.Set
              and then Get (B, 1, 0).Style.Fg.Value.Name = Tui.Style.Red,
              "overlay Fg applied inside intersection");
      Assert (Get (B, 1, 0).Style.Bg.Set
              and then Get (B, 1, 0).Style.Bg.Value.Name = Tui.Style.Blue,
              "existing Bg preserved by patch");
      Assert (Tui.Style.Has (Get (B, 1, 0).Style.Modifiers, Tui.Style.Bold),
              "overlay modifier added inside intersection");
      Assert (Sym (Get (B, 1, 0)) = "b",
              "Set_Style keeps cell symbol");
      Assert (Get (B, 2, 0).Style = Overlay
              and then Get (B, 1, 1).Style = Overlay
              and then Get (B, 2, 1).Style = Overlay,
              "all intersecting cells patched");
      Assert (Get (B, 0, 0).Style = Tui.Style.Default_Style
              and then Get (B, 3, 0).Style = Tui.Style.Default_Style
              and then Get (B, 0, 1).Style = Tui.Style.Default_Style
              and then Get (B, 1, 2).Style = Tui.Style.Default_Style,
              "cells outside Area keep their style");
      Assert (Sym (Get (B, 0, 0)) = "a" and then Sym (Get (B, 3, 2)) = "l",
              "cells outside Area keep their symbols");
   end Test_Set_Style_Intersection;

   procedure Test_Clear_Area_Intersection
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area  : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 2);
      B     : Buffer := Create (Area);
      First : Cell;
      Clear : Cell;
   begin
      Set_String (B, 0, 0, "abcd");
      Set_String (B, 0, 1, "efgh");
      First := Get (B, 0, 0);
      First.Skip := True;
      Set (B, 0, 0, First);
      Clear := Get (B, 2, 0);
      Clear.Skip := True;
      Clear.Style := Red_Bold;
      Set (B, 2, 0, Clear);

      Clear_Area (B, (X => 1, Y => 0, Width => 2, Height => 1));

      Assert (Is_Blank (Get (B, 1, 0)),
              "cleared cell is single space, default style, Skip False");
      Assert (Is_Blank (Get (B, 2, 0)),
              "cleared cell resets Skip and style");
      Assert (Sym (Get (B, 0, 0)) = "a" and then Get (B, 0, 0).Skip,
              "outside Skip cell preserved");
      Assert (Sym (Get (B, 3, 0)) = "d",
              "outside cell on same row preserved");
      Assert (Sym (Get (B, 0, 1)) = "e"
              and then Sym (Get (B, 3, 1)) = "h",
              "other row preserved");
   end Test_Clear_Area_Intersection;

   procedure Test_Set_Line_Spans_Clipped
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 6, Height => 2);
      B    : Buffer := Create (Area);
      L    : Tui.Text.Line :=
        Tui.Text.To_Line ("ab", Style => Red_Bold);
      Blue : constant Tui.Style.Style :=
        Tui.Style.With_Modifier
          ((Fg => Tui.Style.To_Optional (Tui.Style.Named (Tui.Style.Cyan)),
            Bg => Tui.Style.Default_Style.Bg,
            Underline => Tui.Style.Default_Style.Underline,
            Modifiers => Tui.Style.With_Modifier
              (Tui.Style.No_Modifiers, Tui.Style.Italic)),
           Tui.Style.Reversed);
   begin
      L.Spans.Append (Tui.Text.To_Span ("cdef", Blue));
      Set_Line (B, 2, 1, L);

      Assert (Sym (Get (B, 2, 1)) = "a" and then Sym (Get (B, 3, 1)) = "b",
              "first span written at start X");
      Assert (Get (B, 2, 1).Style = Red_Bold
              and then Get (B, 3, 1).Style = Red_Bold,
              "first span carries its style");
      Assert (Sym (Get (B, 4, 1)) = "c" and then Sym (Get (B, 5, 1)) = "d",
              "second span follows and clips at right edge");
      Assert (Get (B, 4, 1).Style = Blue
              and then Get (B, 5, 1).Style = Blue,
              "second span carries its style");
      Assert (Sym (Get (B, 0, 1)) = "" and then Sym (Get (B, 1, 1)) = "",
              "cells before start X untouched");
   end Test_Set_Line_Spans_Clipped;

   procedure Test_Set_Line_Max_Width
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 8, Height => 1);
      B    : Buffer := Create (Area);
      L    : Tui.Text.Line :=
        Tui.Text.To_Line ("abc", Style => Red_Bold);
   begin
      L.Spans.Append (Tui.Text.To_Span ("def", Blue_Style));
      Set_Line (B, 0, 0, L, Max_Width => 4);

      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = "b"
              and then Sym (Get (B, 2, 0)) = "c"
              and then Sym (Get (B, 3, 0)) = "d",
              "Max_Width writes exactly four cells across spans");
      Assert (Sym (Get (B, 4, 0)) = "",
              "cell past Max_Width untouched");
   end Test_Set_Line_Max_Width;

   procedure Test_Set_Span_Wide_Glyph
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 1);
      B    : Buffer := Create (Area);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
   begin
      Set_Span (B, 0, 0, Tui.Text.To_Span ("a" & Shi & "b", Red_Bold));
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then not Get (B, 0, 0).Skip,
              "ASCII before wide glyph");
      Assert (Sym (Get (B, 1, 0)) = Shi
              and then not Get (B, 1, 0).Skip,
              "wide glyph occupies first cell");
      Assert (Get (B, 1, 0).Style = Red_Bold,
              "wide glyph carries span style");
      Assert (Sym (Get (B, 2, 0)) = " "
              and then Get (B, 2, 0).Skip,
              "second cell is blank and Skip");
      Assert (Get (B, 2, 0).Style = Red_Bold,
              "continuation keeps span style");
      Assert (Sym (Get (B, 3, 0)) = "b"
              and then not Get (B, 3, 0).Skip,
              "next glyph starts after wide pair");
      Assert (Sym (Get (B, 4, 0)) = "",
              "trailing cell untouched");
   end Test_Set_Span_Wide_Glyph;

   procedure Test_Set_Span_Combining
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Acute : constant String := Tui.Symbols.UTF8 (16#0301#);
      Shi   : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Long  : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.To_Unbounded_String ("a");
      B     : Buffer;
   begin
      for I in 1 .. 20 loop
         Ada.Strings.Unbounded.Append (Long, Acute);
      end loop;

      B := Create ((X => 0, Y => 0, Width => 5, Height => 1));
      Set_Span (B, 0, 0, Tui.Text.To_Span ("e" & Acute & "x"));
      Assert (Sym (Get (B, 0, 0)) = "e" & Acute,
              "combining mark attaches to previous cell");
      Assert (Sym (Get (B, 1, 0)) = "x",
              "next base glyph uses next cell");
      Assert (Sym (Get (B, 2, 0)) = "",
              "combining adds no cell");

      B := Create ((X => 0, Y => 0, Width => 5, Height => 1));
      Set_Span (B, 0, 0, Tui.Text.To_Span (Acute & "a"));
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = "",
              "leading combining mark ignored");

      B := Create ((X => 0, Y => 0, Width => 5, Height => 1));
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi & Acute));
      Assert (Sym (Get (B, 0, 0)) = Shi & Acute
              and then Get (B, 1, 0).Skip,
              "combining attaches to wide base cell");

      B := Create ((X => 0, Y => 0, Width => 5, Height => 1));
      Set_Span
        (B, 0, 0,
         Tui.Text.To_Span
           (Ada.Strings.Unbounded.To_String (Long)));
      Assert (Sym (Get (B, 0, 0))'Length <= 32
              and then Sym (Get (B, 0, 0))'Length > 1,
              "combining marks stop before symbol 32-byte limit");
      Assert (Sym (Get (B, 0, 0)) (1 .. 3) = "a" & Acute,
              "kept combining prefix stays on base cell");
   end Test_Set_Span_Combining;

   procedure Test_Set_Span_Wide_Edge_Clip
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      B    : Buffer := Create (Area);
      L    : constant Tui.Text.Line := Tui.Text.To_Line ("a" & Shi & "b");
      C    : Cell;
   begin
      Set_Span (B, 0, 0, Tui.Text.To_Span ("ab" & Shi & "z"));
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = "b",
              "ASCII prefix written");
      Assert (Sym (Get (B, 2, 0)) = Shi
              and then Get (B, 3, 0).Skip,
              "wide glyph fits in last two cells");
      Assert (Sym (Get (B, 3, 0)) = " ",
              "continuation cell is blank and trailing ASCII clipped");

      B := Create (Area);
      Set_Span (B, 3, 0, Tui.Text.To_Span (Shi));
      Assert (Sym (Get (B, 3, 0)) = "",
              "wide glyph at final column writes nothing");

      B := Create (Area);
      Set_Line (B, 0, 0, L, Max_Width => 2);
      Assert (Sym (Get (B, 0, 0)) = "a",
              "ASCII before wide glyph written at Max_Width 2");
      Assert (Sym (Get (B, 1, 0)) = ""
              and then not Get (B, 1, 0).Skip,
              "wide glyph needing two cells not half written");

      B := Create (Area);
      Set_Line (B, 0, 0, L, Max_Width => 3);
      Assert (Sym (Get (B, 1, 0)) = Shi
              and then Get (B, 2, 0).Skip,
              "wide glyph emitted when Max_Width leaves two cells");

      B := Create (Area);
      C := (Symbol =>
             Symbol_Strings.To_Bounded_String (Shi),
            Style => Red_Bold, Skip => False);
      Set (B, 3, 0, C);
      Assert (Sym (Get (B, 3, 0)) = ""
              and then not Get (B, 3, 0).Skip,
              "Set clips a wide glyph that does not fit");

      B := Create (Area);
      Set_Span (B, 0, 0,
                Tui.Text.To_Span (Shi & "a"));
      Set (B, 0, 0, Make_Cell ('q'));
      Assert (Sym (Get (B, 0, 0)) = "q",
              "direct Set overwrites wide first cell");
      Assert (Sym (Get (B, 1, 0)) = " "
              and then not Get (B, 1, 0).Skip,
              "direct Set clears continuation cell");
      Assert (Sym (Get (B, 2, 0)) = "a",
              "cell after wide pair preserved");
   end Test_Set_Span_Wide_Edge_Clip;

   procedure Test_Overwrite_Wide_Partners
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Jie  : constant String := Tui.Symbols.UTF8 (16#754C#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 6, Height => 1);
      B    : Buffer;
   begin
      B := Create (Area);
      Set_Span (B, 0, 0, Tui.Text.To_Span ("a" & Shi & "b"));
      Set_Span (B, 1, 0, Tui.Text.To_Span ("x"));
      Assert (Sym (Get (B, 1, 0)) = "x"
              and then not Get (B, 1, 0).Skip,
              "wide first cell replaced by narrow");
      Assert (Sym (Get (B, 2, 0)) = " "
              and then not Get (B, 2, 0).Skip,
              "old continuation cleared without Skip");
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 3, 0)) = "b",
              "neighbors untouched by wide to narrow");

      B := Create (Area);
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi & "z"));
      Set_Span (B, 1, 0, Tui.Text.To_Span ("y"));
      Assert (Sym (Get (B, 0, 0)) = " "
              and then not Get (B, 0, 0).Skip,
              "overwriting continuation clears wide base");
      Assert (Sym (Get (B, 1, 0)) = "y"
              and then not Get (B, 1, 0).Skip
              and then Sym (Get (B, 2, 0)) = "z",
              "continuation replaced by narrow cell");

      B := Create (Area);
      Set_String (B, 0, 0, "abcdef");
      Set_Span (B, 1, 0, Tui.Text.To_Span (Shi));
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = Shi
              and then Get (B, 2, 0).Skip
              and then Sym (Get (B, 3, 0)) = "d",
              "narrow to wide overwrites both cells cleanly");

      B := Create (Area);
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi));
      Set_Span (B, 1, 0, Tui.Text.To_Span (Jie));
      Assert (Sym (Get (B, 0, 0)) = " "
              and then not Get (B, 0, 0).Skip,
              "wide overwriting old continuation clears old base");
      Assert (Sym (Get (B, 1, 0)) = Jie
              and then Get (B, 2, 0).Skip,
              "new wide glyph starts at overwritten column");
      Assert (Sym (Get (B, 3, 0)) = "",
              "cell after new wide pair untouched");
   end Test_Overwrite_Wide_Partners;

   procedure Test_Diff_Wide_Cells
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 5, Height => 1);
      Prev : Buffer := Create (Area);
      Cur  : Buffer;
      D    : Change_Vectors.Vector;
   begin
      Set_Span (Prev, 0, 0, Tui.Text.To_Span ("a" & Shi & "b"));
      Cur := Prev;
      D := Diff (Prev, Cur);
      Assert (D.Length = 0, "identical wide buffers give empty diff");

      Clear_Area (Cur, (X => 1, Y => 0, Width => 2, Height => 1));
      D := Diff (Prev, Cur);
      Assert (D.Length = 2, "wide overwrite emits both columns");
      Assert (D (1).X = 1 and then Sym (D (1).Value) = " ",
              "first change clears wide glyph column");
      Assert (D (2).X = 2 and then not D (2).Value.Skip,
              "forced change clears wide continuation column");

      Cur := Create (Area);
      Set_Span (Cur, 0, 0, Tui.Text.To_Span (Shi));
      D := Diff (Create (Area), Cur);
      Assert (D.Length = 1 and then D (1).X = 0,
              "Current Skip continuation not emitted");
   end Test_Diff_Wide_Cells;

   procedure Test_Resize_Wide_Truncate_Right
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      B    : Buffer := Create (Area);
   begin
      Set_Span (B, 0, 0, Tui.Text.To_Span ("a" & Shi & "b"));
      Resize (B, (X => 0, Y => 0, Width => 2, Height => 1));
      Assert (Sym (Get (B, 0, 0)) = "a",
              "cell before truncated wide glyph kept");
      Assert (Sym (Get (B, 1, 0)) = " "
              and then not Get (B, 1, 0).Skip,
              "wide base at new right edge cleared to blank");
      Assert (Tui.Buffer.Area (B)
                = (X => 0, Y => 0, Width => 2, Height => 1),
              "region updated after shrink");

      B := Create (Area);
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi));
      Resize (B, (X => 0, Y => 0, Width => 1, Height => 1));
      Assert (Sym (Get (B, 0, 0)) = " "
              and then not Get (B, 0, 0).Skip,
              "single-column resize clears lone wide base");

      B := Create (Area);
      Set_Span (B, 1, 0, Tui.Text.To_Span (Shi));
      Resize (B, (X => 0, Y => 0, Width => 3, Height => 1));
      Assert (Sym (Get (B, 1, 0)) = Shi
              and then Get (B, 2, 0).Skip
              and then Sym (Get (B, 2, 0)) = " ",
              "wide pair fully inside shrunk area stays valid");
   end Test_Resize_Wide_Truncate_Right;

   procedure Test_Resize_Wide_Orphan_Left
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      B    : Buffer := Create (Area);
   begin
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi & "ab"));
      Assert (Get (B, 1, 0).Skip, "precondition old continuation Skip");
      Resize (B, (X => 1, Y => 0, Width => 3, Height => 1));
      Assert (Sym (Get (B, 1, 0)) = " "
              and then not Get (B, 1, 0).Skip,
              "left-edge continuation reset to blank");
      Assert (Sym (Get (B, 2, 0)) = "a"
              and then not Get (B, 2, 0).Skip
              and then Sym (Get (B, 3, 0)) = "b",
              "cells after orphan continuation preserved");
   end Test_Resize_Wide_Orphan_Left;

   procedure Test_Resize_Wide_Shift_Grow
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Area : constant Tui.Geometry.Rect :=
        (X => 2, Y => 0, Width => 3, Height => 1);
      B    : Buffer := Create (Area);
   begin
      Set_Span (B, 2, 0, Tui.Text.To_Span ("a" & Shi));
      Resize
        (B, (X => 1, Y => 0, Width => 5, Height => 1));
      Assert (Sym (Get (B, 1, 0)) = "",
              "new left cell cleared on grow");
      Assert (Sym (Get (B, 2, 0)) = "a",
              "shifted ASCII cell preserved");
      Assert (Sym (Get (B, 3, 0)) = Shi
              and then Get (B, 4, 0).Skip
              and then Sym (Get (B, 4, 0)) = " ",
              "shifted wide pair preserved with Skip continuation");
      Assert (Sym (Get (B, 5, 0)) = "",
              "new right cell cleared on grow");
      Resize
        (B, (X => 2, Y => 0, Width => 6, Height => 1));
      Assert (Sym (Get (B, 2, 0)) = "a"
              and then Sym (Get (B, 3, 0)) = Shi
              and then Get (B, 4, 0).Skip,
              "second shift keeps wide pair valid");
   end Test_Resize_Wide_Shift_Grow;

   procedure Test_Resize_Wide_Diff
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Shi  : constant String := Tui.Symbols.UTF8 (16#4E16#);
      Old_Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 4, Height => 1);
      New_Area : constant Tui.Geometry.Rect :=
        (X => 1, Y => 0, Width => 3, Height => 1);
      B   : Buffer := Create (Old_Area);
      Prev : constant Buffer := Create (New_Area);
      D   : Change_Vectors.Vector;
   begin
      Set_Span (B, 0, 0, Tui.Text.To_Span (Shi & "ab"));
      Resize (B, New_Area);
      D := Diff (Prev, B);
      Assert (D.Length = 3, "resized row emits changed cells");
      for C of D loop
         Assert (not C.Value.Skip,
                 "Diff after Resize never emits Skip");
      end loop;
      Assert (D (1).X = 1 and then Sym (D (1).Value) = " ",
              "orphan continuation normalized to emitted blank");
      Assert (D (2).X = 2 and then Sym (D (2).Value) = "a"
              and then D (3).X = 3 and then Sym (D (3).Value) = "b",
              "preserved cells after Resize emitted normally");
   end Test_Resize_Wide_Diff;
   procedure Test_Create_Empty_Invariant
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 1, Y => 2, Width => 3, Height => 2);
      B : Buffer := Create (Area);
      procedure Check_All_Default (R : Tui.Geometry.Rect) is
         C : Cell;
      begin
         for Y in R.Y .. Tui.Geometry.Bottom (R) - 1 loop
            for X in R.X .. Tui.Geometry.Right (R) - 1 loop
               C := Get (B, X, Y);
               Assert (Sym (C) = "" and then not C.Skip
                       and then C.Style = Tui.Style.Default_Style,
                       "cell is empty-symbol default after create/resize");
               Assert (Display_Symbol (C) = " ",
                       "empty symbol displays as a single space");
            end loop;
         end loop;
      end Check_All_Default;
   begin
      Assert (Is_Blank (Blank_Cell), "Blank_Cell returns blank cell");
      Assert (Display_Symbol (Blank_Cell) = " ",
              "Blank_Cell displays as space");
      Check_All_Default (Area);
      Resize (B, (X => 0, Y => 0, Width => 5, Height => 3));
      Check_All_Default ((X => 0, Y => 0, Width => 5, Height => 3));
   end Test_Create_Empty_Invariant;

   procedure Test_Swap_Exchanges_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area_A : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 2, Height => 1);
      Area_B : constant Tui.Geometry.Rect :=
        (X => 1, Y => 2, Width => 3, Height => 2);
      A : Buffer := Create (Area_A);
      B : Buffer := Create (Area_B);
   begin
      Set (A, 0, 0, Make_Cell ('a'));
      Set (A, 1, 0, Make_Cell ('b'));
      Set (B, 1, 2, Make_Cell ('c'));
      Set (B, 3, 3, Make_Cell ('d'));
      Swap (A, B);
      Assert (Area (A) = Area_B and then Area (B) = Area_A,
              "Swap exchanges buffer areas");
      Assert (Sym (Get (A, 1, 2)) = "c"
              and then Sym (Get (A, 3, 3)) = "d",
              "A receives B content");
      Assert (Sym (Get (B, 0, 0)) = "a"
              and then Sym (Get (B, 1, 0)) = "b",
              "B receives A content");
      Set (A, 1, 2, Make_Cell ('z'));
      Assert (Sym (Get (B, 0, 0)) = "a",
              "swapped buffers own distinct cell storage");
      Set (B, 0, 0, Make_Cell ('q'));
      Assert (Sym (Get (A, 1, 2)) = "z",
              "updates after swap stay independent");
   end Test_Swap_Exchanges_State;

   procedure Test_Fill_Bulk_Row
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 2, Y => 1, Width => 4, Height => 3);
      B    : Buffer := Create (Area);
      Filled_Cell : constant Cell :=
        (Symbol => Symbol_Strings.To_Bounded_String ("#"),
         Style  => Red_Bold,
         Skip   => False);
   begin
      Fill (B, Filled_Cell);
      for Y in Area.Y .. Tui.Geometry.Bottom (Area) - 1 loop
         for X in Area.X .. Tui.Geometry.Right (Area) - 1 loop
            declare
               Got : constant Cell := Get (B, X, Y);
            begin
               Assert (Sym (Got) = "#" and then Got.Style = Red_Bold
                       and then not Got.Skip,
                       "Fill writes every cell in every row");
            end;
         end loop;
      end loop;
   end Test_Fill_Bulk_Row;
end Test_Buffer;
