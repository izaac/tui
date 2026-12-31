with Ada.Strings.Unbounded;
with Ada.Unchecked_Deallocation;

package body Tui.Buffer is

   use type Symbol_Strings.Bounded_String;
   use type Tui.Geometry.Coordinate;
   use type Tui.Style.Style;

   procedure Free is new Ada.Unchecked_Deallocation
     (Cell_Array, Cell_Array_Access);

   function IX (B : Buffer; X : Tui.Geometry.Coordinate) return Natural is
     (Natural (X - B.Region.X) + 1);

   function IY (B : Buffer; Y : Tui.Geometry.Coordinate) return Natural is
     (Natural (Y - B.Region.Y) + 1);

   overriding procedure Initialize (B : in out Buffer) is
   begin
      B.Region := (others => 0);
      B.Cells := null;
   end Initialize;

   overriding procedure Adjust (B : in out Buffer) is
      Copy : Cell_Array_Access := null;
   begin
      --  No Free of the incoming pointer: Ada finalizes the assignment
      --  target first, the source still owns the original array, and Adjust
      --  builds a fresh deep copy.
      if B.Cells /= null then
         Copy := new Cell_Array (B.Cells'Range (1), B.Cells'Range (2));
         Copy.all := B.Cells.all;
      end if;
      B.Cells := Copy;
   end Adjust;

   overriding procedure Finalize (B : in out Buffer) is
   begin
      if B.Cells /= null then
         Free (B.Cells);
      end if;
   end Finalize;

   function Create (Area : Tui.Geometry.Rect) return Buffer is
      Result : Buffer;
   begin
      Result.Region := Area;
      if not Tui.Geometry.Is_Empty (Area) then
         Result.Cells := new Cell_Array
           (1 .. Natural (Area.Width), 1 .. Natural (Area.Height));
      end if;
      return Result;
   end Create;

   function Area (B : Buffer) return Tui.Geometry.Rect is
   begin
      return B.Region;
   end Area;

   procedure Resize (B : in out Buffer; Area : Tui.Geometry.Rect) is
      Old_Region : constant Tui.Geometry.Rect := B.Region;
      Old_Cells  : Cell_Array_Access := B.Cells;
      New_Cells  : Cell_Array_Access := null;
   begin
      if not Tui.Geometry.Is_Empty (Area) then
         New_Cells := new Cell_Array
           (1 .. Natural (Area.Width), 1 .. Natural (Area.Height));
         if Old_Cells /= null then
            for Y in Old_Region.Y .. Tui.Geometry.Bottom (Old_Region) - 1 loop
               for X in
                 Old_Region.X .. Tui.Geometry.Right (Old_Region) - 1
               loop
                  if Tui.Geometry.Contains (Area, X, Y) then
                     New_Cells
                       (Natural (X - Area.X) + 1,
                        Natural (Y - Area.Y) + 1) :=
                       Old_Cells
                         (Natural (X - Old_Region.X) + 1,
                          Natural (Y - Old_Region.Y) + 1);
                  end if;
               end loop;
            end loop;
         end if;
      end if;

      B.Region := Area;
      B.Cells := New_Cells;
      if Old_Cells /= null then
         Free (Old_Cells);
      end if;
   end Resize;

   function Get
     (B : Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate) return Cell
   is
   begin
      return B.Cells (IX (B, X), IY (B, Y));
   end Get;

   procedure Set
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      C : Cell)
   is
   begin
      B.Cells (IX (B, X), IY (B, Y)) := C;
   end Set;

   procedure Fill (B : in out Buffer; C : Cell) is
   begin
      if B.Cells /= null then
         for Y in B.Cells'Range (2) loop
            for X in B.Cells'Range (1) loop
               B.Cells (X, Y) := C;
            end loop;
         end loop;
      end if;
   end Fill;

   procedure Set_String
     (B     : in out Buffer;
      X     : Tui.Geometry.Coordinate;
      Y     : Tui.Geometry.Coordinate;
      S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style)
   is
      Cur_X : Tui.Geometry.Coordinate := X;
      Right : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Right (B.Region);
   begin
      for Ch of S loop
         exit when Cur_X >= Right;
         Set
           (B, Cur_X, Y,
            (Symbol => Symbol_Strings.To_Bounded_String
               (String'(1 => Ch)),
             Style  => Style,
             Skip   => False));
         Cur_X := Cur_X + 1;
      end loop;
   end Set_String;

   procedure Set_Style
     (B     : in out Buffer;
      Area  : Tui.Geometry.Rect;
      Style : Tui.Style.Style)
   is
      C : Cell;
   begin
      if B.Cells = null or else Tui.Geometry.Is_Empty (Area) then
         return;
      end if;
      for Y in B.Region.Y .. Tui.Geometry.Bottom (B.Region) - 1 loop
         for X in B.Region.X .. Tui.Geometry.Right (B.Region) - 1 loop
            if Tui.Geometry.Contains (Area, X, Y) then
               C := B.Cells (IX (B, X), IY (B, Y));
               C.Style := Tui.Style.Patch (C.Style, Style);
               B.Cells (IX (B, X), IY (B, Y)) := C;
            end if;
         end loop;
      end loop;
   end Set_Style;

   procedure Clear_Area (B : in out Buffer; Area : Tui.Geometry.Rect) is
   begin
      if B.Cells = null or else Tui.Geometry.Is_Empty (Area) then
         return;
      end if;
      for Y in B.Region.Y .. Tui.Geometry.Bottom (B.Region) - 1 loop
         for X in B.Region.X .. Tui.Geometry.Right (B.Region) - 1 loop
            if Tui.Geometry.Contains (Area, X, Y) then
               B.Cells (IX (B, X), IY (B, Y)) :=
                 (Symbol => Symbol_Strings.To_Bounded_String (" "),
                  Style  => Tui.Style.Default_Style,
                  Skip   => False);
            end if;
         end loop;
      end loop;
   end Clear_Area;

   function Is_Continuation (C : Character) return Boolean is
     (Character'Pos (C) in 16#80# .. 16#BF#);

   --  Length in bytes of the UTF-8 sequence starting at S (I); a malformed
   --  lead or truncated sequence counts as one byte.
   function UTF8_Sequence_Length
     (S : String;
      I : Positive) return Natural;

   function UTF8_Sequence_Length
     (S : String;
      I : Positive) return Natural
   is
      B0 : constant Natural := Character'Pos (S (I));
   begin
      if B0 < 16#80# then
         return 1;
      elsif B0 in 16#C2# .. 16#DF#
        and then I < S'Last
        and then Is_Continuation (S (I + 1))
      then
         return 2;
      elsif B0 in 16#E0# .. 16#EF#
        and then I + 2 <= S'Last
        and then Is_Continuation (S (I + 1))
        and then Is_Continuation (S (I + 2))
      then
         return 3;
      elsif B0 in 16#F0# .. 16#F4#
        and then I + 3 <= S'Last
        and then Is_Continuation (S (I + 1))
        and then Is_Continuation (S (I + 2))
        and then Is_Continuation (S (I + 3))
      then
         return 4;
      else
         return 1;
      end if;
   end UTF8_Sequence_Length;

   function Put_Span
     (B         : in out Buffer;
      X         : Tui.Geometry.Coordinate;
      Y         : Tui.Geometry.Coordinate;
      Content   : String;
      Style     : Tui.Style.Style;
      Max_Cells : Natural) return Natural;

   function Put_Span
     (B         : in out Buffer;
      X         : Tui.Geometry.Coordinate;
      Y         : Tui.Geometry.Coordinate;
      Content   : String;
      Style     : Tui.Style.Style;
      Max_Cells : Natural) return Natural
   is
      Right  : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Right (B.Region);
      Bottom : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Bottom (B.Region);
      Cur_X  : Tui.Geometry.Coordinate := X;
      Count  : Natural := 0;
      I      : Positive := Content'First;
      Len    : Natural;
   begin
      if B.Cells = null or else Content'Length = 0
        or else Y < B.Region.Y or else Y >= Bottom
      then
         return 0;
      end if;
      while I <= Content'Last and then Count < Max_Cells loop
         Len := UTF8_Sequence_Length (Content, I);
         exit when Cur_X >= Right;
         if Cur_X >= B.Region.X then
            B.Cells (IX (B, Cur_X), IY (B, Y)) :=
              (Symbol => Symbol_Strings.To_Bounded_String
                 (Content (I .. I + Len - 1)),
               Style  => Style,
               Skip   => False);
            Count := Count + 1;
         end if;
         Cur_X := Cur_X + 1;
         I := I + Len;
      end loop;
      return Count;
   end Put_Span;

   procedure Set_Span
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      S : Tui.Text.Span)
   is
      Written : constant Natural :=
        Put_Span
          (B, X, Y,
           Ada.Strings.Unbounded.To_String (S.Content),
           S.Style, Natural'Last);
      pragma Unreferenced (Written);
   begin
      null;
   end Set_Span;

   procedure Set_Line
     (B         : in out Buffer;
      X, Y      : Tui.Geometry.Coordinate;
      L         : Tui.Text.Line;
      Max_Width : Natural := Natural'Last)
   is
      Cur_X   : Tui.Geometry.Coordinate := X;
      Written : Natural := 0;
   begin
      for S of L.Spans loop
         exit when Written >= Max_Width;
         declare
            N : constant Natural :=
              Put_Span
                (B, Cur_X, Y,
                 Ada.Strings.Unbounded.To_String (S.Content),
                 S.Style, Max_Width - Written);
         begin
            Cur_X := Cur_X + Tui.Geometry.Coordinate (N);
            Written := Written + N;
         end;
      end loop;
   end Set_Line;

   function Diff
     (Previous, Current : Buffer) return Change_Vectors.Vector
   is
      Result : Change_Vectors.Vector;
      W      : constant Natural := Natural (Current.Region.Width);
      H      : constant Natural := Natural (Current.Region.Height);
   begin
      if W = 0 or else H = 0 then
         return Result;
      end if;
      for Y in 0 .. H - 1 loop
         for X in 0 .. W - 1 loop
            declare
               GX : constant Tui.Geometry.Coordinate :=
                 Current.Region.X + Tui.Geometry.Coordinate (X);
               GY : constant Tui.Geometry.Coordinate :=
                 Current.Region.Y + Tui.Geometry.Coordinate (Y);
               Cur : constant Cell := Current.Cells (X + 1, Y + 1);
               Old : constant Cell := Previous.Cells (X + 1, Y + 1);
            begin
               if not Cur.Skip
                 and then (Cur.Symbol /= Old.Symbol
                           or else Cur.Style /= Old.Style)
               then
                  Result.Append
                    (Change'(X => GX, Y => GY, Value => Cur));
               end if;
            end;
         end loop;
      end loop;
      return Result;
   end Diff;

end Tui.Buffer;
