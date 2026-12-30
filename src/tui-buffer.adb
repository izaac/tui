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
