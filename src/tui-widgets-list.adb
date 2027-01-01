with Tui.Widgets.State;

package body Tui.Widgets.List is

   package WState renames Tui.Widgets.State;

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;
   use type Tui.Text.Alignment;

   function Add_Sat (A, B : Natural) return Natural is
     (if B > Natural'Last - A then Natural'Last else A + B);

   function Sub_Sat (A, B : Natural) return Natural is
     (if B >= A then 0 else A - B);

   function Make
     (Content : Tui.Text.Text;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem
   is
   begin
      return (Content => Content, Style => Style);
   end Make;

   function New_Item
     (Content : Tui.Text.Text;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem
   is
   begin
      return Make (Content, Style);
   end New_Item;

   function New_Item
     (Content : String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem
   is
   begin
      return Make (Tui.Text.To_Text (Content), Style);
   end New_Item;

   function New_Item
     (Content : Tui.Text.Line;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem
   is
      Txt : Tui.Text.Text;
   begin
      Txt.Lines.Append (Content);
      return Make (Txt, Style);
   end New_Item;

   function Height (Item : ListItem) return Natural is
   begin
      return Tui.Text.Height (Item.Content);
   end Height;

   function Width (Item : ListItem) return Natural is
   begin
      return Tui.Text.Width (Item.Content);
   end Width;

   function Make
     (Items                   : Item_Vectors.Vector :=
        Item_Vectors.Empty_Vector;
      Style                   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Block                   : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Highlight_Style         : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Highlight_Symbol        : String := "";
      Repeat_Highlight_Symbol : Boolean := False;
      Highlight_Spacing       : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Direction               : List_Direction := Top_To_Bottom)
      return List
   is
   begin
      return Result : List do
         Result.Items := Items;
         Result.Style := Style;
         Result.Block := Block;
         Result.Highlight_Style := Highlight_Style;
         Result.Highlight_Symbol := To_Unbounded_String (Highlight_Symbol);
         Result.Repeat_Highlight_Symbol := Repeat_Highlight_Symbol;
         Result.Highlight_Spacing := Highlight_Spacing;
         Result.Direction := Direction;
      end return;
   end Make;

   function Set_Items
     (Self : List; Items : Item_Vectors.Vector) return List
   is
      Result : List := Self;
   begin
      Result.Items := Items;
      return Result;
   end Set_Items;

   function Add_Item (Self : List; Item : ListItem) return List is
      Result : List := Self;
   begin
      Result.Items.Append (Item);
      return Result;
   end Add_Item;

   function Add_Item
     (Self    : List;
      Content : String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return List
   is
      Result : List := Self;
   begin
      Result.Items.Append (New_Item (Content, Style));
      return Result;
   end Add_Item;

   function Set_Style
     (Self : List; Style : Tui.Style.Style) return List
   is
      Result : List := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Block
     (Self : List; Block : Tui.Widgets.Block.Block) return List
   is
      Result : List := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Highlight_Style
     (Self : List; Style : Tui.Style.Style) return List
   is
      Result : List := Self;
   begin
      Result.Highlight_Style := Style;
      return Result;
   end Set_Highlight_Style;

   function Set_Highlight_Symbol (Self : List; Symbol : String) return List is
      Result : List := Self;
   begin
      Result.Highlight_Symbol := To_Unbounded_String (Symbol);
      return Result;
   end Set_Highlight_Symbol;

   function Set_Repeat_Highlight_Symbol
     (Self : List; Repeat : Boolean) return List
   is
      Result : List := Self;
   begin
      Result.Repeat_Highlight_Symbol := Repeat;
      return Result;
   end Set_Repeat_Highlight_Symbol;

   function Set_Highlight_Spacing
     (Self    : List;
      Spacing : Tui.Widgets.Highlight_Spacing) return List
   is
      Result : List := Self;
   begin
      Result.Highlight_Spacing := Spacing;
      return Result;
   end Set_Highlight_Spacing;

   function Set_Direction
     (Self : List; Direction : List_Direction) return List
   is
      Result : List := Self;
   begin
      Result.Direction := Direction;
      return Result;
   end Set_Direction;

   function Length (Self : List) return Natural is
   begin
      return Natural (Self.Items.Length);
   end Length;

   function Is_Empty (Self : List) return Boolean is
   begin
      return Self.Items.Is_Empty;
   end Is_Empty;

   function Item_Height (Self : List; Index : Natural) return Natural with
      Pre => Index < Natural (Self.Items.Length);

   function Item_Height (Self : List; Index : Natural) return Natural is
   begin
      return Tui.Text.Height (Self.Items (Index + 1).Content);
   end Item_Height;

   procedure Get_Item_Bounds
     (Self         : List;
      Selected     : Natural;
      Has_Selected : Boolean;
      Start_Offset : Natural;
      Max_Height   : Natural;
      First        : out Natural;
      Last         : out Natural) with
      Pre  => not Self.Items.Is_Empty,
      Post => First <= Last
        and then Last <= Natural (Self.Items.Length);

   procedure Get_Item_Bounds
     (Self         : List;
      Selected     : Natural;
      Has_Selected : Boolean;
      Start_Offset : Natural;
      Max_Height   : Natural;
      First        : out Natural;
      Last         : out Natural)
   is
      Count : constant Natural := Natural (Self.Items.Length);
      Offset : constant Natural :=
        (if Start_Offset < Count then Start_Offset else Count - 1);
      Index_To_Display : Natural := Offset;
      Height : Natural := 0;
      F      : Natural := Offset;
      L      : Natural := Offset;
   begin
      for I in Offset .. Count - 1 loop
         declare
            H : constant Natural := Item_Height (Self, I);
         begin
            if Add_Sat (Height, H) > Max_Height then
               exit;
            end if;
            Height := Add_Sat (Height, H);
            L := I + 1;
         end;
      end loop;

      if Has_Selected then
         if Selected < Count then
            Index_To_Display := Selected;
         else
            Index_To_Display := Count - 1;
         end if;
      end if;

      while Index_To_Display >= L loop
         Height := Add_Sat (Height, Item_Height (Self, L));
         L := L + 1;
         while Height > Max_Height and then F < L loop
            Height := Sub_Sat (Height, Item_Height (Self, F));
            F := F + 1;
         end loop;
         if F >= L then
            Height := 0;
         end if;
      end loop;

      while Index_To_Display < F loop
         F := F - 1;
         Height := Add_Sat (Height, Item_Height (Self, F));
         while Height > Max_Height and then L > F loop
            L := L - 1;
            Height := Sub_Sat (Height, Item_Height (Self, L));
         end loop;
         if L <= F then
            Height := 0;
         end if;
      end loop;

      --  Ratatui leaves the range empty when the target item is taller than
      --  the viewport; clip that item to the viewport instead.
      if F >= L then
         F := Index_To_Display;
         L := F + 1;
      end if;

      First := F;
      Last := L;
   end Get_Item_Bounds;

   procedure Render_With_State
     (Self : List;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer;
      S    : in out WState.List_State);

   procedure Render_With_State
     (Self : List;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer;
      S    : in out WState.List_State)
   is
      Base : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Content : Tui.Geometry.Rect;
      Count : constant Natural := Natural (Self.Items.Length);
      First : Natural := 0;
      Last  : Natural := 0;
      Spacing_Shown : Boolean;
      Symbol_String : constant String :=
        To_String (Self.Highlight_Symbol);
      Symbol_Width : Natural := 0;
      Content_W : Natural;
      Content_H : Natural;
      Item_X    : Tui.Geometry.Coordinate;
      Item_W    : Natural;
      Gutter_W  : Natural;
      Cumulative : Natural := 0;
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

      if Count = 0 then
         WState.Clear_Selection (S);
         return;
      end if;

      if WState.Has_Selection (S)
        and then WState.Selected (S) >= Count
      then
         WState.Set_Selected (S, Count - 1);
      end if;

      Get_Item_Bounds
        (Self,
         Selected     => WState.Selected (S),
         Has_Selected => WState.Has_Selection (S),
         Start_Offset => WState.Offset (S),
         Max_Height   => Natural (Content.Height),
         First        => First,
         Last         => Last);
      WState.Set_Offset (S, First);

      Spacing_Shown :=
        (case Self.Highlight_Spacing is
            when Tui.Widgets.Always        => True,
            when Tui.Widgets.When_Selected =>
               WState.Has_Selection (S),
            when Tui.Widgets.Never         => False);

      Content_W := Natural (Content.Width);
      Content_H := Natural (Content.Height);
      if Spacing_Shown then
         Symbol_Width :=
           Tui.Text.Width (Tui.Text.To_Line (Symbol_String));
      end if;

      if not Spacing_Shown then
         Item_X := Content.X;
         Item_W := Content_W;
         Gutter_W := 0;
      elsif Symbol_Width >= Content_W then
         Item_X := Tui.Geometry.Right (Content);
         Item_W := 0;
         Gutter_W := Content_W;
      else
         Item_X :=
           Content.X + Tui.Geometry.Coordinate (Symbol_Width);
         Item_W := Content_W - Symbol_Width;
         Gutter_W := Symbol_Width;
      end if;

      if First < Last then
         for I in First .. Last - 1 loop
            declare
               Item : constant ListItem := Self.Items (I + 1);
               Item_H : constant Natural :=
                 Tui.Text.Height (Item.Content);
               Row_Style : constant Tui.Style.Style :=
                 Tui.Style.Patch (Base, Item.Style);
               Text_Base : constant Tui.Style.Style :=
                 Tui.Style.Patch (Row_Style, Item.Content.Style);
               Is_Selected : constant Boolean :=
                 WState.Has_Selection (S)
                 and then WState.Selected (S) = I;
               Line_Count : constant Natural :=
                 Natural (Item.Content.Lines.Length);
               Rel_Start : Long_Long_Integer;
            begin
               if Self.Direction = Top_To_Bottom then
                  Rel_Start := Long_Long_Integer (Cumulative);
               else
                  Rel_Start :=
                    Long_Long_Integer (Content_H)
                    - Long_Long_Integer (Cumulative)
                    - Long_Long_Integer (Item_H);
               end if;

               if Line_Count > 0 then
                  for J in 0 .. Line_Count - 1 loop
                     declare
                        Rel : constant Long_Long_Integer :=
                          Rel_Start + Long_Long_Integer (J);
                     begin
                        if Rel >= 0
                          and then Rel < Long_Long_Integer (Content_H)
                        then
                           declare
                              Row_Y : constant Tui.Geometry.Coordinate :=
                                Content.Y
                                + Tui.Geometry.Coordinate (Rel);
                              Row_Rect : constant Tui.Geometry.Rect :=
                                (X      => Content.X,
                                 Y      => Row_Y,
                                 Width  => Content.Width,
                                 Height => 1);
                              Item_Rect : constant Tui.Geometry.Rect :=
                                (X      => Item_X,
                                 Y      => Row_Y,
                                 Width  =>
                                   Tui.Geometry.Coordinate (Item_W),
                                 Height => 1);
                              Line : constant Tui.Text.Line :=
                                Item.Content.Lines (J + 1);
                              Line_W : constant Natural :=
                                Tui.Text.Width (Line);
                              Line_Style : constant Tui.Style.Style :=
                                Tui.Style.Patch (Text_Base, Line.Style);
                              Align : constant Tui.Text.Alignment :=
                                (if Line.Align /= Tui.Text.Left
                                 then Line.Align
                                 else Item.Content.Align);
                              Render_Line : Tui.Text.Line := Line;
                           begin
                              Tui.Buffer.Set_Style
                                (B, Row_Rect, Row_Style);
                              if Item_W > 0 then
                                 Tui.Buffer.Set_Style
                                   (B, Item_Rect, Text_Base);
                              end if;
                              if Item_W > 0 and then Line_W > 0 then
                                 Tui.Buffer.Set_Style
                                   (B, Item_Rect, Line_Style);
                                 Render_Line.Style := Line_Style;
                                 if Line_W <= Item_W then
                                    declare
                                       Indent : Natural := 0;
                                       Start_X :
                                         Tui.Geometry.Coordinate;
                                    begin
                                       case Align is
                                          when Tui.Text.Left =>
                                             Indent := 0;
                                          when Tui.Text.Center =>
                                             Indent :=
                                               (Item_W - Line_W) / 2;
                                          when Tui.Text.Right =>
                                             Indent := Item_W - Line_W;
                                       end case;
                                       Start_X :=
                                         Item_X
                                         + Tui.Geometry.Coordinate
                                             (Indent);
                                       Tui.Buffer.Set_Line_Clipped
                                         (B, Start_X, Row_Y, Render_Line,
                                          Clip      => Item_Rect,
                                          Max_Width => Item_W - Indent);
                                    end;
                                 else
                                    declare
                                       Skip_W : Natural := 0;
                                    begin
                                       case Align is
                                          when Tui.Text.Left =>
                                             Skip_W := 0;
                                          when Tui.Text.Center =>
                                             Skip_W :=
                                               (Line_W - Item_W) / 2;
                                          when Tui.Text.Right =>
                                             Skip_W := Line_W - Item_W;
                                       end case;
                                       Tui.Buffer.Set_Line_Clipped
                                         (B, Item_X, Row_Y, Render_Line,
                                          Clip       => Item_Rect,
                                          Max_Width  => Item_W,
                                          Skip_Cells => Skip_W);
                                    end;
                                 end if;
                              end if;
                              if Is_Selected then
                                 Tui.Buffer.Set_Style
                                   (B, Row_Rect, Self.Highlight_Style);
                              end if;
                              if Spacing_Shown
                                and then Gutter_W > 0
                                and then Symbol_String'Length > 0
                                and then Is_Selected
                                and then
                                  (J = 0
                                   or else Self.Repeat_Highlight_Symbol)
                              then
                                 declare
                                    Gutter_Rect :
                                      constant Tui.Geometry.Rect :=
                                      (X      => Content.X,
                                       Y      => Row_Y,
                                       Width  =>
                                         Tui.Geometry.Coordinate
                                           (Gutter_W),
                                       Height => 1);
                                    Gutter_Style :
                                      constant Tui.Style.Style :=
                                      Tui.Style.Patch
                                        (Row_Style,
                                         Self.Highlight_Style);
                                    Sym_Line : Tui.Text.Line :=
                                      Tui.Text.To_Line (Symbol_String);
                                 begin
                                    Sym_Line.Style := Gutter_Style;
                                    Tui.Buffer.Set_Line_Clipped
                                      (B, Content.X, Row_Y, Sym_Line,
                                       Clip      => Gutter_Rect,
                                       Max_Width => Gutter_W);
                                 end;
                              end if;
                           end;
                        end if;
                     end;
                  end loop;
               end if;
               Cumulative := Add_Sat (Cumulative, Item_H);
            end;
         end loop;
      end if;
   end Render_With_State;

   overriding procedure Render
     (Self : List;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      S : WState.List_State;
   begin
      Render_With_State (Self, Area, B, S);
   end Render;

   overriding procedure Render
     (Self  : List;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class)
   is
   begin
      if State not in WState.List_State then
         raise Constraint_Error
           with "List.Render requires a Tui.Widgets.State.List_State";
      end if;
      Render_With_State (Self, Area, B, WState.List_State (State));
   end Render;

end Tui.Widgets.List;
