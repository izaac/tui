with Ada.Strings.Unbounded;
with Ada.Unchecked_Deallocation;
with Tui.Unicode;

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

   function Is_Wide (C : Cell) return Boolean;

   function Is_Wide (C : Cell) return Boolean is
      Sym : constant String := Symbol_Strings.To_String (C.Symbol);
   begin
      if C.Skip or else Sym'Length <= 1 then
         return False;
      end if;
      return Tui.Unicode.Glyph_Width (Sym) = 2;
   end Is_Wide;

   function Blank_Cell (Style : Tui.Style.Style) return Cell is
     ((Symbol => Symbol_Strings.To_Bounded_String (" "),
       Style  => Style,
       Skip   => False));

   function Blank_Cell return Cell is
     (Blank_Cell (Tui.Style.Default_Style));

   function Display_Symbol (C : Cell) return String is
      Sym : constant String := Symbol_Strings.To_String (C.Symbol);
   begin
      if Sym'Length = 0 then
         return " ";
      end if;
      return Sym;
   end Display_Symbol;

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

   procedure Swap (A, B : in out Buffer) is
      Region : constant Tui.Geometry.Rect := A.Region;
      Cells  : constant Cell_Array_Access := A.Cells;
   begin
      A.Region := B.Region;
      B.Region := Region;
      A.Cells := B.Cells;
      B.Cells := Cells;
   end Swap;

   procedure Normalize_Wide_Edges (B : in out Buffer);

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
      Normalize_Wide_Edges (B);
   end Resize;

   procedure Normalize_Wide_Edges (B : in out Buffer) is
      W    : constant Natural := Natural (B.Region.Width);
      H    : constant Natural := Natural (B.Region.Height);
      Prev : Cell;
   begin
      if B.Cells = null or else W = 0 or else H = 0 then
         return;
      end if;
      for Y in 1 .. H loop
         for X in 1 .. W loop
            declare
               C : Cell := B.Cells (X, Y);
            begin
               if C.Skip then
                  if X > 1 then
                     Prev := B.Cells (X - 1, Y);
                     declare
                        S : constant String :=
                          Symbol_Strings.To_String (Prev.Symbol);
                     begin
                        if not Prev.Skip
                          and then Tui.Unicode.Glyph_Width (S) = 2
                        then
                           --  Valid continuation; keep it blank and Skip.
                           if Symbol_Strings.To_String (C.Symbol) /= " " then
                              C.Symbol := Symbol_Strings.To_Bounded_String
                                (" ");
                              B.Cells (X, Y) := C;
                           end if;
                        else
                           B.Cells (X, Y) := Blank_Cell;
                        end if;
                     end;
                  else
                     B.Cells (X, Y) := Blank_Cell;
                  end if;
               else
                  declare
                     S : constant String :=
                       Symbol_Strings.To_String (C.Symbol);
                  begin
                     if Tui.Unicode.Glyph_Width (S) = 2 then
                        if X = W then
                           B.Cells (X, Y) := Blank_Cell;
                        elsif not B.Cells (X + 1, Y).Skip then
                           B.Cells (X + 1, Y) :=
                             (Symbol => Symbol_Strings.To_Bounded_String
                                (" "),
                              Style  => C.Style,
                              Skip   => True);
                        end if;
                     end if;
                  end;
               end if;
            end;
         end loop;
      end loop;
   end Normalize_Wide_Edges;

   function Get
     (B : Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate) return Cell
   is
   begin
      return B.Cells (IX (B, X), IY (B, Y));
   end Get;

   procedure Put_Raw
     (B    : in out Buffer;
      X, Y : Tui.Geometry.Coordinate;
      C    : Cell);

   procedure Put_Raw
     (B    : in out Buffer;
      X, Y : Tui.Geometry.Coordinate;
      C    : Cell)
   is
   begin
      B.Cells (IX (B, X), IY (B, Y)) := C;
   end Put_Raw;

   procedure Set
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      C : Cell)
   is
      Right : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Right (B.Region);
      Sym   : constant String :=
        Symbol_Strings.To_String (C.Symbol);
      W     : constant Natural :=
        (if C.Skip or else Sym'Length = 0
         then 1
         else Tui.Unicode.Glyph_Width (Sym));
      Old   : Cell;
      Left  : Cell;
      Next  : Cell;
      Next2 : Cell;
   begin
      if not C.Skip and then W = 2 and then X + 1 >= Right then
         return;
      end if;

      Old := B.Cells (IX (B, X), IY (B, Y));
      if Old.Skip then
         if X > B.Region.X then
            Left := B.Cells (IX (B, X - 1), IY (B, Y));
            if not Left.Skip
              and then Tui.Unicode.Glyph_Width
                (Symbol_Strings.To_String (Left.Symbol)) = 2
            then
               Put_Raw (B, X - 1, Y, Blank_Cell);
            end if;
         end if;
      elsif X + 1 < Right then
         Next := B.Cells (IX (B, X + 1), IY (B, Y));
         if Next.Skip then
            Put_Raw (B, X + 1, Y, Blank_Cell);
         end if;
      end if;

      if not C.Skip and then W = 2 and then X + 2 < Right then
         Next2 := B.Cells (IX (B, X + 2), IY (B, Y));
         if Next2.Skip then
            Put_Raw (B, X + 2, Y, Blank_Cell);
         end if;
      end if;

      Put_Raw (B, X, Y, C);

      if not C.Skip and then W = 2 then
         Put_Raw (B, X + 1, Y,
                  (Symbol => Symbol_Strings.To_Bounded_String (" "),
                   Style  => C.Style,
                   Skip   => True));
      end if;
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
      Overlap : constant Tui.Geometry.Rect :=
        Tui.Geometry.Intersect (B.Region, Area);
      C : Cell;
   begin
      if B.Cells = null or else Tui.Geometry.Is_Empty (Overlap) then
         return;
      end if;
      for Y in Overlap.Y .. Tui.Geometry.Bottom (Overlap) - 1 loop
         for X in Overlap.X .. Tui.Geometry.Right (Overlap) - 1 loop
            C := B.Cells (IX (B, X), IY (B, Y));
            C.Style := Tui.Style.Patch (C.Style, Style);
            B.Cells (IX (B, X), IY (B, Y)) := C;
         end loop;
      end loop;
   end Set_Style;

   procedure Clear_Area (B : in out Buffer; Area : Tui.Geometry.Rect) is
      Overlap : constant Tui.Geometry.Rect :=
        Tui.Geometry.Intersect (B.Region, Area);
   begin
      if B.Cells = null or else Tui.Geometry.Is_Empty (Overlap) then
         return;
      end if;
      for Y in Overlap.Y .. Tui.Geometry.Bottom (Overlap) - 1 loop
         for X in Overlap.X .. Tui.Geometry.Right (Overlap) - 1 loop
            B.Cells (IX (B, X), IY (B, Y)) := Blank_Cell;
         end loop;
      end loop;
   end Clear_Area;

   procedure Append_Combining
     (B    : in out Buffer;
      X, Y : Tui.Geometry.Coordinate;
      Bytes : String);

   procedure Append_Combining
     (B    : in out Buffer;
      X, Y : Tui.Geometry.Coordinate;
      Bytes : String)
   is
      C   : constant Cell := B.Cells (IX (B, X), IY (B, Y));
      Sym : constant String := Symbol_Strings.To_String (C.Symbol);
   begin
      if C.Skip or else Sym'Length + Bytes'Length > 32 then
         return;
      end if;
      B.Cells (IX (B, X), IY (B, Y)) :=
        (Symbol => Symbol_Strings.To_Bounded_String (Sym & Bytes),
         Style  => C.Style,
         Skip   => False);
   end Append_Combining;

   procedure Put_Span
     (B          : in out Buffer;
      X          : Tui.Geometry.Coordinate;
      Y          : Tui.Geometry.Coordinate;
      Content    : String;
      Style      : Tui.Style.Style;
      Clip       : Tui.Geometry.Rect;
      Max_Cells  : Natural;
      Skip       : in out Natural;
      Last_X     : in out Tui.Geometry.Coordinate;
      Has_Last   : in out Boolean;
      Advance    : out Natural;
      Clipped    : out Boolean);

   procedure Put_Span
     (B          : in out Buffer;
      X          : Tui.Geometry.Coordinate;
      Y          : Tui.Geometry.Coordinate;
      Content    : String;
      Style      : Tui.Style.Style;
      Clip       : Tui.Geometry.Rect;
      Max_Cells  : Natural;
      Skip       : in out Natural;
      Last_X     : in out Tui.Geometry.Coordinate;
      Has_Last   : in out Boolean;
      Advance    : out Natural;
      Clipped    : out Boolean)
   is
      Right   : constant Tui.Geometry.Coordinate :=
        Tui.Geometry.Right (Clip);
      Pos_X   : Tui.Geometry.Coordinate := X;
      Written : Natural := 0;
      I       : Positive;
      Len     : Natural;
      Code    : Natural;
      W       : Natural;
      Rest    : Natural;
   begin
      Advance := 0;
      Clipped := False;
      if Content'Length = 0 then
         return;
      end if;

      I := Content'First;
      while I <= Content'Last loop
         Len := Tui.Unicode.UTF8_Length (Content, I);
         Code := Tui.Unicode.Decode_At (Content, I);
         W := Tui.Unicode.Code_Point_Width (Code);

         if W = 0 then
            if Has_Last then
               Append_Combining
                 (B, Last_X, Y, Content (I .. I + Len - 1));
            end if;
         elsif Skip >= W then
            Skip := Skip - W;
            Has_Last := False;
         elsif Skip > 0 then
            Rest := W - Skip;
            if Pos_X >= Right
              or else Natural (Right - Pos_X) < Rest
            then
               Clipped := True;
               exit;
            end if;
            if Written + Rest > Max_Cells then
               Clipped := True;
               exit;
            end if;
            Pos_X := Pos_X + Tui.Geometry.Coordinate (Rest);
            Written := Written + Rest;
            Skip := 0;
            Has_Last := False;
         else
            if Pos_X >= Right
              or else Natural (Right - Pos_X) < W
            then
               Clipped := True;
               exit;
            end if;
            if Written + W > Max_Cells then
               Clipped := True;
               exit;
            end if;
            Set
              (B, Pos_X, Y,
               (Symbol => Symbol_Strings.To_Bounded_String
                  (Content (I .. I + Len - 1)),
                Style  => Style,
                Skip   => False));
            Last_X := Pos_X;
            Has_Last := True;
            Pos_X := Pos_X + Tui.Geometry.Coordinate (W);
            Written := Written + W;
         end if;

         if Len >= Content'Last - I + 1 then
            exit;
         end if;
         I := I + Len;
      end loop;
      Advance := Written;
   end Put_Span;

   procedure Set_Line_Clipped
     (B          : in out Buffer;
      X, Y       : Tui.Geometry.Coordinate;
      L          : Tui.Text.Line;
      Clip       : Tui.Geometry.Rect;
      Max_Width  : Natural := Natural'Last;
      Skip_Cells : Natural := 0)
   is
      Left   : Tui.Geometry.Coordinate;
      Right  : Tui.Geometry.Coordinate;
      Buf_R  : Tui.Geometry.Coordinate;
      Buf_B  : Tui.Geometry.Coordinate;
      Eff    : Tui.Geometry.Rect;
      Cur_X  : Tui.Geometry.Coordinate;
      Count  : Natural := 0;
      Skip   : Natural;
      Last_X : Tui.Geometry.Coordinate := 0;
      Has_Last : Boolean := False;
      Clipped : Boolean := False;
      N      : Natural;
      Style  : Tui.Style.Style;
   begin
      if B.Cells = null or else Tui.Geometry.Is_Empty (Clip) then
         return;
      end if;

      Buf_R := Tui.Geometry.Right (B.Region);
      Buf_B := Tui.Geometry.Bottom (B.Region);
      if Y < B.Region.Y or else Y >= Buf_B
        or else Y < Clip.Y or else Y >= Tui.Geometry.Bottom (Clip)
      then
         return;
      end if;

      Left := (if Clip.X > B.Region.X then Clip.X else B.Region.X);
      Right :=
        (if Tui.Geometry.Right (Clip) < Buf_R
         then Tui.Geometry.Right (Clip)
         else Buf_R);
      if Right <= Left then
         return;
      end if;

      Eff :=
        (X      => Left,
         Y      => Y,
         Width  => Right - Left,
         Height => 1);
      Cur_X := (if X < Left then Left else X);
      Skip := Skip_Cells
        + (if X < Left then Natural (Left - X) else 0);

      for S of L.Spans loop
         exit when Clipped or else Count >= Max_Width;
         Style := Tui.Style.Patch (L.Style, S.Style);
         Put_Span
           (B, Cur_X, Y,
            Ada.Strings.Unbounded.To_String (S.Content),
            Style, Eff, Max_Width - Count, Skip,
            Last_X, Has_Last, N, Clipped);
         Cur_X := Cur_X + Tui.Geometry.Coordinate (N);
         Count := Count + N;
      end loop;
   end Set_Line_Clipped;

   procedure Set_Span
     (B : in out Buffer;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate;
      S : Tui.Text.Span)
   is
      L : Tui.Text.Line;
   begin
      L.Spans.Append (S);
      Set_Line (B, X, Y, L);
   end Set_Span;

   procedure Set_Line
     (B         : in out Buffer;
      X, Y      : Tui.Geometry.Coordinate;
      L         : Tui.Text.Line;
      Max_Width : Natural := Natural'Last)
   is
   begin
      Set_Line_Clipped
        (B, X, Y, L, B.Region, Max_Width => Max_Width);
   end Set_Line;

   function Diff
     (Previous, Current : Buffer) return Change_Vectors.Vector
   is
      Result : Change_Vectors.Vector;
      W      : constant Natural := Natural (Current.Region.Width);
      H      : constant Natural := Natural (Current.Region.Height);
      Forced : Boolean;
   begin
      if W = 0 or else H = 0 then
         return Result;
      end if;
      for Y in 0 .. H - 1 loop
         Forced := False;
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
                 and then (Forced
                           or else Cur.Symbol /= Old.Symbol
                           or else Cur.Style /= Old.Style)
               then
                  Result.Append
                    (Change'(X => GX, Y => GY, Value => Cur));
               end if;
               Forced := Is_Wide (Old);
            end;
         end loop;
      end loop;
      return Result;
   end Diff;

end Tui.Buffer;
