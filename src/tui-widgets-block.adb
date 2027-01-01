package body Tui.Widgets.Block is

   use type Tui.Geometry.Coordinate;
   use type Tui.Text.Alignment;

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

   procedure Draw_Title
     (B          : in out Tui.Buffer.Buffer;
      Area_Left  : Tui.Geometry.Coordinate;
      Span_Width : Natural;
      Row        : Tui.Geometry.Coordinate;
      Title      : Tui.Text.Line;
      Align      : Tui.Text.Alignment;
      Style      : Tui.Style.Style);

   function Make
     (Kind               : Border_Kind := Plain;
      Sides              : Borders := All_Borders;
      Padding            : Tui.Geometry.Margin := (others => 0);
      Style              : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Top_Title          : String := "";
      Bottom_Title       : String := "";
      Title_Align        : Tui.Text.Alignment := Tui.Text.Left;
      Border_Set         : Tui.Symbols.Border_Set :=
        Tui.Symbols.Border_Plain;
      Top_Title_Align    : Tui.Text.Alignment := Tui.Text.Left;
      Bottom_Title_Align : Tui.Text.Alignment := Tui.Text.Left) return Block
   is
   begin
      return Result : Block do
         Result.Kind := Kind;
         Result.Sides := Sides;
         Result.Padding := Padding;
         Result.Style := Style;
         Result.Border_Style := Border_Style;
         Result.Title_Style := Title_Style;
         Result.Border_Set := Border_Set;
         Result.Top_Title := Tui.Text.To_Line (Top_Title);
         Result.Bottom_Title := Tui.Text.To_Line (Bottom_Title);
         Result.Top_Title_Align :=
           (if Top_Title_Align /= Tui.Text.Left
            then Top_Title_Align
            else Title_Align);
         Result.Bottom_Title_Align :=
           (if Bottom_Title_Align /= Tui.Text.Left
            then Bottom_Title_Align
            else Title_Align);
      end return;
   end Make;

   function Set_Kind (Self : Block; Kind : Border_Kind) return Block is
      Result : Block := Self;
   begin
      Result.Kind := Kind;
      return Result;
   end Set_Kind;

   function Set_Border_Set
     (Self : Block; Set : Tui.Symbols.Border_Set) return Block
   is
      Result : Block := Self;
   begin
      Result.Border_Set := Set;
      Result.Kind := Custom;
      return Result;
   end Set_Border_Set;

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
      Result.Top_Title := Tui.Text.To_Line (Title);
      return Result;
   end Set_Top_Title;

   function Set_Top_Title
     (Self : Block; Title : Tui.Text.Line) return Block
   is
      Result : Block := Self;
   begin
      Result.Top_Title := Title;
      return Result;
   end Set_Top_Title;

   function Set_Bottom_Title (Self : Block; Title : String) return Block is
      Result : Block := Self;
   begin
      Result.Bottom_Title := Tui.Text.To_Line (Title);
      return Result;
   end Set_Bottom_Title;

   function Set_Bottom_Title
     (Self : Block; Title : Tui.Text.Line) return Block
   is
      Result : Block := Self;
   begin
      Result.Bottom_Title := Title;
      return Result;
   end Set_Bottom_Title;

   function Set_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block
   is
      Result : Block := Self;
   begin
      Result.Top_Title_Align := Align;
      Result.Bottom_Title_Align := Align;
      return Result;
   end Set_Title_Align;

   function Set_Top_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block
   is
      Result : Block := Self;
   begin
      Result.Top_Title_Align := Align;
      return Result;
   end Set_Top_Title_Align;

   function Set_Bottom_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block
   is
      Result : Block := Self;
   begin
      Result.Bottom_Title_Align := Align;
      return Result;
   end Set_Bottom_Title_Align;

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
         when None | Plain | Custom =>
            return Tui.Symbols.Border_Plain;
         when Rounded =>
            return Tui.Symbols.Border_Rounded;
         when Double =>
            return Tui.Symbols.Border_Double;
         when Thick =>
            return Tui.Symbols.Border_Thick;
         when Light_Double_Dashed =>
            return Tui.Symbols.Border_Light_Double_Dashed;
         when Heavy_Double_Dashed =>
            return Tui.Symbols.Border_Heavy_Double_Dashed;
         when Light_Triple_Dashed =>
            return Tui.Symbols.Border_Light_Triple_Dashed;
         when Heavy_Triple_Dashed =>
            return Tui.Symbols.Border_Heavy_Triple_Dashed;
         when Light_Quadruple_Dashed =>
            return Tui.Symbols.Border_Light_Quadruple_Dashed;
         when Heavy_Quadruple_Dashed =>
            return Tui.Symbols.Border_Heavy_Quadruple_Dashed;
         when Quadrant_Inside =>
            return Tui.Symbols.Border_Quadrant_Inside;
         when Quadrant_Outside =>
            return Tui.Symbols.Border_Quadrant_Outside;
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

   procedure Draw_Title
     (B          : in out Tui.Buffer.Buffer;
      Area_Left  : Tui.Geometry.Coordinate;
      Span_Width : Natural;
      Row        : Tui.Geometry.Coordinate;
      Title      : Tui.Text.Line;
      Align      : Tui.Text.Alignment;
      Style      : Tui.Style.Style)
   is
      Width    : constant Natural := Tui.Text.Width (Title);
      Offset   : Natural := 0;
      Start_X  : Tui.Geometry.Coordinate;
      Line     : Tui.Text.Line := Title;
      Clip     : Tui.Geometry.Rect;
      Buf      : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
   begin
      if Width = 0 or else Span_Width = 0 then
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
      Clip :=
        (X      => Area_Left,
         Y      => Row,
         Width  => Tui.Geometry.Coordinate (Span_Width),
         Height => 1);
      --  Title_Style is the base; line and span styles patch over it.
      Line.Style := Tui.Style.Patch (Style, Title.Style);
      if Row < Buf.Y or else Row >= Tui.Geometry.Bottom (Buf) then
         return;
      end if;
      Tui.Buffer.Set_Line_Clipped
        (B, Start_X, Row, Line, Clip, Max_Width => Span_Width);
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

      if Self.Kind = Custom then
         Set := Self.Border_Set;
      else
         Set := Border_Set_For (Self.Kind);
      end if;
      X0 := Area.X;
      Y0 := Area.Y;
      X1 := Tui.Geometry.Right (Area) - 1;
      Y1 := Tui.Geometry.Bottom (Area) - 1;

      --  Sides first, then corners in ratatui's order so 1-cell-wide and
      --  1-cell-tall areas resolve deterministically.
      if Self.Sides.Left then
         for Y in Y0 .. Y1 loop
            Put_Cell (B, X0, Y, Set.Vertical_Left, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Top then
         for X in X0 .. X1 loop
            Put_Cell (B, X, Y0, Set.Horizontal_Top, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Right then
         for Y in Y0 .. Y1 loop
            Put_Cell (B, X1, Y, Set.Vertical_Right, Self.Border_Style);
         end loop;
      end if;
      if Self.Sides.Bottom then
         for X in X0 .. X1 loop
            Put_Cell (B, X, Y1, Set.Horizontal_Bottom, Self.Border_Style);
         end loop;
      end if;

      --  Corners keep the original TL, TR, BL, BR order; degenerate
      --  1-cell areas therefore resolve to the last matching corner
      --  deterministically (Bottom_Right for a 1x1 area).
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

      if Self.Sides.Top and then Tui.Text.Width (Self.Top_Title) > 0 then
         Draw_Title
           (B, Area_Left, Span_W, Y0, Self.Top_Title,
            Self.Top_Title_Align, Self.Title_Style);
      end if;
      if Self.Sides.Bottom
        and then Tui.Text.Width (Self.Bottom_Title) > 0
      then
         Draw_Title
           (B, Area_Left, Span_W, Y1, Self.Bottom_Title,
            Self.Bottom_Title_Align, Self.Title_Style);
      end if;
   end Render;

end Tui.Widgets.Block;
