package body Tui.Widgets.Tabs is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;

   function Make
     (Titles          : Title_Vectors.Vector := Title_Vectors.Empty_Vector;
      Selected        : Natural := 0;
      Style           : Tui.Style.Style := Tui.Style.Default_Style;
      Highlight_Style : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Divider         : String := Default_Divider;
      Padding_Left    : String := " ";
      Padding_Right   : String := " ";
      Block           : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None))
      return Tabs
   is
   begin
      return Result : Tabs do
         Result.Titles := Titles;
         Result.Selected := Selected;
         Result.Has_Selection := True;
         Result.Style := Style;
         Result.Highlight_Style := Highlight_Style;
         Result.Divider := To_Unbounded_String (Divider);
         Result.Padding_Left := To_Unbounded_String (Padding_Left);
         Result.Padding_Right := To_Unbounded_String (Padding_Right);
         Result.Block := Block;
      end return;
   end Make;

   function Set_Titles
     (Self : Tabs; Titles : Title_Vectors.Vector) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Titles := Titles;
      return Result;
   end Set_Titles;

   function Add_Title
     (Self  : Tabs;
      Title : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Titles.Append (Tui.Text.To_Line (Title, Style => Style));
      return Result;
   end Add_Title;

   function Set_Selected (Self : Tabs; Index : Natural) return Tabs is
      Result : Tabs := Self;
   begin
      Result.Selected := Index;
      Result.Has_Selection := True;
      return Result;
   end Set_Selected;

   function Clear_Selection (Self : Tabs) return Tabs is
      Result : Tabs := Self;
   begin
      Result.Has_Selection := False;
      return Result;
   end Clear_Selection;

   function Set_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Highlight_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Highlight_Style := Style;
      return Result;
   end Set_Highlight_Style;

   function Set_Divider (Self : Tabs; Divider : String) return Tabs is
      Result : Tabs := Self;
   begin
      Result.Divider := To_Unbounded_String (Divider);
      return Result;
   end Set_Divider;

   function Set_Padding
     (Self : Tabs; Left, Right : String) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Padding_Left := To_Unbounded_String (Left);
      Result.Padding_Right := To_Unbounded_String (Right);
      return Result;
   end Set_Padding;

   function Set_Padding_Left
     (Self : Tabs; Padding : String) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Padding_Left := To_Unbounded_String (Padding);
      return Result;
   end Set_Padding_Left;

   function Set_Padding_Right
     (Self : Tabs; Padding : String) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Padding_Right := To_Unbounded_String (Padding);
      return Result;
   end Set_Padding_Right;

   function Set_Block
     (Self : Tabs; Block : Tui.Widgets.Block.Block) return Tabs
   is
      Result : Tabs := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   overriding procedure Render
     (Self : Tabs;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Base : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Content : Tui.Geometry.Rect;
      Row_Y   : Tui.Geometry.Coordinate;
      Right   : Tui.Geometry.Coordinate;
      X       : Tui.Geometry.Coordinate;
      Index   : Natural := 0;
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

      Row_Y := Content.Y;
      Right := Tui.Geometry.Right (Content);
      X := Content.X;

      for Title of Self.Titles loop
         Index := Index + 1;
         exit when X >= Right;

         declare
            Pad_L : constant Tui.Text.Line :=
              Tui.Text.To_Line
                (To_String (Self.Padding_Left), Style => Base);
            Pad_R : constant Tui.Text.Line :=
              Tui.Text.To_Line
                (To_String (Self.Padding_Right), Style => Base);
            Div : constant Tui.Text.Line :=
              Tui.Text.To_Line
                (To_String (Self.Divider), Style => Base);
            Pad_L_W : Natural := Tui.Text.Width (Pad_L);
            Pad_R_W : Natural := Tui.Text.Width (Pad_R);
            Div_W   : Natural := Tui.Text.Width (Div);
            Render_Title : Tui.Text.Line := Title;
         begin
            if Pad_L_W > Natural (Right - X) then
               Pad_L_W := Natural (Right - X);
            end if;
            if Pad_L_W > 0 then
               Tui.Buffer.Set_Line
                 (B, X, Row_Y, Pad_L, Max_Width => Pad_L_W);
               X := X + Tui.Geometry.Coordinate (Pad_L_W);
            end if;
            exit when X >= Right;

            declare
               Title_W : constant Natural := Tui.Text.Width (Title);
               Drawn_W : constant Natural :=
                 (if Title_W > Natural (Right - X)
                  then Natural (Right - X)
                  else Title_W);
            begin
               Render_Title.Style :=
                 Tui.Style.Patch (Base, Title.Style);
               if Drawn_W > 0 then
                  Tui.Buffer.Set_Line
                    (B, X, Row_Y, Render_Title,
                     Max_Width => Drawn_W);
                  if Self.Has_Selection
                    and then Self.Selected = Index - 1
                  then
                     Tui.Buffer.Set_Style
                       (B,
                        (X      => X,
                         Y      => Row_Y,
                         Width  => Tui.Geometry.Coordinate (Drawn_W),
                         Height => 1),
                        Self.Highlight_Style);
                  end if;
                  X := X + Tui.Geometry.Coordinate (Drawn_W);
               end if;
            end;
            exit when X >= Right;

            if Pad_R_W > Natural (Right - X) then
               Pad_R_W := Natural (Right - X);
            end if;
            if Pad_R_W > 0 then
               Tui.Buffer.Set_Line
                 (B, X, Row_Y, Pad_R, Max_Width => Pad_R_W);
               X := X + Tui.Geometry.Coordinate (Pad_R_W);
            end if;
            exit when X >= Right;

            if Index = Natural (Self.Titles.Length) then
               exit;
            end if;

            if Div_W > Natural (Right - X) then
               Div_W := Natural (Right - X);
            end if;
            if Div_W > 0 then
               Tui.Buffer.Set_Line
                 (B, X, Row_Y, Div, Max_Width => Div_W);
               X := X + Tui.Geometry.Coordinate (Div_W);
            end if;
         end;
      end loop;
   end Render;

end Tui.Widgets.Tabs;
