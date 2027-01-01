with Tui.Text;
with Tui.Widgets.State;

package body Tui.Widgets.Scrollbar is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;

   package WState renames Tui.Widgets.State;

   procedure Apply_Symbols
     (Self    : in out Scrollbar;
      Symbols : Tui.Symbols.Scrollbar_Set);
   function Default_Set
     (Orientation : Scrollbar_Orientation)
      return Tui.Symbols.Scrollbar_Set;
   function Mul_Div (A, B, C : Natural) return Natural;

   function Symbol (S : String) return Optional_Symbol is
   begin
      return (Present => True, Text => To_Unbounded_String (S));
   end Symbol;

   function Is_Vertical (O : Scrollbar_Orientation) return Boolean is
     (O = Vertical_Right or else O = Vertical_Left);

   procedure Apply_Symbols
     (Self    : in out Scrollbar;
      Symbols : Tui.Symbols.Scrollbar_Set)
   is
   begin
      Self.Thumb_Symbol :=
        To_Unbounded_String (Tui.Symbols.Img (Symbols.Thumb));
      if Self.Has_Track then
         Self.Track_Symbol :=
           To_Unbounded_String (Tui.Symbols.Img (Symbols.Track));
      end if;
      if Self.Has_Begin then
         Self.Begin_Symbol :=
           To_Unbounded_String (Tui.Symbols.Img (Symbols.Begin_Symbol));
      end if;
      if Self.Has_End then
         Self.End_Symbol :=
           To_Unbounded_String (Tui.Symbols.Img (Symbols.End_Symbol));
      end if;
   end Apply_Symbols;

   function Default_Set
     (Orientation : Scrollbar_Orientation) return Tui.Symbols.Scrollbar_Set
   is
   begin
      if Is_Vertical (Orientation) then
         return Tui.Symbols.Scrollbar_Double_Vertical;
      else
         return Tui.Symbols.Scrollbar_Double_Horizontal;
      end if;
   end Default_Set;

   function Make
     (Orientation : Scrollbar_Orientation := Vertical_Right)
      return Scrollbar
   is
   begin
      return Result : Scrollbar do
         Result.Orientation := Orientation;
         Result.Has_Track := True;
         Result.Has_Begin := True;
         Result.Has_End := True;
         Apply_Symbols (Result, Default_Set (Orientation));
      end return;
   end Make;

   function Orientation_Of (Self : Scrollbar)
      return Scrollbar_Orientation
   is
   begin
      return Self.Orientation;
   end Orientation_Of;

   function Set_Orientation
     (Self        : Scrollbar;
      Orientation : Scrollbar_Orientation) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Orientation := Orientation;
      Apply_Symbols (Result, Default_Set (Orientation));
      return Result;
   end Set_Orientation;

   function Set_Orientation_And_Symbols
     (Self        : Scrollbar;
      Orientation : Scrollbar_Orientation;
      Symbols     : Tui.Symbols.Scrollbar_Set) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Orientation := Orientation;
      Apply_Symbols (Result, Symbols);
      return Result;
   end Set_Orientation_And_Symbols;

   function Set_Symbols
     (Self    : Scrollbar;
      Symbols : Tui.Symbols.Scrollbar_Set) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Apply_Symbols (Result, Symbols);
      return Result;
   end Set_Symbols;

   function Set_Thumb_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Thumb_Symbol := To_Unbounded_String (Value);
      return Result;
   end Set_Thumb_Symbol;

   function Set_Track_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_Track := True;
      Result.Track_Symbol := To_Unbounded_String (Value);
      return Result;
   end Set_Track_Symbol;

   function Set_Track_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_Track := Value.Present;
      if Value.Present then
         Result.Track_Symbol := Value.Text;
      end if;
      return Result;
   end Set_Track_Symbol;

   function Clear_Track_Symbol (Self : Scrollbar) return Scrollbar is
      Result : Scrollbar := Self;
   begin
      Result.Has_Track := False;
      return Result;
   end Clear_Track_Symbol;

   function Set_Begin_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_Begin := True;
      Result.Begin_Symbol := To_Unbounded_String (Value);
      return Result;
   end Set_Begin_Symbol;

   function Set_Begin_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_Begin := Value.Present;
      if Value.Present then
         Result.Begin_Symbol := Value.Text;
      end if;
      return Result;
   end Set_Begin_Symbol;

   function Clear_Begin_Symbol (Self : Scrollbar) return Scrollbar is
      Result : Scrollbar := Self;
   begin
      Result.Has_Begin := False;
      return Result;
   end Clear_Begin_Symbol;

   function Set_End_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_End := True;
      Result.End_Symbol := To_Unbounded_String (Value);
      return Result;
   end Set_End_Symbol;

   function Set_End_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Has_End := Value.Present;
      if Value.Present then
         Result.End_Symbol := Value.Text;
      end if;
      return Result;
   end Set_End_Symbol;

   function Clear_End_Symbol (Self : Scrollbar) return Scrollbar is
      Result : Scrollbar := Self;
   begin
      Result.Has_End := False;
      return Result;
   end Clear_End_Symbol;

   function Set_Thumb_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Thumb_Style := Value;
      return Result;
   end Set_Thumb_Style;

   function Set_Track_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Track_Style := Value;
      return Result;
   end Set_Track_Style;

   function Set_Begin_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Begin_Style := Value;
      return Result;
   end Set_Begin_Style;

   function Set_End_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.End_Style := Value;
      return Result;
   end Set_End_Style;

   function Set_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar
   is
      Result : Scrollbar := Self;
   begin
      Result.Thumb_Style := Value;
      Result.Track_Style := Value;
      Result.Begin_Style := Value;
      Result.End_Style := Value;
      return Result;
   end Set_Style;

   function Mul_Div (A, B, C : Natural) return Natural is
      V : constant Long_Long_Integer :=
        (Long_Long_Integer (A) * Long_Long_Integer (B))
        / Long_Long_Integer (C);
   begin
      if V >= Long_Long_Integer (Natural'Last) then
         return Natural'Last;
      elsif V <= 0 then
         return 0;
      else
         return Natural (V);
      end if;
   end Mul_Div;

   overriding procedure Render
     (Self  : Scrollbar;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class)
   is
   begin
      if State not in WState.Scrollbar_State then
         raise Constraint_Error with
           "Scrollbar requires Scrollbar_State";
      end if;
      declare
         S         : WState.Scrollbar_State renames
           WState.Scrollbar_State (State);
         Is_Vert   : constant Boolean := Is_Vertical (Self.Orientation);
         Area_Line : Natural;
         --  A present begin or end symbol emits exactly one cell (the
         --  glyph is clipped to that cell), so arrow widths count one
         --  cell each regardless of custom symbol display width.
         Begin_W   : constant Natural :=
           (if Self.Has_Begin then 1 else 0);
         End_W     : constant Natural :=
           (if Self.Has_End then 1 else 0);
         Arrows    : constant Natural := Begin_W + End_W;
         Track_Len : Natural;
         Viewport  : Natural;
         Max_Pos   : Natural;
         Start_Pos : Natural;
         Travel    : Natural := 0;
         Thumb_Len : Natural := 0;
         Thumb_Start : Natural := 0;
         Track_End : Natural := 0;
         Base_X    : Tui.Geometry.Coordinate;
         Base_Y    : Tui.Geometry.Coordinate;
         Pos       : Natural := 0;

         procedure Emit
           (Sym : Unbounded_String;
            Has : Boolean;
            St  : Tui.Style.Style);

         procedure Emit
           (Sym : Unbounded_String;
            Has : Boolean;
            St  : Tui.Style.Style)
         is
            X, Y : Tui.Geometry.Coordinate;
         begin
            if Pos >= Area_Line then
               return;
            end if;
            if Has then
               if Is_Vert then
                  X := Base_X;
                  Y := Base_Y + Tui.Geometry.Coordinate (Pos);
               else
                  X := Base_X + Tui.Geometry.Coordinate (Pos);
                  Y := Base_Y;
               end if;
               if Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y) then
                  Tui.Buffer.Set_Line_Clipped
                    (B, X, Y,
                     Tui.Text.To_Line (To_String (Sym), Style => St),
                     Clip => (X => X, Y => Y, Width => 1,
                              Height => 1),
                     Max_Width => 1);
               end if;
            end if;
            Pos := Pos + 1;
         end Emit;
      begin
         --  Matches ratatui 0.30.2 StatefulWidget for Scrollbar: zero
         --  content length or no room between arrows renders nothing.
         if Tui.Geometry.Is_Empty (Area) or else S.Content_Length = 0
         then
            return;
         end if;
         Area_Line :=
           (if Is_Vert then Natural (Area.Height)
            else Natural (Area.Width));
         if Arrows >= Area_Line then
            return;
         end if;
         Track_Len := Area_Line - Arrows;
         if Track_Len = 0 then
            return;
         end if;
         Viewport :=
           (if S.Viewport_Length /= 0 then S.Viewport_Length
            else Area_Line);
         Max_Pos :=
           (if S.Content_Length = 0 then 0 else S.Content_Length - 1);
         Start_Pos :=
           (if S.Position > Max_Pos then Max_Pos else S.Position);
         --  Thumb length is proportional to the visible viewport over
         --  the content (and fills the track when all content is
         --  visible); the thumb start maps position over the remaining
         --  travel after subtracting the thumb length.
         Thumb_Len := Mul_Div (Viewport, Track_Len, S.Content_Length);
         if Thumb_Len < 1 then
            Thumb_Len := 1;
         elsif Thumb_Len > Track_Len then
            Thumb_Len := Track_Len;
         end if;
         Travel := Track_Len - Thumb_Len;
         if Max_Pos = 0 or else Travel = 0 then
            Thumb_Start := 0;
         else
            Thumb_Start := Mul_Div (Start_Pos, Travel, Max_Pos);
            if Thumb_Start > Travel then
               Thumb_Start := Travel;
            end if;
         end if;
         Track_End := Travel - Thumb_Start;
         if Is_Vert then
            Base_X :=
              (if Self.Orientation = Vertical_Left
               then Area.X else Tui.Geometry.Right (Area) - 1);
            Base_Y := Area.Y;
         else
            Base_X := Area.X;
            Base_Y :=
              (if Self.Orientation = Horizontal_Top
               then Area.Y else Tui.Geometry.Bottom (Area) - 1);
         end if;
         if Self.Has_Begin then
            Emit (Self.Begin_Symbol, True, Self.Begin_Style);
         end if;
         for I in 1 .. Thumb_Start loop
            Emit (Self.Track_Symbol, Self.Has_Track, Self.Track_Style);
         end loop;
         for I in 1 .. Thumb_Len loop
            Emit (Self.Thumb_Symbol, True, Self.Thumb_Style);
         end loop;
         for I in 1 .. Track_End loop
            Emit (Self.Track_Symbol, Self.Has_Track, Self.Track_Style);
         end loop;
         if Self.Has_End then
            Emit (Self.End_Symbol, True, Self.End_Style);
         end if;
      end;
   end Render;

end Tui.Widgets.Scrollbar;
