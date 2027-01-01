with Tui.Symbols;

package body Tui.Widgets.Block is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;

   function Border_Set_For
     (Kind : Border_Kind) return Tui.Symbols.Border_Set;

   function Glyph_Cell
     (G     : Tui.Symbols.Glyph;
      Style : Tui.Style.Style) return Tui.Buffer.Cell;

   procedure Put_Cell
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      G     : Tui.Symbols.Glyph;
      Style : Tui.Style.Style);

   function Cell_Count (S : String) return Natural;

   procedure Draw_Title
     (B          : in out Tui.Buffer.Buffer;
      Area_Left  : Tui.Geometry.Coordinate;
      Span_Width : Natural;
      Row        : Tui.Geometry.Coordinate;
      Title      : String;
      Align      : Tui.Text.Alignment;
      Style      : Tui.Style.Style);

   function Make
     (Kind         : Border_Kind := Plain;
      Sides        : Borders := All_Borders;
      Padding      : Tui.Geometry.Margin := (others => 0);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Top_Title    : String := "";
      Bottom_Title : String := "";
      Title_Align  : Tui.Text.Alignment := Tui.Text.Left) return Block
   is
   begin
      return Result : Block do
         Result.Kind := Kind;
         Result.Sides := Sides;
         Result.Padding := Padding;
         Result.Style := Style;
         Result.Border_Style := Border_Style;
         Result.Title_Style := Title_Style;
         Result.Top_Title := To_Unbounded_String (Top_Title);
         Result.Bottom_Title := To_Unbounded_String (Bottom_Title);
         Result.Title_Align := Title_Align;
      end return;
   end Make;

   function Set_Kind (Self : Block; Kind : Border_Kind) return Block is
      Result : Block := Self;
   begin
      Result.Kind := Kind;
      return Result;
   end Set_Kind;

   function Set_Borders (Self : Block; Sides : Borders) return Block is
      Result : Block := Self;
   begin
      Result.Sides := Sides;
      return Result;
   end Set_Borders;

   function Set_Padding
     (Self : Block; Padding : Tui.Geometry.Margin) return Block
   is
      Result : Block := Self;
   begin
      Result.Padding := Padding;
      return Result;
   end Set_Padding;

   function Set_Style (Self : Block; Style : Tui.Style.Style) return Block is
      Result : Block := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Border_Style
     (Self : Block; Style : Tui.Style.Style) return Block
   is
      Result : Block := Self;
   begin
      Result.Border_Style := Style;
      return Result;
   end Set_Border_Style;

   function Set_Title_Style
     (Self : Block; Style : Tui.Style.Style) return Block
   is
      Result : Block := Self;
   begin
      Result.Title_Style := Style;
      return Result;
   end Set_Title_Style;

   function Set_Top_Title (Self : Block; Title : String) return Block is
      Result : Block := Self;
   begin
      Result.Top_Title := To_Unbounded_String (Title);
      return Result;
   end Set_Top_Title;

   function Set_Bottom_Title (Self : Block; Title : String) return Block is
      Result : Block := Self;
   begin
      Result.Bottom_Title := To_Unbounded_String (Title);
      return Result;
   end Set_Bottom_Title;

   function Set_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block
   is
      Result : Block := Self;
   begin
      Result.Title_Align := Align;
      return Result;
   end Set_Title_Align;

   function Has_Border (Self : Block) return Boolean is
   begin
      return Self.Kind /= None;
   end Has_Border;

   function Style (Self : Block) return Tui.Style.Style is
   begin
      return Self.Style;
   end Style;

   function Inner
     (Self : Block;
      Area : Tui.Geometry.Rect) return Tui.Geometry.Rect
   is
      Has_Border : constant Boolean := Self.Kind /= None;
      Top        : constant Natural :=
        (if Has_Border and then Self.Sides.Top then 1 else 0);
      Bottom     : constant Natural :=
        (if Has_Border and then Self.Sides.Bottom then 1 else 0);
      Left       : constant Natural :=
        (if Has_Border and then Self.Sides.Left then 1 else 0);
      Right      : constant Natural :=
        (if Has_Border and then Self.Sides.Right then 1 else 0);
      Shrink_H   : constant Natural :=
        Left + Right + 2 * Self.Padding.Horizontal;
      Shrink_V   : constant Natural :=
        Top + Bottom + 2 * Self.Padding.Vertical;
      W          : constant Natural := Natural (Area.Width);
      H          : constant Natural := Natural (Area.Height);
      New_W      : constant Natural :=
        (if Shrink_H >= W then 0 else W - Shrink_H);
      New_H      : constant Natural :=
        (if Shrink_V >= H then 0 else H - Shrink_V);
   begin
      return
        (X      => Area.X + Tui.Geometry.Coordinate
                      (Left + Self.Padding.Horizontal),
         Y      => Area.Y + Tui.Geometry.Coordinate
                      (Top + Self.Padding.Vertical),
         Width  => Tui.Geometry.Coordinate (New_W),
         Height => Tui.Geometry.Coordinate (New_H));
   end Inner;

   function Border_Set_For
     (Kind : Border_Kind) return Tui.Symbols.Border_Set
   is
   begin
      case Kind is
         when Plain | None =>
            return Tui.Symbols.Border_Plain;
         when Rounded =>
            return Tui.Symbols.Border_Rounded;
         when Double =>
            return Tui.Symbols.Border_Double;
         when Thick =>
            return Tui.Symbols.Border_Thick;
      end case;
   end Border_Set_For;

   function Glyph_Cell
     (G     : Tui.Symbols.Glyph;
      Style : Tui.Style.Style) return Tui.Buffer.Cell
   is
     ((Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String
         (Tui.Symbols.Img (G)),
       Style  => Style,
       Skip   => False));

   procedure Put_Cell
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      G     : Tui.Symbols.Glyph;
      Style : Tui.Style.Style)
   is
   begin
      if Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y) then
         Tui.Buffer.Set (B, X, Y, Glyph_Cell (G, Style));
      end if;
   end Put_Cell;

   --  Counts UTF-8 code points, one cell each (matches Set_Span).
   function Cell_Count (S : String) return Natural is
      Count : Natural := 0;
   begin
      for Ch of S loop
         if Character'Pos (Ch) / 64 /= 2 then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Cell_Count;

   procedure Draw_Title
     (B          : in out Tui.Buffer.Buffer;
      Area_Left  : Tui.Geometry.Coordinate;
      Span_Width : Natural;
      Row        : Tui.Geometry.Coordinate;
      Title      : String;
      Align      : Tui.Text.Alignment;
      Style      : Tui.Style.Style)
   is
      Width  : constant Natural := Cell_Count (Title);
      Offset : Natural := 0;
      Start_X : Tui.Geometry.Coordinate;
      Max_W   : Natural := Span_Width;
      Buf     : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
   begin
      if Width = 0 or else Span_Width = 0
        or else Row < Buf.Y
        or else Row >= Tui.Geometry.Bottom (Buf)
      then
         return;
      end if;
      if Width < Span_Width then
         case Align is
            when Tui.Text.Left =>
               Offset := 0;
            when Tui.Text.Center =>
               Offset := (Span_Width - Width) / 2;
            when Tui.Text.Right =>
               Offset := Span_Width - Width;
         end case;
      end if;
      Start_X := Area_Left + Tui.Geometry.Coordinate (Offset);
      if Start_X < Buf.X then
         declare
            Clip : constant Natural := Natural (Buf.X - Start_X);
         begin
            if Clip >= Max_W then
               return;
            end if;
            Max_W := Max_W - Clip;
            Start_X := Buf.X;
         end;
      end if;
      Tui.Buffer.Set_Line
        (B, Start_X, Row,
         Tui.Text.To_Line (Title, Style => Style, Align => Align),
         Max_Width => Max_W);
   end Draw_Title;

   overriding procedure Render
     (Self : Block;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Set        : Tui.Symbols.Border_Set;
      X0, Y0     : Tui.Geometry.Coordinate;
      X1, Y1     : Tui.Geometry.Coordinate;
      Left_Inset : Natural;
      Right_Inset : Natural;
      W          : Natural;
      Span_W     : Natural;
      Area_Left  : Tui.Geometry.Coordinate;
   begin
      Tui.Buffer.Set_Style (B, Area, Self.Style);
      if Self.Kind = None or else Tui.Geometry.Is_Empty (Area) then
         return;
      end if;

      Set := Border_Set_For (Self.Kind);
      X0 := Area.X;
      Y0 := Area.Y;
      X1 := Tui.Geometry.Right (Area) - 1;
      Y1 := Tui.Geometry.Bottom (Area) - 1;

      if Self.Sides.Top then
         for X in X0 .. X1 loop
            Put_Cell (B, X, Y0, Set.Horizontal, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Bottom then
         for X in X0 .. X1 loop
            Put_Cell (B, X, Y1, Set.Horizontal, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Left then
         for Y in Y0 .. Y1 loop
            Put_Cell (B, X0, Y, Set.Vertical, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Right then
         for Y in Y0 .. Y1 loop
            Put_Cell (B, X1, Y, Set.Vertical, Self.Border_Style);
         end loop;
      end if;

      if Self.Sides.Top and then Self.Sides.Left then
         Put_Cell (B, X0, Y0, Set.Top_Left, Self.Border_Style);
      end if;
      if Self.Sides.Top and then Self.Sides.Right then
         Put_Cell (B, X1, Y0, Set.Top_Right, Self.Border_Style);
      end if;
      if Self.Sides.Bottom and then Self.Sides.Left then
         Put_Cell (B, X0, Y1, Set.Bottom_Left, Self.Border_Style);
      end if;
      if Self.Sides.Bottom and then Self.Sides.Right then
         Put_Cell (B, X1, Y1, Set.Bottom_Right, Self.Border_Style);
      end if;

      Left_Inset := (if Self.Sides.Left then 1 else 0);
      Right_Inset := (if Self.Sides.Right then 1 else 0);
      W := Natural (Area.Width);
      Span_W :=
        (if W > Left_Inset + Right_Inset
         then W - Left_Inset - Right_Inset
         else 0);
      Area_Left := X0 + Tui.Geometry.Coordinate (Left_Inset);

      if Self.Sides.Top and then Length (Self.Top_Title) > 0 then
         Draw_Title
           (B, Area_Left, Span_W, Y0, To_String (Self.Top_Title),
            Self.Title_Align, Self.Title_Style);
      end if;
      if Self.Sides.Bottom and then Length (Self.Bottom_Title) > 0 then
         Draw_Title
           (B, Area_Left, Span_W, Y1, To_String (Self.Bottom_Title),
            Self.Title_Align, Self.Title_Style);
      end if;
   end Render;

end Tui.Widgets.Block;
