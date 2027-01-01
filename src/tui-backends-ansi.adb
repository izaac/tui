with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Text_IO.Text_Streams;
with Tui.Posix.Termios;

package body Tui.Backends.ANSI is

   use type Tui.Geometry.Coordinate;

   ESC : constant Character := ASCII.ESC;

   function Img (N : Natural) return String;

   function Img (N : Natural) return String is
   begin
      return Ada.Strings.Fixed.Trim
        (Natural'Image (N), Ada.Strings.Both);
   end Img;

   function Style_To_SGR (S : Tui.Style.Style) return String is
      use Ada.Strings.Unbounded;

      Params : Unbounded_String := Null_Unbounded_String;
      First  : Boolean := True;

      procedure Add (Code : String);
      procedure Add_Named
        (Name         : Tui.Style.Named_Color;
         Base         : Natural;
         Is_Underline : Boolean);
      procedure Add_Color
        (C            : Tui.Style.Color;
         Base         : Natural;
         Is_Underline : Boolean);
      function Modifier_Code (M : Tui.Style.Modifier) return String;

      procedure Add (Code : String) is
      begin
         if not First then
            Append (Params, ';');
         end if;
         Append (Params, Code);
         First := False;
      end Add;

      procedure Add_Named
        (Name        : Tui.Style.Named_Color;
         Base        : Natural;
         Is_Underline : Boolean)
      is
         Pos : constant Natural := Tui.Style.Named_Color'Pos (Name);
      begin
         if Is_Underline then
            Add ("58;5;" & Img (Pos));
         elsif Pos >= 8 then
            Add (Img (Base + 60 + (Pos - 8)));
         else
            Add (Img (Base + Pos));
         end if;
      end Add_Named;

      procedure Add_Color
        (C            : Tui.Style.Color;
         Base         : Natural;
         Is_Underline : Boolean)
      is
         Prefix : constant Natural :=
           (if Is_Underline then 58 else Base + 8);
      begin
         case C.Kind is
            when Tui.Style.Reset =>
               if Is_Underline then
                  Add ("59");
               else
                  Add (Img (Base + 9));
               end if;
            when Tui.Style.Named =>
               Add_Named (C.Name, Base, Is_Underline);
            when Tui.Style.Indexed =>
               Add (Img (Prefix) & ";5;" & Img (Natural (C.Index)));
            when Tui.Style.Rgb =>
               Add
                 (Img (Prefix) & ";2;" & Img (Natural (C.R)) & ";"
                  & Img (Natural (C.G)) & ";" & Img (Natural (C.B)));
         end case;
      end Add_Color;

      function Modifier_Code (M : Tui.Style.Modifier) return String is
      begin
         case M is
            when Tui.Style.Bold        => return "1";
            when Tui.Style.Dim         => return "2";
            when Tui.Style.Italic      => return "3";
            when Tui.Style.Underlined  => return "4";
            when Tui.Style.Slow_Blink  => return "5";
            when Tui.Style.Rapid_Blink => return "6";
            when Tui.Style.Reversed    => return "7";
            when Tui.Style.Hidden      => return "8";
            when Tui.Style.Crossed_Out => return "9";
         end case;
      end Modifier_Code;
   begin
      for M in Tui.Style.Modifier loop
         if Tui.Style.Has (S.Modifiers, M) then
            Add (Modifier_Code (M));
         end if;
      end loop;

      if S.Fg.Set then
         Add_Color (S.Fg.Value, 30, False);
      end if;
      if S.Bg.Set then
         Add_Color (S.Bg.Value, 40, False);
      end if;
      if S.Underline.Set then
         Add_Color (S.Underline.Value, 58, True);
      end if;

      if First then
         return "";
      end if;
      return ESC & "[" & To_String (Params) & "m";
   end Style_To_SGR;

   function CUP (Row, Col : Positive) return String is
   begin
      return ESC & "[" & Img (Natural (Row)) & ";"
        & Img (Natural (Col)) & "H";
   end CUP;

   function Move_To
     (X, Y : Tui.Geometry.Coordinate) return String
   is
      function One_Based
        (C : Tui.Geometry.Coordinate) return Positive
      is
        (if C = Tui.Geometry.Coordinate'Last then Positive'Last
         else Positive (Natural (C) + 1));
   begin
      return CUP (One_Based (Y), One_Based (X));
   end Move_To;

   function Clear_Region_Sequence (Kind : Clear_Type) return String is
   begin
      case Kind is
         when All_Screen     => return ESC & "[2J";
         when After_Cursor   => return ESC & "[0J";
         when Before_Cursor  => return ESC & "[1J";
         when Current_Line   => return ESC & "[2K";
         when Until_New_Line => return ESC & "[0K";
      end case;
   end Clear_Region_Sequence;

   procedure Emit (S : String);

   procedure Emit (S : String) is
      --  Raw byte stream: Ada.Text_IO.Put transcodes bytes over 127 when
      --  compiled with -gnatW8 (it would double-encode UTF-8 symbols).
      use Ada.Text_IO.Text_Streams;
      Out_Stream : constant Stream_Access :=
        Stream (Ada.Text_IO.Standard_Output);
   begin
      String'Write (Out_Stream, S);
   end Emit;

   overriding procedure Size
     (B : in out ANSI_Backend;
      R : out Tui.Geometry.Rect)
   is
      pragma Unreferenced (B);
   begin
      R := Tui.Posix.Termios.Window_Size;
   end Size;

   overriding procedure Draw
     (B       : in out ANSI_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector)
   is
      use Ada.Strings.Unbounded;
      pragma Unreferenced (B);
      Out_Buf : Unbounded_String := Null_Unbounded_String;
   begin
      for C of Changes loop
         declare
            Sym : constant String :=
              Tui.Buffer.Symbol_Strings.To_String (C.Value.Symbol);
         begin
            Append (Out_Buf, Move_To (C.X, C.Y));
            Append (Out_Buf, ESC & "[0m");
            Append (Out_Buf, Style_To_SGR (C.Value.Style));
            if Sym'Length = 0 then
               Append (Out_Buf, ' ');
            else
               Append (Out_Buf, Sym);
            end if;
         end;
      end loop;
      if Length (Out_Buf) > 0 then
         Emit (To_String (Out_Buf));
      end if;
   end Draw;

   overriding procedure Flush (B : in out ANSI_Backend) is
      pragma Unreferenced (B);
   begin
      Ada.Text_IO.Flush (Ada.Text_IO.Standard_Output);
   end Flush;

   overriding procedure Clear (B : in out ANSI_Backend) is
   begin
      Emit (ESC & "[2J" & ESC & "[1;1H");
      B.Tracked_Cursor := (X => 0, Y => 0);
   end Clear;

   overriding procedure Clear_Region
     (B    : in out ANSI_Backend;
      Kind : Clear_Type)
   is
      pragma Unreferenced (B);
   begin
      Emit (Clear_Region_Sequence (Kind));
   end Clear_Region;

   overriding procedure Enter_Alternate_Screen
     (B : in out ANSI_Backend)
   is
      pragma Unreferenced (B);
   begin
      Emit (ESC & "[?1049h");
   end Enter_Alternate_Screen;

   overriding procedure Leave_Alternate_Screen
     (B : in out ANSI_Backend)
   is
      pragma Unreferenced (B);
   begin
      Emit (ESC & "[?1049l");
   end Leave_Alternate_Screen;

   overriding procedure Hide_Cursor (B : in out ANSI_Backend) is
      pragma Unreferenced (B);
   begin
      Emit (ESC & "[?25l");
   end Hide_Cursor;

   overriding procedure Show_Cursor (B : in out ANSI_Backend) is
      pragma Unreferenced (B);
   begin
      Emit (ESC & "[?25h");
   end Show_Cursor;

   overriding procedure Set_Cursor_Position
     (B : in out ANSI_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate)
   is
   begin
      Emit (Move_To (X, Y));
      B.Tracked_Cursor := (X => X, Y => Y);
   end Set_Cursor_Position;

   overriding procedure Get_Cursor_Position
     (B : in out ANSI_Backend;
      P : out Cursor_Position)
   is
   begin
      P := B.Tracked_Cursor;
   end Get_Cursor_Position;

end Tui.Backends.ANSI;
