package body Tui.Widgets.Paragraph is

   use type Tui.Geometry.Coordinate;
   use type Tui.Text.Alignment;
   use type Tui.Wrap.Wrap_Mode;

   function Make
     (Content           : Tui.Text.Text := Tui.Text.Empty_Text;
      Style             : Tui.Style.Style := Tui.Style.Default_Style;
      Block             : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Wrap_Mode         : Tui.Wrap.Wrap_Mode := Tui.Wrap.None;
      Scroll_Row        : Natural := 0;
      Scroll_Col        : Natural := 0;
      Alignment         : Tui.Text.Alignment := Tui.Text.Left;
      Override_Alignment : Boolean := False) return Paragraph
   is
   begin
      return Result : Paragraph do
         Result.Content := Content;
         Result.Style := Style;
         Result.Block := Block;
         Result.Wrap_Mode := Wrap_Mode;
         Result.Scroll_Row := Scroll_Row;
         Result.Scroll_Col := Scroll_Col;
         Result.Align := Alignment;
         Result.Has_Alignment := Override_Alignment;
      end return;
   end Make;

   function Set_Content
     (Self : Paragraph; Content : Tui.Text.Text) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Content := Content;
      return Result;
   end Set_Content;

   function Set_Style
     (Self : Paragraph; Style : Tui.Style.Style) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Block
     (Self : Paragraph; Block : Tui.Widgets.Block.Block) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Wrap_Mode
     (Self : Paragraph;
      Mode : Tui.Wrap.Wrap_Mode) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Wrap_Mode := Mode;
      return Result;
   end Set_Wrap_Mode;

   function Set_Alignment
     (Self : Paragraph;
      Align : Tui.Text.Alignment) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Align := Align;
      Result.Has_Alignment := True;
      return Result;
   end Set_Alignment;

   function Clear_Alignment (Self : Paragraph) return Paragraph is
      Result : Paragraph := Self;
   begin
      Result.Has_Alignment := False;
      return Result;
   end Clear_Alignment;

   function Set_Scroll
     (Self : Paragraph;
      Row  : Natural := 0;
      Col  : Natural := 0) return Paragraph
   is
      Result : Paragraph := Self;
   begin
      Result.Scroll_Row := Row;
      Result.Scroll_Col := Col;
      return Result;
   end Set_Scroll;

   function Effective_Alignment
     (Self : Paragraph;
      L    : Tui.Text.Line) return Tui.Text.Alignment;

   function Effective_Alignment
     (Self : Paragraph;
      L    : Tui.Text.Line) return Tui.Text.Alignment
   is
   begin
      if Self.Has_Alignment then
         return Self.Align;
      elsif L.Align /= Tui.Text.Left then
         return L.Align;
      else
         return Self.Content.Align;
      end if;
   end Effective_Alignment;

   overriding procedure Render
     (Self : Paragraph;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Content_Area : constant Tui.Geometry.Rect :=
        Tui.Widgets.Block.Inner (Self.Block, Area);
      Display : Tui.Text.Text := Tui.Text.Empty_Text;
      Line_No : Natural := 0;
      Row_No  : Natural := 0;
      Content_W : constant Natural :=
        Natural (Content_Area.Width);
      Content_H : constant Natural :=
        Natural (Content_Area.Height);
      Base : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Style.Patch
             (Tui.Widgets.Block.Style (Self.Block), Self.Style),
           Self.Content.Style);
   begin
      if Tui.Widgets.Block.Has_Border (Self.Block) then
         Tui.Widgets.Draw (Self.Block, Area, B);
      end if;

      if Tui.Geometry.Is_Empty (Area) then
         return;
      end if;

      Tui.Buffer.Clear_Area (B, Content_Area);
      Tui.Buffer.Set_Style (B, Content_Area, Base);

      if Tui.Geometry.Is_Empty (Content_Area) then
         return;
      end if;

      if Self.Wrap_Mode /= Tui.Wrap.None then
         Display := Tui.Wrap.Wrap_Text
           (Self.Content, Content_W, Self.Wrap_Mode);
      else
         Display := Self.Content;
      end if;

      if Display.Lines.Is_Empty then
         return;
      end if;

      for L of Display.Lines loop
         Line_No := Line_No + 1;
         if Line_No > Self.Scroll_Row and then Row_No < Content_H then
            declare
               Render_Line : Tui.Text.Line := L;
               Align : constant Tui.Text.Alignment :=
                 Effective_Alignment (Self, L);
               Line_W : constant Natural := Tui.Text.Width (L);
               Offset : Natural := 0;
               Rel_X  : Natural := 0;
               Skip_Cells : Natural := 0;
               Start_X : Tui.Geometry.Coordinate;
               Row_Y : constant Tui.Geometry.Coordinate :=
                 Content_Area.Y + Tui.Geometry.Coordinate (Row_No);
            begin
               if Line_W < Content_W then
                  case Align is
                     when Tui.Text.Left =>
                        Offset := 0;
                     when Tui.Text.Center =>
                        Offset := (Content_W - Line_W) / 2;
                     when Tui.Text.Right =>
                        Offset := Content_W - Line_W;
                  end case;
               end if;

               if Self.Scroll_Col <= Offset then
                  Rel_X := Offset - Self.Scroll_Col;
                  Skip_Cells := 0;
               else
                  Rel_X := 0;
                  Skip_Cells := Self.Scroll_Col - Offset;
               end if;

               if Rel_X < Content_W then
                  Start_X := Content_Area.X
                    + Tui.Geometry.Coordinate (Rel_X);
                  Render_Line.Style :=
                    Tui.Style.Patch (Base, L.Style);
                  Tui.Buffer.Set_Line_Clipped
                    (B, Start_X, Row_Y, Render_Line,
                     Clip       => Content_Area,
                     Max_Width  => Content_W,
                     Skip_Cells => Skip_Cells);
               end if;
               Row_No := Row_No + 1;
            end;
         end if;
         exit when Row_No >= Content_H;
      end loop;
   end Render;

end Tui.Widgets.Paragraph;
