package body Tui.Widgets.Sparkline is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;

   function Scale_Level
     (Amount : Natural; Max : Natural) return Natural;
   procedure Put_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style);

   function Scale_Level
     (Amount : Natural; Max : Natural) return Natural
   is
      Ticks : Long_Long_Integer;
   begin
      if Max = 0 then
         return 1;
      end if;
      Ticks :=
        (Long_Long_Integer (Amount) * 8) / Long_Long_Integer (Max);
      if Ticks < 1 then
         return 1;
      elsif Ticks >= 8 then
         return 8;
      else
         return Natural (Ticks);
      end if;
   end Scale_Level;

   procedure Put_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style)
   is
   begin
      if Glyph'Length in 1 .. 32
        and then Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y)
      then
         Tui.Buffer.Set
           (B, X, Y,
            (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String
               (Glyph),
             Style  => Style,
             Skip   => False));
      end if;
   end Put_Glyph;

   function Make
     (Values       : Value_Vectors.Vector := Value_Vectors.Empty_Vector;
      Block        : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Max          : Natural := 0;
      Override_Max : Boolean := False;
      Bar_Set      : Tui.Symbols.Bar_Array := Tui.Symbols.Bar_Eighth;
      Absent_Glyph : String := " ";
      Absent_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Direction    : Render_Direction := Left_To_Right) return Sparkline
   is
   begin
      return Result : Sparkline do
         Result.Values := Values;
         Result.Block := Block;
         Result.Style := Style;
         Result.Max := Max;
         Result.Use_Max := Override_Max;
         Result.Bar_Set := Bar_Set;
         Result.Absent_Glyph := To_Unbounded_String (Absent_Glyph);
         Result.Absent_Style := Absent_Style;
         Result.Direction := Direction;
      end return;
   end Make;

   function Set_Data
     (Self : Sparkline; Values : Value_Vectors.Vector) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Values := Values;
      return Result;
   end Set_Data;

   function Add_Value
     (Self : Sparkline; Amount : Natural) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Values.Append (Value (Amount));
      return Result;
   end Add_Value;

   function Add_Absent (Self : Sparkline) return Sparkline is
      Result : Sparkline := Self;
   begin
      Result.Values.Append (No_Value);
      return Result;
   end Add_Absent;

   function Set_Block
     (Self : Sparkline; Block : Tui.Widgets.Block.Block) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Max
     (Self : Sparkline; Max : Natural) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Max := Max;
      Result.Use_Max := True;
      return Result;
   end Set_Max;

   function Clear_Max (Self : Sparkline) return Sparkline is
      Result : Sparkline := Self;
   begin
      Result.Use_Max := False;
      return Result;
   end Clear_Max;

   function Set_Bar_Set
     (Self : Sparkline;
      Bar_Set : Tui.Symbols.Bar_Array) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Bar_Set := Bar_Set;
      return Result;
   end Set_Bar_Set;

   function Set_Absent_Glyph
     (Self : Sparkline; Glyph : String) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Absent_Glyph := To_Unbounded_String (Glyph);
      return Result;
   end Set_Absent_Glyph;

   function Set_Absent_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Absent_Style := Style;
      return Result;
   end Set_Absent_Style;

   function Set_Direction
     (Self : Sparkline;
      Direction : Render_Direction) return Sparkline
   is
      Result : Sparkline := Self;
   begin
      Result.Direction := Direction;
      return Result;
   end Set_Direction;

   overriding procedure Render
     (Self : Sparkline;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Base : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      Absent_St : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.Absent_Style);
      Content : Tui.Geometry.Rect;
      W : Natural;
      Row_Y : Tui.Geometry.Coordinate;
      Max_Value : Natural := 0;
      Found : Boolean := False;
      Max_Index : Natural;
      Count : constant Natural := Natural (Self.Values.Length);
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

      if Self.Use_Max then
         Max_Value := Self.Max;
      else
         for V of Self.Values loop
            if V.Present then
               if not Found or else V.Amount > Max_Value then
                  Max_Value := V.Amount;
               end if;
               Found := True;
            end if;
         end loop;
         if not Found then
            Max_Value := 1;
         end if;
      end if;

      W := Natural (Content.Width);
      Row_Y := Content.Y + Content.Height - 1;
      Max_Index := (if Count < W then Count else W);

      if Max_Index > 0 then
         for I in 0 .. Max_Index - 1 loop
            declare
               V : constant Optional_Value := Self.Values (I + 1);
               Rel : constant Natural :=
                 (if Self.Direction = Left_To_Right
                  then I
                  else W - 1 - I);
               X : constant Tui.Geometry.Coordinate :=
                 Content.X + Tui.Geometry.Coordinate (Rel);
            begin
               if not V.Present then
                  Put_Glyph
                    (B, X, Row_Y, To_String (Self.Absent_Glyph),
                     Absent_St);
               else
                  declare
                     Level : constant Natural :=
                       Scale_Level (V.Amount, Max_Value);
                     Sym : constant String :=
                       Tui.Symbols.Img (Self.Bar_Set (Level));
                  begin
                     Put_Glyph (B, X, Row_Y, Sym, Base);
                  end;
               end if;
            end;
         end loop;
      end if;
   end Render;

end Tui.Widgets.Sparkline;
