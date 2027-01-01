with Ada.Numerics.Generic_Elementary_Functions;
with Ada.Unchecked_Deallocation;
with Tui.Symbols;

package body Tui.Canvas is

   package Math is new Ada.Numerics.Generic_Elementary_Functions
     (Long_Long_Float);

   procedure Free is new Ada.Unchecked_Deallocation
     (Cell_Array, Cell_Array_Access);

   function Resolution_X (M : Marker) return Positive is
   begin
      if M = Braille or else M = Quadrant then
         return 2;
      else
         return 1;
      end if;
   end Resolution_X;

   function Resolution_Y (M : Marker) return Positive is
   begin
      case M is
         when Braille =>
            return 4;
         when Quadrant | HalfBlock =>
            return 2;
         when others =>
            return 1;
      end case;
   end Resolution_Y;

   function Floor_To_Int (X : Long_Long_Float)
      return Long_Long_Integer;
   function Round_To_Int (X : Long_Long_Float)
      return Long_Long_Integer;
   procedure Clip_Segment
     (X0, Y0, X1, Y1 : Long_Long_Integer;
      Max_X, Max_Y    : Long_Long_Integer;
      RX0, RY0        : out Long_Long_Integer;
      RX1, RY1        : out Long_Long_Integer;
      Ok              : out Boolean);
   procedure Circle_Raster
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer;
      Filled : Boolean);
   function Glyph_For (M : Marker; Mask : Natural) return String;

   function Index
     (C : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return Positive is
     ((Natural (Row) - 1) * C.Col_Count + Natural (Col));

   overriding procedure Initialize (C : in out Canvas) is
   begin
      C.Row_Count := 0;
      C.Col_Count := 0;
      C.Mark := Braille;
      C.Cells := null;
   end Initialize;

   overriding procedure Adjust (C : in out Canvas) is
   begin
      if C.Cells /= null then
         declare
            Copy : constant Cell_Array_Access :=
              new Cell_Array (C.Cells'Range);
         begin
            Copy.all := C.Cells.all;
            C.Cells := Copy;
         end;
      end if;
   end Adjust;

   overriding procedure Finalize (C : in out Canvas) is
   begin
      if C.Cells /= null then
         Free (C.Cells);
      end if;
   end Finalize;

   function Create (Rows, Cols : Dot_Size) return Canvas is
   begin
      return Create (Rows, Cols, Braille);
   end Create;

   function Create
     (Rows, Cols : Dot_Size;
      M          : Marker) return Canvas
   is
      Result : Canvas;
   begin
      Result.Row_Count := Natural (Rows);
      Result.Col_Count := Natural (Cols);
      Result.Mark := M;
      Result.Cells := new Cell_Array
        (1 .. Natural (Rows) * Natural (Cols));
      Result.Cells.all := [others => 0];
      return Result;
   end Create;

   function Marker_Of (C : Canvas) return Marker is
   begin
      return C.Mark;
   end Marker_Of;

   procedure Set_Marker (C : in out Canvas; M : Marker) is
   begin
      C.Mark := M;
      if C.Cells /= null then
         C.Cells.all := [others => 0];
      end if;
   end Set_Marker;

   procedure Clear (C : in out Canvas) is
   begin
      if C.Cells /= null then
         C.Cells.all := [others => 0];
      end if;
   end Clear;

   procedure Set_Dot
     (C : in out Canvas;
      X : Dot_Size;
      Y : Dot_Size)
   is
      Rx  : constant Positive := Resolution_X (C.Mark);
      Ry  : constant Positive := Resolution_Y (C.Mark);
      Row : constant Natural := Natural (Y) / Ry + 1;
      Col : constant Natural := Natural (X) / Rx + 1;
      Dx  : constant Natural := Natural (X) mod Rx;
      Dy  : constant Natural := Natural (Y) mod Ry;
   begin
      if C.Cells = null or else Row > C.Row_Count
        or else Col > C.Col_Count
      then
         return;
      end if;
      declare
         Pos : constant Positive :=
           Index (C, Dot_Size (Row), Dot_Size (Col));
         Bit : constant Natural := Dy * Rx + Dx;
      begin
         if (C.Cells (Pos) / (2 ** Bit)) mod 2 = 0 then
            C.Cells (Pos) := C.Cells (Pos) + 2 ** Bit;
         end if;
      end;
   end Set_Dot;

   procedure Set_Point
     (C : in out Canvas;
      X : Integer;
      Y : Integer)
   is
      Max_X : constant Long_Long_Integer :=
        Long_Long_Integer (C.Col_Count) *
        Long_Long_Integer (Resolution_X (C.Mark)) - 1;
      Max_Y : constant Long_Long_Integer :=
        Long_Long_Integer (C.Row_Count) *
        Long_Long_Integer (Resolution_Y (C.Mark)) - 1;
   begin
      if C.Cells = null or else C.Row_Count = 0
        or else C.Col_Count = 0 or else X < 0 or else Y < 0
        or else Long_Long_Integer (X) > Max_X
        or else Long_Long_Integer (Y) > Max_Y
      then
         return;
      end if;
      Set_Dot (C, Dot_Size (X), Dot_Size (Y));
   end Set_Point;

   function Is_Set
     (C : Canvas;
      X : Dot_Size;
      Y : Dot_Size) return Boolean
   is
      Rx  : constant Positive := Resolution_X (C.Mark);
      Ry  : constant Positive := Resolution_Y (C.Mark);
      Row : constant Natural := Natural (Y) / Ry + 1;
      Col : constant Natural := Natural (X) / Rx + 1;
      Dx  : constant Natural := Natural (X) mod Rx;
      Dy  : constant Natural := Natural (Y) mod Ry;
      Bit : constant Natural := Dy * Rx + Dx;
   begin
      if C.Cells = null or else Row > C.Row_Count
        or else Col > C.Col_Count
      then
         return False;
      end if;
      return
        C.Cells ((Row - 1) * C.Col_Count + Col) / (2 ** Bit)
        mod 2 = 1;
   end Is_Set;

   function Floor_To_Int (X : Long_Long_Float)
      return Long_Long_Integer
   is
      N : constant Long_Long_Integer := Long_Long_Integer (X);
   begin
      if Long_Long_Float (N) > X
        and then N > Long_Long_Integer'First
      then
         return N - 1;
      end if;
      return N;
   end Floor_To_Int;

   function Round_To_Int (X : Long_Long_Float)
      return Long_Long_Integer
   is
   begin
      if X >= 0.0 then
         return Floor_To_Int (X + 0.5);
      else
         return -Floor_To_Int (-X + 0.5);
      end if;
   end Round_To_Int;

   procedure Clip_Segment
     (X0, Y0, X1, Y1 : Long_Long_Integer;
      Max_X, Max_Y    : Long_Long_Integer;
      RX0, RY0        : out Long_Long_Integer;
      RX1, RY1        : out Long_Long_Integer;
      Ok              : out Boolean)
   is
      Dx : constant Long_Long_Float :=
        Long_Long_Float (X1) - Long_Long_Float (X0);
      Dy : constant Long_Long_Float :=
        Long_Long_Float (Y1) - Long_Long_Float (Y0);
      T0 : Long_Long_Float := 0.0;
      T1 : Long_Long_Float := 1.0;
      P  : array (1 .. 4) of Long_Long_Float;
      Q  : array (1 .. 4) of Long_Long_Float;
      R  : Long_Long_Float;
   begin
      Ok := False;
      RX0 := 0;
      RY0 := 0;
      RX1 := 0;
      RY1 := 0;
      if Max_X < 0 or else Max_Y < 0 then
         return;
      end if;
      P := [-Dx, Dx, -Dy, Dy];
      Q := [Long_Long_Float (X0), Long_Long_Float (Max_X - X0),
            Long_Long_Float (Y0), Long_Long_Float (Max_Y - Y0)];
      for I in 1 .. 4 loop
         if P (I) = 0.0 then
            if Q (I) < 0.0 then
               return;
            end if;
         else
            R := Q (I) / P (I);
            if P (I) < 0.0 then
               if R > T0 then
                  T0 := R;
               end if;
            else
               if R < T1 then
                  T1 := R;
               end if;
            end if;
            if T0 > T1 then
               return;
            end if;
         end if;
      end loop;
      RX0 := Round_To_Int (Long_Long_Float (X0) + T0 * Dx);
      RY0 := Round_To_Int (Long_Long_Float (Y0) + T0 * Dy);
      RX1 := Round_To_Int (Long_Long_Float (X0) + T1 * Dx);
      RY1 := Round_To_Int (Long_Long_Float (Y0) + T1 * Dy);
      RX0 := Long_Long_Integer'Max (0, Long_Long_Integer'Min (Max_X, RX0));
      RY0 := Long_Long_Integer'Max (0, Long_Long_Integer'Min (Max_Y, RY0));
      RX1 := Long_Long_Integer'Max (0, Long_Long_Integer'Min (Max_X, RX1));
      RY1 := Long_Long_Integer'Max (0, Long_Long_Integer'Min (Max_Y, RY1));
      Ok := True;
   end Clip_Segment;

   procedure Draw_Line
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer)
   is
      Max_X : constant Long_Long_Integer :=
        Long_Long_Integer (C.Col_Count) *
        Long_Long_Integer (Resolution_X (C.Mark)) - 1;
      Max_Y : constant Long_Long_Integer :=
        Long_Long_Integer (C.Row_Count) *
        Long_Long_Integer (Resolution_Y (C.Mark)) - 1;
      EX0, EY0, EX1, EY1 : Long_Long_Integer;
      Ok    : Boolean;
      DX    : Long_Long_Integer;
      DY    : Long_Long_Integer;
      SX    : Long_Long_Integer;
      SY    : Long_Long_Integer;
      Err   : Long_Long_Integer;
      X     : Long_Long_Integer;
      Y     : Long_Long_Integer;
      E2    : Long_Long_Integer;
   begin
      if C.Cells = null or else C.Row_Count = 0
        or else C.Col_Count = 0
      then
         return;
      end if;
      Clip_Segment
        (Long_Long_Integer (X0), Long_Long_Integer (Y0),
         Long_Long_Integer (X1), Long_Long_Integer (Y1),
         Max_X, Max_Y, EX0, EY0, EX1, EY1, Ok);
      if not Ok then
         return;
      end if;
      DX := abs (EX1 - EX0);
      DY := -abs (EY1 - EY0);
      SX := (if EX0 < EX1 then 1 else -1);
      SY := (if EY0 < EY1 then 1 else -1);
      Err := DX + DY;
      X := EX0;
      Y := EY0;
      loop
         Set_Dot (C, Dot_Size (X), Dot_Size (Y));
         exit when X = EX1 and then Y = EY1;
         E2 := 2 * Err;
         if E2 >= DY then
            Err := Err + DY;
            X := X + SX;
         end if;
         if E2 <= DX then
            Err := Err + DX;
            Y := Y + SY;
         end if;
      end loop;
   end Draw_Line;

   procedure Draw_Rectangle
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer)
   is
   begin
      Draw_Line (C, X0, Y0, X1, Y0);
      Draw_Line (C, X1, Y0, X1, Y1);
      Draw_Line (C, X1, Y1, X0, Y1);
      Draw_Line (C, X0, Y1, X0, Y0);
   end Draw_Rectangle;

   procedure Fill_Rectangle
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer)
   is
      Max_X : constant Long_Long_Integer :=
        Long_Long_Integer (C.Col_Count) *
        Long_Long_Integer (Resolution_X (C.Mark)) - 1;
      Max_Y : constant Long_Long_Integer :=
        Long_Long_Integer (C.Row_Count) *
        Long_Long_Integer (Resolution_Y (C.Mark)) - 1;
      LX : Long_Long_Integer :=
        Long_Long_Integer'Min (Long_Long_Integer (X0),
                               Long_Long_Integer (X1));
      RX : Long_Long_Integer :=
        Long_Long_Integer'Max (Long_Long_Integer (X0),
                               Long_Long_Integer (X1));
      TY : Long_Long_Integer :=
        Long_Long_Integer'Min (Long_Long_Integer (Y0),
                               Long_Long_Integer (Y1));
      BY : Long_Long_Integer :=
        Long_Long_Integer'Max (Long_Long_Integer (Y0),
                               Long_Long_Integer (Y1));
   begin
      if C.Cells = null or else Max_X < 0 or else Max_Y < 0 then
         return;
      end if;
      LX := Long_Long_Integer'Max (0, LX);
      RX := Long_Long_Integer'Min (Max_X, RX);
      TY := Long_Long_Integer'Max (0, TY);
      BY := Long_Long_Integer'Min (Max_Y, BY);
      if LX > RX or else TY > BY then
         return;
      end if;
      for Y in TY .. BY loop
         for X in LX .. RX loop
            Set_Dot (C, Dot_Size (X), Dot_Size (Y));
         end loop;
      end loop;
   end Fill_Rectangle;

   procedure Circle_Raster
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer;
      Filled : Boolean)
   is
      Max_X : constant Long_Long_Integer :=
        Long_Long_Integer (C.Col_Count) *
        Long_Long_Integer (Resolution_X (C.Mark)) - 1;
      Max_Y : constant Long_Long_Integer :=
        Long_Long_Integer (C.Row_Count) *
        Long_Long_Integer (Resolution_Y (C.Mark)) - 1;
      R  : constant Long_Long_Integer := Long_Long_Integer (Radius);
      XC : constant Long_Long_Integer := Long_Long_Integer (CX);
      YC : constant Long_Long_Integer := Long_Long_Integer (CY);
      RF : constant Long_Long_Float := Long_Long_Float (R);
      LX : Long_Long_Integer;
      RX : Long_Long_Integer;
      YOFF : Long_Long_Integer;
      Y1 : Long_Long_Integer;
      Y2 : Long_Long_Integer;
      D  : Long_Long_Float;
      DX : Long_Long_Float;
   begin
      if C.Cells = null or else Radius < 0
        or else Max_X < 0 or else Max_Y < 0
      then
         return;
      end if;
      LX := Long_Long_Integer'Max (0, XC - R);
      RX := Long_Long_Integer'Min (Max_X, XC + R);
      if LX > RX then
         return;
      end if;
      for X in LX .. RX loop
         DX := Long_Long_Float (X) - Long_Long_Float (XC);
         D := RF * RF - DX * DX;
         if D >= 0.0 then
            YOFF := Floor_To_Int (Math.Sqrt (D));
            Y1 := YC - YOFF;
            Y2 := YC + YOFF;
            if Filled then
               Y1 := Long_Long_Integer'Max (0, Y1);
               Y2 := Long_Long_Integer'Min (Max_Y, Y2);
               if Y1 <= Y2 then
                  for Y in Y1 .. Y2 loop
                     Set_Dot (C, Dot_Size (X), Dot_Size (Y));
                  end loop;
               end if;
            else
               if Y1 >= 0 and then Y1 <= Max_Y then
                  Set_Dot (C, Dot_Size (X), Dot_Size (Y1));
               end if;
               if Y2 /= Y1 and then Y2 >= 0 and then Y2 <= Max_Y
               then
                  Set_Dot (C, Dot_Size (X), Dot_Size (Y2));
               end if;
            end if;
         end if;
      end loop;
   end Circle_Raster;

   procedure Draw_Circle
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer)
   is
   begin
      Circle_Raster (C, CX, CY, Radius, Filled => False);
   end Draw_Circle;

   procedure Fill_Circle
     (C      : in out Canvas;
      CX     : Integer;
      CY     : Integer;
      Radius : Integer)
   is
   begin
      Circle_Raster (C, CX, CY, Radius, Filled => True);
   end Fill_Circle;

   function Encode (Code : Natural) return String is
     (Tui.Symbols.UTF8 (Code));

   function Glyph_For (M : Marker; Mask : Natural) return String is
      Quadrants : constant array (0 .. 15) of Natural :=
        [0, 16#2598#, 16#259D#, 16#2580#,
         16#2596#, 16#258C#, 16#259E#, 16#259B#,
         16#2597#, 16#259A#, 16#2590#, 16#259C#,
         16#2584#, 16#2599#, 16#259F#, 16#2588#];
      Bits : constant Natural := Mask mod 256;
   begin
      case M is
         when Braille =>
            if Bits = 0 then
               return " ";
            end if;
            return Encode (16#2800# + Bits);
         when Block =>
            if Bits mod 2 = 0 then
               return " ";
            end if;
            return Encode (16#2588#);
         when Bar =>
            if Bits mod 2 = 0 then
               return " ";
            end if;
            return Encode (16#2584#);
         when Dot =>
            if Bits mod 2 = 0 then
               return " ";
            end if;
            return Encode (16#2022#);
         when HalfBlock =>
            case Bits mod 4 is
               when 0 =>
                  return " ";
               when 1 =>
                  return Encode (16#2580#);
               when 2 =>
                  return Encode (16#2584#);
               when others =>
                  return Encode (16#2588#);
            end case;
         when Quadrant =>
            if Quadrants (Bits mod 16) = 0 then
               return " ";
            end if;
            return Encode (Quadrants (Bits mod 16));
      end case;
   end Glyph_For;

   function To_Cell
     (C   : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return String
   is
   begin
      if C.Cells = null or else Row = 0 or else Col = 0
        or else Natural (Row) > C.Row_Count
        or else Natural (Col) > C.Col_Count
      then
         return " ";
      end if;
      return Glyph_For (C.Mark, C.Cells (Index (C, Row, Col)));
   end To_Cell;

   function Rows_Of (C : Canvas) return Natural is (C.Row_Count);

   function Cols_Of (C : Canvas) return Natural is (C.Col_Count);

end Tui.Canvas;
