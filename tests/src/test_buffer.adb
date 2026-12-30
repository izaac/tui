with Ada.Containers;
with AUnit.Assertions;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;

package body Test_Buffer is
   use AUnit.Assertions;
   use Tui.Buffer;
   use type Ada.Containers.Count_Type;
   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;
   use type Tui.Style.Named_Color;

   function Make_Cell
     (Ch : Character; Skip : Boolean := False) return Cell
   is
     ((Symbol => Symbol_Strings.To_Bounded_String (String'(1 => Ch)),
       Style  => Tui.Style.Default_Style,
       Skip   => Skip));

   function Sym (C : Cell) return String is
     (Symbol_Strings.To_String (C.Symbol));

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
end Test_Buffer;
