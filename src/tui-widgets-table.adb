with Tui.Widgets.State;

package body Tui.Widgets.Table is

   package WState renames Tui.Widgets.State;

   use type Tui.Geometry.Coordinate;
   use type Tui.Geometry.Rect;
   use type Tui.Text.Alignment;

   package Rect_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Tui.Geometry.Rect);

   function Add_Sat (A, B : Natural) return Natural is
     (if B > Natural'Last - A then Natural'Last else A + B);

   function Sub_Sat (A, B : Natural) return Natural is
     (if B >= A then 0 else A - B);

   function Mul_Sat (A, B : Natural) return Natural is
     (if A = 0 or else B = 0 then 0
      elsif A > Natural'Last / B then Natural'Last
      else A * B);

   function Empty_Rect return Tui.Geometry.Rect is
     ((X => 0, Y => 0, Width => 0, Height => 0));

   function Intersect
     (A, B : Tui.Geometry.Rect) return Tui.Geometry.Rect;

   function Intersect
     (A, B : Tui.Geometry.Rect) return Tui.Geometry.Rect
   is
   begin
      if Tui.Geometry.Is_Empty (A)
        or else Tui.Geometry.Is_Empty (B)
      then
         return Empty_Rect;
      end if;
      declare
         X1 : constant Tui.Geometry.Coordinate :=
           (if A.X > B.X then A.X else B.X);
         Y1 : constant Tui.Geometry.Coordinate :=
           (if A.Y > B.Y then A.Y else B.Y);
         R1 : constant Tui.Geometry.Coordinate :=
           (if A.X + A.Width < B.X + B.Width
            then A.X + A.Width else B.X + B.Width);
         B1 : constant Tui.Geometry.Coordinate :=
           (if A.Y + A.Height < B.Y + B.Height
            then A.Y + A.Height else B.Y + B.Height);
      begin
         if R1 <= X1 or else B1 <= Y1 then
            return Empty_Rect;
         end if;
         return
           (X      => X1,
            Y      => Y1,
            Width  => R1 - X1,
            Height => B1 - Y1);
      end;
   end Intersect;

   function Height_With_Margin (R : Row) return Natural is
     (Add_Sat (Add_Sat (Natural (R.Height), R.Top_Margin),
               R.Bottom_Margin));

   function Should_Add_Spacing
     (Spacing      : Tui.Widgets.Highlight_Spacing;
      Has_Selected : Boolean) return Boolean
   is
     (case Spacing is
         when Tui.Widgets.Always        => True,
         when Tui.Widgets.When_Selected => Has_Selected,
         when Tui.Widgets.Never         => False);

   function Make_Cell
     (Content     : Tui.Text.Text := Tui.Text.Empty_Text;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell
   is
   begin
      return
        (Content     => Content,
         Style       => Style,
         Column_Span => Column_Span);
   end Make_Cell;

   function Make_Cell
     (Content     : String;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell
   is
   begin
      return Make_Cell (Tui.Text.To_Text (Content), Style, Column_Span);
   end Make_Cell;

   function Make_Cell
     (Content     : Tui.Text.Line;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell
   is
      Txt : Tui.Text.Text;
   begin
      Txt.Lines.Append (Content);
      return Make_Cell (Txt, Style, Column_Span);
   end Make_Cell;

   function Make_Row
     (Cells         : Cell_Vectors.Vector :=
        Cell_Vectors.Empty_Vector;
      Height        : Positive := 1;
      Top_Margin    : Natural := 0;
      Bottom_Margin : Natural := 0;
      Style         : Tui.Style.Style := Tui.Style.Default_Style)
      return Row
   is
   begin
      return
        (Cells         => Cells,
         Height        => Height,
         Top_Margin    => Top_Margin,
         Bottom_Margin => Bottom_Margin,
         Style         => Style);
   end Make_Row;

   function Make
     (Rows                   : Row_Vectors.Vector :=
        Row_Vectors.Empty_Vector;
      Widths                 : Tui.Layout.Constraint_Array :=
        No_Widths;
      Column_Spacing         : Natural := 1;
      Block                  : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style                  : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Header_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Footer_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Row_Highlight_Style    : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Column_Highlight_Style : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Cell_Highlight_Style   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Highlight_Symbol       : String := "";
      Highlight_Spacing      : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Flex_Mode              : Tui.Layout.Flex := Tui.Layout.Start)
      return Table
   is
   begin
      return Result : Table do
         Result.Rows := Rows;
         for C of Widths loop
            Result.Widths.Append (C);
         end loop;
         Result.Column_Spacing := Column_Spacing;
         Result.Block := Block;
         Result.Style := Style;
         Result.Header_Style := Header_Style;
         Result.Footer_Style := Footer_Style;
         Result.Row_Highlight_Style := Row_Highlight_Style;
         Result.Column_Highlight_Style := Column_Highlight_Style;
         Result.Cell_Highlight_Style := Cell_Highlight_Style;
         Result.Highlight_Symbol :=
           Tui.Text.To_Text (Highlight_Symbol);
         Result.Highlight_Spacing := Highlight_Spacing;
         Result.Flex_Mode := Flex_Mode;
      end return;
   end Make;

   function Set_Rows
     (Self : Table; Rows : Row_Vectors.Vector) return Table
   is
      Result : Table := Self;
   begin
      Result.Rows := Rows;
      return Result;
   end Set_Rows;

   function Add_Row (Self : Table; Item : Row) return Table is
      Result : Table := Self;
   begin
      Result.Rows.Append (Item);
      return Result;
   end Add_Row;

   function Set_Header (Self : Table; Header : Row) return Table is
      Result : Table := Self;
   begin
      Result.Header := Header;
      Result.Has_Header := True;
      return Result;
   end Set_Header;

   function Clear_Header (Self : Table) return Table is
      Result : Table := Self;
   begin
      Result.Has_Header := False;
      Result.Header := Make_Row;
      return Result;
   end Clear_Header;

   function Set_Footer (Self : Table; Footer : Row) return Table is
      Result : Table := Self;
   begin
      Result.Footer := Footer;
      Result.Has_Footer := True;
      return Result;
   end Set_Footer;

   function Clear_Footer (Self : Table) return Table is
      Result : Table := Self;
   begin
      Result.Has_Footer := False;
      Result.Footer := Make_Row;
      return Result;
   end Clear_Footer;

   function Set_Block
     (Self : Table; Block : Tui.Widgets.Block.Block) return Table
   is
      Result : Table := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Header_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Header_Style := Style;
      return Result;
   end Set_Header_Style;

   function Set_Footer_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Footer_Style := Style;
      return Result;
   end Set_Footer_Style;

   function Set_Row_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Row_Highlight_Style := Style;
      return Result;
   end Set_Row_Highlight_Style;

   function Set_Column_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Column_Highlight_Style := Style;
      return Result;
   end Set_Column_Highlight_Style;

   function Set_Cell_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table
   is
      Result : Table := Self;
   begin
      Result.Cell_Highlight_Style := Style;
      return Result;
   end Set_Cell_Highlight_Style;

   function Set_Highlight_Symbol
     (Self : Table; Symbol : String) return Table
   is
      Result : Table := Self;
   begin
      Result.Highlight_Symbol := Tui.Text.To_Text (Symbol);
      return Result;
   end Set_Highlight_Symbol;

   function Set_Highlight_Symbol
     (Self : Table; Symbol : Tui.Text.Text) return Table
   is
      Result : Table := Self;
   begin
      Result.Highlight_Symbol := Symbol;
      return Result;
   end Set_Highlight_Symbol;

   function Set_Highlight_Spacing
     (Self    : Table;
      Spacing : Tui.Widgets.Highlight_Spacing) return Table
   is
      Result : Table := Self;
   begin
      Result.Highlight_Spacing := Spacing;
      return Result;
   end Set_Highlight_Spacing;

   function Set_Column_Spacing
     (Self : Table; Spacing : Natural) return Table
   is
      Result : Table := Self;
   begin
      Result.Column_Spacing := Spacing;
      return Result;
   end Set_Column_Spacing;

   function Set_Column_Widths
     (Self   : Table;
      Widths : Tui.Layout.Constraint_Array) return Table
   is
      Result : Table := Self;
   begin
      Result.Widths.Clear;
      for C of Widths loop
         Result.Widths.Append (C);
      end loop;
      return Result;
   end Set_Column_Widths;

   function Set_Flex_Mode
     (Self : Table; Flex_Mode : Tui.Layout.Flex) return Table
   is
      Result : Table := Self;
   begin
      Result.Flex_Mode := Flex_Mode;
      return Result;
   end Set_Flex_Mode;

   function Length (Self : Table) return Natural is
   begin
      return Natural (Self.Rows.Length);
   end Length;

   function Is_Empty (Self : Table) return Boolean is
   begin
      return Self.Rows.Is_Empty;
   end Is_Empty;

   function Column_Count (Self : Table) return Natural is
      Result : Natural := 0;
   begin
      for R of Self.Rows loop
         declare
            N : constant Natural := Natural (R.Cells.Length);
         begin
            if N > Result then
               Result := N;
            end if;
         end;
      end loop;
      if Self.Has_Header then
         declare
            N : constant Natural :=
              Natural (Self.Header.Cells.Length);
         begin
            if N > Result then
               Result := N;
            end if;
         end;
      end if;
      if Self.Has_Footer then
         declare
            N : constant Natural :=
              Natural (Self.Footer.Cells.Length);
         begin
            if N > Result then
               Result := N;
            end if;
         end;
      end if;
      return Result;
   end Column_Count;

   procedure Compute_Columns
     (Self            : Table;
      Content         : Tui.Geometry.Rect;
      Selection_Width : Natural;
      Column_Count    : Natural;
      Cols            : out Rect_Vectors.Vector);

   procedure Compute_Columns
     (Self            : Table;
      Content         : Tui.Geometry.Rect;
      Selection_Width : Natural;
      Column_Count    : Natural;
      Cols            : out Rect_Vectors.Vector)
   is
      Content_W : constant Natural := Natural (Content.Width);
      Sel_Used  : constant Natural :=
        (if Selection_Width > Content_W
         then Content_W else Selection_Width);
      Cols_W    : constant Natural := Content_W - Sel_Used;
      Cols_X    : constant Tui.Geometry.Coordinate :=
        Content.X + Tui.Geometry.Coordinate (Sel_Used);
      Eff_Count : constant Natural :=
        (if Natural (Self.Widths.Length) > 0
         then Natural (Self.Widths.Length)
         else Column_Count);
   begin
      Cols.Clear;
      if Column_Count = 0 or else Eff_Count = 0 then
         return;
      end if;
      if Eff_Count <= Tui.Layout.Max_Constraints then
         declare
            C     : Tui.Layout.Constraint_Array (1 .. Eff_Count);
            Rects : Tui.Layout.Rect_Array (1 .. Eff_Count);
            Area  : constant Tui.Geometry.Rect :=
              (X      => Cols_X,
               Y      => 0,
               Width  => Tui.Geometry.Coordinate (Cols_W),
               Height => 1);
         begin
            for I in 1 .. Eff_Count loop
               if not Self.Widths.Is_Empty then
                  C (I) := Self.Widths (I);
               else
                  C (I) := Tui.Layout.Fill (1);
               end if;
            end loop;
            Rects := Tui.Layout.Split
              (Area        => Area,
               Constraints => C,
               Direction   => Tui.Layout.Horizontal,
               Spacing     => Self.Column_Spacing,
               Flex_Mode   => Self.Flex_Mode);
            for I in 1 .. Eff_Count loop
               Cols.Append
                 (Tui.Geometry.Rect'
                    (X      => Rects (I).X,
                     Y      => 0,
                     Width  => Rects (I).Width,
                     Height => 1));
            end loop;
         end;
      else
         --  More constraints than Tui.Layout supports: fall back to
         --  equal-width columns across the available column area.
         declare
            Gaps   : constant Natural :=
              Mul_Sat (Self.Column_Spacing, Eff_Count - 1);
            Usable : constant Natural := Sub_Sat (Cols_W, Gaps);
            Base   : constant Natural := Usable / Eff_Count;
            Excess : constant Natural := Usable mod Eff_Count;
            Rel    : Natural := 0;
         begin
            for I in 0 .. Eff_Count - 1 loop
               declare
                  W   : constant Natural :=
                    (if I < Excess then Base + 1 else Base);
                  Pos : constant Natural :=
                    (if Rel > Cols_W then Cols_W else Rel);
               begin
                  Cols.Append
                    (Tui.Geometry.Rect'
                       (X      => Cols_X
                                    + Tui.Geometry.Coordinate (Pos),
                        Y      => 0,
                        Width  => Tui.Geometry.Coordinate (W),
                        Height => 1));
                  Rel := Add_Sat
                    (Rel, Add_Sat (W, Self.Column_Spacing));
               end;
            end loop;
         end;
      end if;
   end Compute_Columns;

   procedure Split_Vertical
     (Self         : Table;
      Content      : Tui.Geometry.Rect;
      Header_Area  : out Tui.Geometry.Rect;
      Rows_Area    : out Tui.Geometry.Rect;
      Footer_Area  : out Tui.Geometry.Rect);

   procedure Split_Vertical
     (Self         : Table;
      Content      : Tui.Geometry.Rect;
      Header_Area  : out Tui.Geometry.Rect;
      Rows_Area    : out Tui.Geometry.Rect;
      Footer_Area  : out Tui.Geometry.Rect)
   is
      H            : constant Natural := Natural (Content.Height);
      Header_Top   : constant Natural :=
        (if Self.Has_Header then Self.Header.Top_Margin else 0);
      Header_H     : constant Natural :=
        (if Self.Has_Header then Natural (Self.Header.Height) else 0);
      Header_Bot   : constant Natural :=
        (if Self.Has_Header then Self.Header.Bottom_Margin else 0);
      Footer_Top   : constant Natural :=
        (if Self.Has_Footer then Self.Footer.Top_Margin else 0);
      Footer_H     : constant Natural :=
        (if Self.Has_Footer then Natural (Self.Footer.Height) else 0);
      Footer_Bot   : constant Natural :=
        (if Self.Has_Footer then Self.Footer.Bottom_Margin else 0);
      Header_Total : constant Natural :=
        Add_Sat (Add_Sat (Header_Top, Header_H), Header_Bot);
      Footer_Total : constant Natural :=
        Add_Sat (Add_Sat (Footer_Top, Footer_H), Footer_Bot);
      Header_Take  : constant Natural :=
        (if Header_Total > H then H else Header_Total);
      Remaining    : constant Natural := H - Header_Take;
      Footer_Take  : constant Natural :=
        (if Footer_Total > Remaining then Remaining else Footer_Total);
      Rows_Top     : constant Natural := Header_Take;
      Rows_H       : constant Natural := Remaining - Footer_Take;
      Header_Top_Used : Natural := 0;
      Header_Used     : Natural := 0;
      Footer_Top_Used : Natural := 0;
      Footer_Used     : Natural := 0;
      Footer_Start    : Natural := 0;
   begin
      Header_Area := Empty_Rect;
      Footer_Area := Empty_Rect;
      Rows_Area :=
        (X      => Content.X,
         Y      => Content.Y + Tui.Geometry.Coordinate (Rows_Top),
         Width  => Content.Width,
         Height => Tui.Geometry.Coordinate (Rows_H));

      if Self.Has_Header then
         Header_Top_Used :=
           (if Header_Top > Header_Take then Header_Take else Header_Top);
         Header_Used :=
           (if Header_H > Header_Take - Header_Top_Used
            then Header_Take - Header_Top_Used else Header_H);
         Header_Area :=
           (X      => Content.X,
            Y      => Content.Y
                        + Tui.Geometry.Coordinate (Header_Top_Used),
            Width  => Content.Width,
            Height => Tui.Geometry.Coordinate (Header_Used));
      end if;

      if Self.Has_Footer then
         Footer_Start := H - Footer_Take;
         Footer_Top_Used :=
           (if Footer_Top > Footer_Take then Footer_Take else Footer_Top);
         Footer_Used :=
           (if Footer_H > Footer_Take - Footer_Top_Used
            then Footer_Take - Footer_Top_Used else Footer_H);
         Footer_Area :=
           (X      => Content.X,
            Y      => Content.Y
                        + Tui.Geometry.Coordinate
                            (Footer_Start + Footer_Top_Used),
            Width  => Content.Width,
            Height => Tui.Geometry.Coordinate (Footer_Used));
      end if;
   end Split_Vertical;

   procedure Render_Text_Block
     (B     : in out Tui.Buffer.Buffer;
      T     : Tui.Text.Text;
      Area  : Tui.Geometry.Rect;
      Clip  : Tui.Geometry.Rect;
      Under : Tui.Style.Style);

   procedure Render_Text_Block
     (B     : in out Tui.Buffer.Buffer;
      T     : Tui.Text.Text;
      Area  : Tui.Geometry.Rect;
      Clip  : Tui.Geometry.Rect;
      Under : Tui.Style.Style)
   is
      A      : constant Tui.Geometry.Rect := Intersect (Area, Clip);
      H      : constant Natural := Natural (A.Height);
      W      : constant Natural := Natural (A.Width);
      Row_No : Natural := 0;
      Under_Text : constant Tui.Style.Style :=
        Tui.Style.Patch (Under, T.Style);
   begin
      if Tui.Geometry.Is_Empty (A) then
         return;
      end if;
      Tui.Buffer.Set_Style (B, A, T.Style);
      if T.Lines.Is_Empty then
         return;
      end if;
      for L of T.Lines loop
         exit when Row_No >= H;
         declare
            Row_Y  : constant Tui.Geometry.Coordinate :=
              A.Y + Tui.Geometry.Coordinate (Row_No);
            Line_W : constant Natural := Tui.Text.Width (L);
         begin
            if Line_W > 0 then
               declare
                  Row_Rect : constant Tui.Geometry.Rect :=
                    (X      => A.X,
                     Y      => Row_Y,
                     Width  => A.Width,
                     Height => 1);
                  Align : constant Tui.Text.Alignment :=
                    (if L.Align /= Tui.Text.Left
                     then L.Align else T.Align);
                  Render_Line : Tui.Text.Line := L;
               begin
                  Tui.Buffer.Set_Style (B, Row_Rect, L.Style);
                  Render_Line.Style :=
                    Tui.Style.Patch (Under_Text, L.Style);
                  if Line_W <= W then
                     declare
                        Indent : Natural := 0;
                     begin
                        case Align is
                           when Tui.Text.Left =>
                              Indent := 0;
                           when Tui.Text.Center =>
                              Indent := (W - Line_W) / 2;
                           when Tui.Text.Right =>
                              Indent := W - Line_W;
                        end case;
                        Tui.Buffer.Set_Line_Clipped
                          (B,
                           A.X + Tui.Geometry.Coordinate (Indent),
                           Row_Y,
                           Render_Line,
                           Clip      => A,
                           Max_Width => W - Indent);
                     end;
                  else
                     declare
                        Skip_W : Natural := 0;
                     begin
                        case Align is
                           when Tui.Text.Left =>
                              Skip_W := 0;
                           when Tui.Text.Center =>
                              Skip_W := (Line_W - W) / 2;
                           when Tui.Text.Right =>
                              Skip_W := Line_W - W;
                        end case;
                        Tui.Buffer.Set_Line_Clipped
                          (B,
                           A.X,
                           Row_Y,
                           Render_Line,
                           Clip       => A,
                           Max_Width  => W,
                           Skip_Cells => Skip_W);
                     end;
                  end if;
               end;
            end if;
         end;
         Row_No := Row_No + 1;
      end loop;
   end Render_Text_Block;

   procedure Render_Row_Cells
     (Self         : Table;
      B            : in out Tui.Buffer.Buffer;
      Cols         : Rect_Vectors.Vector;
      R            : Row;
      Row_Area     : Tui.Geometry.Rect;
      Clip         : Tui.Geometry.Rect;
      Under_Row    : Tui.Style.Style);

   procedure Render_Row_Cells
     (Self         : Table;
      B            : in out Tui.Buffer.Buffer;
      Cols         : Rect_Vectors.Vector;
      R            : Row;
      Row_Area     : Tui.Geometry.Rect;
      Clip         : Tui.Geometry.Rect;
      Under_Row    : Tui.Style.Style)
   is
      Col_Index : Natural := 0;
      Col_Count : constant Natural := Natural (Cols.Length);
      Clip_Right : constant Natural :=
        Natural (Clip.X) + Natural (Clip.Width);
   begin
      if Tui.Geometry.Is_Empty (Row_Area)
        or else Col_Count = 0
        or else Tui.Geometry.Is_Empty (Clip)
      then
         return;
      end if;
      for C of R.Cells loop
         if C.Column_Span = 0 then
            null;
         elsif Col_Index >= Col_Count then
            exit;
         else
            declare
               Remaining : constant Natural := Col_Count - Col_Index;
               Take      : constant Natural :=
                 (if C.Column_Span > Remaining
                  then Remaining else C.Column_Span);
               First_X   : constant Tui.Geometry.Coordinate :=
                 Cols (Col_Index + 1).X;
               Rect_W    : Natural := 0;
            begin
               for K in 0 .. Take - 1 loop
                  if K > 0 then
                     Rect_W := Add_Sat (Rect_W, Self.Column_Spacing);
                  end if;
                  Rect_W := Add_Sat
                    (Rect_W,
                     Natural (Cols (Col_Index + K + 1).Width));
               end loop;
               Col_Index := Col_Index + Take;
               declare
                  Abs_X : constant Natural := Natural (First_X);
                  Fit_W : constant Natural :=
                    (if Abs_X >= Clip_Right then 0
                     else Clip_Right - Abs_X);
                  Cell_W : constant Natural :=
                    (if Rect_W > Fit_W then Fit_W else Rect_W);
               begin
                  if Cell_W > 0 then
                     declare
                        Cell_Rect : constant Tui.Geometry.Rect :=
                          (X      => First_X,
                           Y      => Row_Area.Y,
                           Width  =>
                             Tui.Geometry.Coordinate (Cell_W),
                           Height => Row_Area.Height);
                        Under_Cell : constant Tui.Style.Style :=
                          Tui.Style.Patch (Under_Row, C.Style);
                     begin
                        Tui.Buffer.Set_Style
                          (B, Cell_Rect, C.Style);
                        Render_Text_Block
                          (B,
                           C.Content,
                           Cell_Rect,
                           Clip,
                           Under_Cell);
                     end;
                  end if;
               end;
            end;
         end if;
      end loop;
   end Render_Row_Cells;

   procedure Render_Static_Row
     (Self : Table;
      B    : in out Tui.Buffer.Buffer;
      R    : Row;
      Area : Tui.Geometry.Rect;
      Cols : Rect_Vectors.Vector;
      Clip : Tui.Geometry.Rect;
      Base : Tui.Style.Style);

   procedure Render_Static_Row
     (Self : Table;
      B    : in out Tui.Buffer.Buffer;
      R    : Row;
      Area : Tui.Geometry.Rect;
      Cols : Rect_Vectors.Vector;
      Clip : Tui.Geometry.Rect;
      Base : Tui.Style.Style)
   is
      A : constant Tui.Geometry.Rect := Intersect (Area, Clip);
   begin
      if Tui.Geometry.Is_Empty (A) then
         return;
      end if;
      Tui.Buffer.Set_Style (B, A, R.Style);
      Render_Row_Cells
        (Self,
         B,
         Cols,
         R,
         A,
         Clip,
         Tui.Style.Patch (Base, R.Style));
   end Render_Static_Row;

   procedure Visible_Rows
     (Self     : Table;
      State    : WState.Table_State;
      Area_H   : Natural;
      First    : out Natural;
      Last     : out Natural);

   procedure Visible_Rows
     (Self     : Table;
      State    : WState.Table_State;
      Area_H   : Natural;
      First    : out Natural;
      Last     : out Natural)
   is
      Count    : constant Natural := Natural (Self.Rows.Length);
      Last_Row : constant Natural := Count - 1;
      Offset   : constant Natural := WState.Offset (State);
      Has_Sel  : constant Boolean :=
        WState.Has_Row_Selection (State);
      Sel      : Natural := 0;
      Start    : Natural :=
        (if Offset < Count then Offset else Last_Row);
      End_Index : Natural := Start;
      Height   : Natural := 0;
   begin
      if Has_Sel then
         Sel := WState.Selected_Row (State);
         if Sel >= Count then
            Sel := Last_Row;
         end if;
         if Sel < Start then
            Start := Sel;
         end if;
      end if;
      End_Index := Start;
      Height := 0;

      declare
         I : Natural := Start;
      begin
         while I < Count loop
            declare
               R : constant Row := Self.Rows (I + 1);
            begin
               exit when
                 Add_Sat (Height, Natural (R.Height)) > Area_H;
               Height := Add_Sat (Height, Height_With_Margin (R));
               End_Index := I + 1;
               I := I + 1;
            end;
         end loop;
      end;

      if Has_Sel then
         while Sel >= End_Index loop
            exit when End_Index >= Count;
            Height := Add_Sat
              (Height,
               Height_With_Margin (Self.Rows (End_Index + 1)));
            End_Index := End_Index + 1;
            while Height > Area_H loop
               exit when Start >= End_Index;
               Height := Sub_Sat
                 (Height,
                  Height_With_Margin (Self.Rows (Start + 1)));
               Start := Start + 1;
            end loop;
            if Height > Area_H then
               Height := 0;
            end if;
         end loop;
      end if;

      if Height < Area_H and then End_Index < Count then
         End_Index := End_Index + 1;
      end if;

      --  Robustness clamp: a selected row taller than the rows area is
      --  clipped to the viewport rather than leaving the range empty.
      if Start >= Count then
         Start := Last_Row;
      end if;
      if End_Index <= Start then
         End_Index := Start + 1;
      elsif End_Index > Count then
         End_Index := Count;
      end if;

      First := Start;
      Last := End_Index;
   end Visible_Rows;

   procedure Render_With_State
     (Self : Table;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer;
      S    : in out WState.Table_State);

   procedure Render_With_State
     (Self : Table;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer;
      S    : in out WState.Table_State)
   is
      Base   : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Content : Tui.Geometry.Rect;
      Header_Area : Tui.Geometry.Rect;
      Rows_Area   : Tui.Geometry.Rect;
      Footer_Area : Tui.Geometry.Rect;
      Row_Count   : constant Natural :=
        Natural (Self.Rows.Length);
      Col_Count   : Natural;
      Sel_Width   : Natural := 0;
      Cols        : Rect_Vectors.Vector;
   begin
      if Tui.Widgets.Block.Has_Border (Self.Block) then
         Tui.Widgets.Draw (Self.Block, Area, B);
      end if;

      if Tui.Geometry.Is_Empty (Area) then
         return;
      end if;

      Content := Tui.Widgets.Block.Inner (Self.Block, Area);
      Tui.Buffer.Clear_Area (B, Content);
      Tui.Buffer.Set_Style (B, Content, Base);

      if Tui.Geometry.Is_Empty (Content) then
         return;
      end if;

      if Row_Count = 0 then
         WState.Clear_Row_Selection (S);
      elsif WState.Has_Row_Selection (S)
        and then WState.Selected_Row (S) >= Row_Count
      then
         WState.Select_Row (S, Row_Count - 1);
      end if;

      Col_Count := Column_Count (Self);
      if Col_Count = 0 then
         WState.Clear_Column_Selection (S);
      elsif WState.Has_Column_Selection (S)
        and then WState.Selected_Column (S) >= Col_Count
      then
         WState.Select_Column (S, Col_Count - 1);
      end if;

      if Should_Add_Spacing
        (Self.Highlight_Spacing,
         WState.Has_Row_Selection (S))
      then
         Sel_Width := Tui.Text.Width (Self.Highlight_Symbol);
      end if;

      Compute_Columns
        (Self, Content, Sel_Width, Col_Count, Cols);
      Split_Vertical
        (Self, Content, Header_Area, Rows_Area, Footer_Area);

      if Self.Has_Header then
         Tui.Buffer.Set_Style
           (B, Header_Area, Self.Header_Style);
         Render_Static_Row
           (Self,
            B,
            Self.Header,
            Header_Area,
            Cols,
            Content,
            Tui.Style.Patch (Base, Self.Header_Style));
      end if;

      if Row_Count > 0 and then not Tui.Geometry.Is_Empty (Rows_Area)
      then
         declare
            Area_H    : constant Natural :=
              Natural (Rows_Area.Height);
            First     : Natural := 0;
            Last      : Natural := 0;
            Y_Offset  : Natural := 0;
            Has_Row_Area : Boolean := False;
            Row_Area_Saved : Tui.Geometry.Rect := Empty_Rect;
         begin
            Visible_Rows (Self, S, Area_H, First, Last);
            WState.Set_Offset (S, First);

            for I in First .. Last - 1 loop
               declare
                  R : constant Row := Self.Rows (I + 1);
                  Y_Rel : constant Natural :=
                    Add_Sat (Y_Offset, R.Top_Margin);
                  Is_Selected : constant Boolean :=
                    WState.Has_Row_Selection (S)
                    and then WState.Selected_Row (S) = I;
               begin
                  if Y_Rel < Area_H then
                     declare
                        H_Used : constant Natural :=
                          (if Natural (R.Height) > Area_H - Y_Rel
                           then Area_H - Y_Rel
                           else Natural (R.Height));
                     begin
                        if H_Used > 0 then
                           declare
                              Row_Rect : constant Tui.Geometry.Rect :=
                                (X      => Rows_Area.X,
                                 Y      => Rows_Area.Y
                                           + Tui.Geometry.Coordinate
                                               (Y_Rel),
                                 Width  => Rows_Area.Width,
                                 Height =>
                                   Tui.Geometry.Coordinate (H_Used));
                              Under_Row : constant Tui.Style.Style :=
                                Tui.Style.Patch (Base, R.Style);
                           begin
                              Tui.Buffer.Set_Style
                                (B, Row_Rect, R.Style);
                              if Sel_Width > 0 and then Is_Selected then
                                 declare
                                    Sel_Rect : constant
                                      Tui.Geometry.Rect :=
                                      Intersect
                                        (Rows_Area,
                                         (X      => Content.X,
                                          Y      => Row_Rect.Y,
                                          Width  => Tui.Geometry.
                                            Coordinate
                                              (if Sel_Width
                                                 > Natural
                                                     (Content.Width)
                                               then Natural
                                                 (Content.Width)
                                               else Sel_Width),
                                          Height => Row_Rect.Height));
                                 begin
                                    Tui.Buffer.Set_Style
                                      (B, Sel_Rect, R.Style);
                                    Render_Text_Block
                                      (B,
                                       Self.Highlight_Symbol,
                                       Sel_Rect,
                                       Content,
                                       Under_Row);
                                 end;
                              end if;
                              Render_Row_Cells
                                (Self,
                                 B,
                                 Cols,
                                 R,
                                 Row_Rect,
                                 Content,
                                 Under_Row);
                              if Is_Selected then
                                 Has_Row_Area := True;
                                 Row_Area_Saved := Row_Rect;
                              end if;
                           end;
                        end if;
                     end;
                  end if;
                  Y_Offset :=
                    Add_Sat (Y_Offset, Height_With_Margin (R));
               end;
            end loop;

            declare
               Has_Col_Area : Boolean := False;
               Col_Area : Tui.Geometry.Rect := Empty_Rect;
               Sel_Col : Natural := 0;
            begin
               if WState.Has_Column_Selection (S)
                 and then WState.Selected_Column (S)
                   < Natural (Cols.Length)
               then
                  Sel_Col := WState.Selected_Column (S);
                  declare
                     Col : constant Tui.Geometry.Rect :=
                       Cols (Sel_Col + 1);
                     Col_Abs_X : constant Natural :=
                       Natural (Col.X);
                     Content_Right : constant Natural :=
                       Natural (Content.X) + Natural (Content.Width);
                     Fit_W : constant Natural :=
                       (if Col_Abs_X >= Content_Right then 0
                        else Content_Right - Col_Abs_X);
                     W : constant Natural :=
                       (if Natural (Col.Width) > Fit_W
                        then Fit_W else Natural (Col.Width));
                  begin
                     if W > 0 then
                        Col_Area :=
                          (X      => Tui.Geometry.Coordinate (Col_Abs_X),
                           Y      => Rows_Area.Y,
                           Width  => Tui.Geometry.Coordinate (W),
                           Height => Rows_Area.Height);
                        Col_Area := Intersect (Col_Area, Content);
                        Has_Col_Area := not Tui.Geometry.Is_Empty
                          (Col_Area);
                     end if;
                  end;
               end if;

               if Has_Row_Area and then Has_Col_Area then
                  Tui.Buffer.Set_Style
                    (B, Row_Area_Saved,
                     Self.Row_Highlight_Style);
                  Tui.Buffer.Set_Style
                    (B, Col_Area, Self.Column_Highlight_Style);
                  Tui.Buffer.Set_Style
                    (B,
                     Intersect (Row_Area_Saved, Col_Area),
                     Self.Cell_Highlight_Style);
               elsif Has_Row_Area then
                  Tui.Buffer.Set_Style
                    (B, Row_Area_Saved,
                     Self.Row_Highlight_Style);
               elsif Has_Col_Area then
                  Tui.Buffer.Set_Style
                    (B, Col_Area, Self.Column_Highlight_Style);
               end if;
            end;
         end;
      end if;

      if Self.Has_Footer then
         Tui.Buffer.Set_Style
           (B, Footer_Area, Self.Footer_Style);
         Render_Static_Row
           (Self,
            B,
            Self.Footer,
            Footer_Area,
            Cols,
            Content,
            Tui.Style.Patch (Base, Self.Footer_Style));
      end if;
   end Render_With_State;

   overriding procedure Render
     (Self : Table;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      S : WState.Table_State;
   begin
      Render_With_State (Self, Area, B, S);
   end Render;

   overriding procedure Render
     (Self  : Table;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class)
   is
   begin
      if State not in WState.Table_State then
         raise Constraint_Error
           with "Table.Render requires a "
             & "Tui.Widgets.State.Table_State";
      end if;
      Render_With_State (Self, Area, B, WState.Table_State (State));
   end Render;

end Tui.Widgets.Table;
