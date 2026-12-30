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

   function Width (L : Line) return Natural is
      Total : Natural := 0;
   begin
      for S of L.Spans loop
         Total := Total + Ada.Strings.Unbounded.Length (S.Content);
      end loop;
      return Total;
   end Width;

end Tui.Text;
