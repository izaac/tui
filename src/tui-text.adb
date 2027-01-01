with Tui.Unicode;

package body Tui.Text is

   function To_Span
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Span
   is
   begin
      return (Content => Ada.Strings.Unbounded.To_Unbounded_String (S),
              Style   => Style);
   end To_Span;

   function To_Line
     (S     : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style;
      Align : Alignment := Left) return Line
   is
      Result : Line;
   begin
      Result.Spans.Append (To_Span (S, Style));
      Result.Align := Align;
      return Result;
   end To_Line;

   function To_Text (S : String; Align : Alignment := Left) return Text is
      Result : Text;
      Start  : Positive := S'First;
   begin
      Result.Align := Align;

      if S'Length = 0 then
         Result.Lines.Append (To_Line ("", Align => Align));
         return Result;
      end if;

      for I in S'Range loop
         if S (I) = ASCII.LF then
            if Start <= I - 1 then
               Result.Lines.Append
                 (To_Line (S (Start .. I - 1), Align => Align));
            else
               Result.Lines.Append (To_Line ("", Align => Align));
            end if;
            Start := I + 1;
         end if;
      end loop;

      --  A trailing LF already closed its line; do not add an empty one.
      if Start <= S'Last then
         Result.Lines.Append (To_Line (S (Start .. S'Last), Align => Align));
      end if;

      return Result;
   end To_Text;

   function Is_Empty (L : Line) return Boolean is
   begin
      return Width (L) = 0;
   end Is_Empty;

   function Width (S : Span) return Natural is
   begin
      return Tui.Unicode.Display_Width
        (Ada.Strings.Unbounded.To_String (S.Content));
   end Width;

   function Width (L : Line) return Natural is
      Total : Natural := 0;
   begin
      for S of L.Spans loop
         Total := Total + Width (S);
      end loop;
      return Total;
   end Width;

   function Width (T : Text) return Natural is
      Max_W : Natural := 0;
   begin
      for L of T.Lines loop
         declare
            W : constant Natural := Width (L);
         begin
            if W > Max_W then
               Max_W := W;
            end if;
         end;
      end loop;
      return Max_W;
   end Width;

   function Display_Width (S : Span) return Natural is
   begin
      return Width (S);
   end Display_Width;

   function Display_Width (L : Line) return Natural is
   begin
      return Width (L);
   end Display_Width;

   function Display_Width (T : Text) return Natural is
   begin
      return Width (T);
   end Display_Width;

   function Height (T : Text) return Natural is
   begin
      return Natural (T.Lines.Length);
   end Height;

   procedure Push_Span (L : in out Line; S : Span) is
   begin
      L.Spans.Append (S);
   end Push_Span;

   procedure Push_Line (T : in out Text; L : Line) is
   begin
      T.Lines.Append (L);
   end Push_Line;

   function Patch_Style
     (S     : Span;
      Style : Tui.Style.Style) return Span
   is
      Result : Span := S;
   begin
      Result.Style := Tui.Style.Patch (Result.Style, Style);
      return Result;
   end Patch_Style;

   function Patch_Style
     (L     : Line;
      Style : Tui.Style.Style) return Line
   is
      Result : Line := L;
   begin
      Result.Style := Tui.Style.Patch (Result.Style, Style);
      return Result;
   end Patch_Style;

   function Patch_Style
     (T     : Text;
      Style : Tui.Style.Style) return Text
   is
      Result : Text := T;
   begin
      Result.Style := Tui.Style.Patch (Result.Style, Style);
      return Result;
   end Patch_Style;

   function Reset_Style (S : Span) return Span is
      Result : Span := S;
   begin
      Result.Style := Tui.Style.Default_Style;
      return Result;
   end Reset_Style;

   function Reset_Style (L : Line) return Line is
      Result : Line := L;
   begin
      Result.Style := Tui.Style.Default_Style;
      return Result;
   end Reset_Style;

   function Reset_Style (T : Text) return Text is
      Result : Text := T;
   begin
      Result.Style := Tui.Style.Default_Style;
      return Result;
   end Reset_Style;

end Tui.Text;
