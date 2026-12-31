with Ada.Unchecked_Deallocation;

package body Tui.Canvas is

   procedure Free is new Ada.Unchecked_Deallocation
     (Cell_Array, Cell_Array_Access);

   function Index
     (C : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return Positive is
     ((Natural (Row) - 1) * C.Col_Count + Natural (Col));

   overriding procedure Initialize (C : in out Canvas) is
   begin
      C.Row_Count := 0;
      C.Col_Count := 0;
      C.Cells := null;
   end Initialize;

   type Mask is mod 256;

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
      Result : Canvas;
   begin
      Result.Row_Count := Natural (Rows);
      Result.Col_Count := Natural (Cols);
      Result.Cells := new Cell_Array (1 .. Natural (Rows) * Natural (Cols));
      Result.Cells.all := [others => 0];
      return Result;
   end Create;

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
      Row : constant Dot_Size := Dot_Size (Natural (Y) / 4 + 1);
      Col : constant Dot_Size := Dot_Size (Natural (X) / 2 + 1);
      DX  : constant Natural := Natural (X) mod 2;
      DY  : constant Natural := Natural (Y) mod 4;
   begin
      if C.Cells = null or else Row > Dot_Size (C.Row_Count)
        or else Col > Dot_Size (C.Col_Count)
      then
         return;
      end if;
      C.Cells (Index (C, Row, Col)) := Natural
        (Mask (C.Cells (Index (C, Row, Col)))
         or Mask (2 ** (DY * 2 + DX)));
   end Set_Dot;

   function Is_Set
     (C : Canvas;
      X : Dot_Size;
      Y : Dot_Size) return Boolean
   is
      Row : constant Natural := Natural (Y) / 4 + 1;
      Col : constant Natural := Natural (X) / 2 + 1;
      DX  : constant Natural := Natural (X) mod 2;
      DY  : constant Natural := Natural (Y) mod 4;
   begin
      if C.Cells = null or else Row > C.Row_Count or else Col > C.Col_Count
      then
         return False;
      end if;
      return C.Cells ((Row - 1) * C.Col_Count + Col) /
        Natural (2 ** (DY * 2 + DX)) mod 2 = 1;
   end Is_Set;

   procedure Draw_Line
     (C  : in out Canvas;
      X0 : Integer;
      Y0 : Integer;
      X1 : Integer;
      Y1 : Integer)
   is
      Max_X : constant Integer :=
        (if C.Col_Count = 0 then -1 else 2 * Integer (C.Col_Count) - 1);
      Max_Y : constant Integer :=
        (if C.Row_Count = 0 then -1 else 4 * Integer (C.Row_Count) - 1);
      DX    : constant Integer := abs (X1 - X0);
      DY    : constant Integer := -abs (Y1 - Y0);
      SX    : constant Integer := (if X0 < X1 then 1 else -1);
      SY    : constant Integer := (if Y0 < Y1 then 1 else -1);
      Err   : Integer := DX + DY;
      X     : Integer := X0;
      Y     : Integer := Y0;
      E2    : Integer;
   begin
      loop
         if X >= 0 and then X <= Max_X and then Y >= 0 and then Y <= Max_Y
         then
            Set_Dot (C, Dot_Size (X), Dot_Size (Y));
         end if;
         exit when X = X1 and then Y = Y1;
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

   function To_Cell
     (C : Canvas;
      Row : Dot_Size;
      Col : Dot_Size) return String
   is
      Mask : constant Natural := C.Cells (Index (C, Row, Col));
   begin
      if Mask = 0 then
         return " ";
      end if;
      --  U+2800 + mask: bits 0-5 land in the third byte, bits 6-7 in the
      --  low bits of the second (E2 A0..A3 80..BF).
      return [1 => Character'Val (16#E2#),
              2 => Character'Val (16#A0# + Mask / 64),
              3 => Character'Val (16#80# + Mask mod 64)];
   end To_Cell;

   function Rows_Of (C : Canvas) return Natural is (C.Row_Count);

   function Cols_Of (C : Canvas) return Natural is (C.Col_Count);

end Tui.Canvas;