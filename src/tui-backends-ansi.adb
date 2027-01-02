with Ada.Text_IO;
with Ada.Text_IO.Text_Streams;
with Tui.Posix.Termios;

package body Tui.Backends.ANSI is

   use type Tui.Geometry.Coordinate;
   use type Tui.Style.Style;

   ESC : constant Character := ASCII.ESC;

   Max_SGR_Length : constant := 128;
   Max_CUP_Length : constant := 64;

   procedure Append
     (Buf : in out String;
      Pos : in out Natural;
      S   : String);

   procedure Append_Char
     (Buf : in out String;
      Pos : in out Natural;
      Ch  : Character);

   procedure Append_Image
     (Buf : in out String;
      Pos : in out Natural;
      N   : Natural);

   procedure Encode_SGR
     (S   : Tui.Style.Style;
      Buf : in out String;
      Pos : in out Natural;
      Any : out Boolean);

   procedure Append
     (Buf : in out String;
      Pos : in out Natural;
      S   : String)
   is
   begin
      pragma Assert (Pos + S'Length <= Buf'Last);
      if S'Length > 0 then
         Buf (Pos + 1 .. Pos + S'Length) := S;
         Pos := Pos + S'Length;
      end if;
   end Append;

   procedure Append_Char
     (Buf : in out String;
      Pos : in out Natural;
      Ch  : Character)
   is
   begin
      pragma Assert (Pos < Buf'Last);
      Pos := Pos + 1;
      Buf (Pos) := Ch;
   end Append_Char;

   procedure Append_Image
     (Buf : in out String;
      Pos : in out Natural;
      N   : Natural)
   is
      Img_Digits : String (1 .. 10);
      Last       : Natural := Img_Digits'Last;
      V          : Natural := N;
   begin
      loop
         Img_Digits (Last) :=
           Character'Val (Character'Pos ('0') + V mod 10);
         exit when V < 10;
         V := V / 10;
         Last := Last - 1;
      end loop;
      Append (Buf, Pos, Img_Digits (Last .. Img_Digits'Last));
   end Append_Image;

   procedure Encode_SGR
     (S   : Tui.Style.Style;
      Buf : in out String;
      Pos : in out Natural;
      Any : out Boolean)
   is
      Start_Pos : constant Natural := Pos;
      First     : Boolean := True;

      procedure Add_Char (Ch : Character);
      procedure Begin_Param;
      procedure Add_Modifier (M : Tui.Style.Modifier);
      procedure Add_Named
        (Name         : Tui.Style.Named_Color;
         Base         : Natural;
         Is_Underline : Boolean);
      procedure Add_Color
        (C            : Tui.Style.Color;
         Base         : Natural;
         Is_Underline : Boolean);

      procedure Add_Char (Ch : Character) is
      begin
         Append_Char (Buf, Pos, Ch);
      end Add_Char;

      procedure Begin_Param is
      begin
         if not First then
            Append_Char (Buf, Pos, ';');
         end if;
         First := False;
      end Begin_Param;

      procedure Add_Modifier (M : Tui.Style.Modifier) is
      begin
         Begin_Param;
         case M is
            when Tui.Style.Bold        => Add_Char ('1');
            when Tui.Style.Dim         => Add_Char ('2');
            when Tui.Style.Italic      => Add_Char ('3');
            when Tui.Style.Underlined  => Add_Char ('4');
            when Tui.Style.Slow_Blink  => Add_Char ('5');
            when Tui.Style.Rapid_Blink => Add_Char ('6');
            when Tui.Style.Reversed    => Add_Char ('7');
            when Tui.Style.Hidden      => Add_Char ('8');
            when Tui.Style.Crossed_Out => Add_Char ('9');
         end case;
      end Add_Modifier;

      procedure Add_Named
        (Name         : Tui.Style.Named_Color;
         Base         : Natural;
         Is_Underline : Boolean)
      is
         P : constant Natural := Tui.Style.Named_Color'Pos (Name);
      begin
         Begin_Param;
         if Is_Underline then
            Append (Buf, Pos, "58;5;");
            Append_Image (Buf, Pos, P);
         elsif P >= 8 then
            Append_Image (Buf, Pos, Base + 60 + (P - 8));
         else
            Append_Image (Buf, Pos, Base + P);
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
               Begin_Param;
               if Is_Underline then
                  Append (Buf, Pos, "59");
               else
                  Append_Image (Buf, Pos, Base + 9);
               end if;
            when Tui.Style.Named =>
               Add_Named (C.Name, Base, Is_Underline);
            when Tui.Style.Indexed =>
               Begin_Param;
               Append_Image (Buf, Pos, Prefix);
               Append (Buf, Pos, ";5;");
               Append_Image (Buf, Pos, Natural (C.Index));
            when Tui.Style.Rgb =>
               Begin_Param;
               Append_Image (Buf, Pos, Prefix);
               Append (Buf, Pos, ";2;");
               Append_Image (Buf, Pos, Natural (C.R));
               Add_Char (';');
               Append_Image (Buf, Pos, Natural (C.G));
               Add_Char (';');
               Append_Image (Buf, Pos, Natural (C.B));
         end case;
      end Add_Color;
   begin
      Add_Char (ESC);
      Add_Char ('[');
      for M in Tui.Style.Modifier loop
         if Tui.Style.Has (S.Modifiers, M) then
            Add_Modifier (M);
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
         Pos := Start_Pos;
         Any := False;
      else
         Add_Char ('m');
         Any := True;
      end if;
   end Encode_SGR;

   function Style_To_SGR (S : Tui.Style.Style) return String is
      Buf : String (1 .. Max_SGR_Length);
      Pos : Natural := 0;
      Any : Boolean;
   begin
      Encode_SGR (S, Buf, Pos, Any);
      if not Any then
         return "";
      end if;
      return Buf (1 .. Pos);
   end Style_To_SGR;

   function One_Based
     (C : Tui.Geometry.Coordinate) return Positive
   is
     (if C = Tui.Geometry.Coordinate'Last then Positive'Last
      else Positive (Natural (C) + 1));

   procedure Append_CUP
     (Buf      : in out String;
      Pos      : in out Natural;
      Row, Col : Positive);

   procedure Append_Move_To
     (Buf : in out String;
      Pos : in out Natural;
      X, Y : Tui.Geometry.Coordinate);

   procedure Append_CUP
     (Buf      : in out String;
      Pos      : in out Natural;
      Row, Col : Positive)
   is
   begin
      Append_Char (Buf, Pos, ESC);
      Append_Char (Buf, Pos, '[');
      Append_Image (Buf, Pos, Natural (Row));
      Append_Char (Buf, Pos, ';');
      Append_Image (Buf, Pos, Natural (Col));
      Append_Char (Buf, Pos, 'H');
   end Append_CUP;

   procedure Append_Move_To
     (Buf : in out String;
      Pos : in out Natural;
      X, Y : Tui.Geometry.Coordinate)
   is
   begin
      Append_CUP (Buf, Pos, One_Based (Y), One_Based (X));
   end Append_Move_To;

   function CUP (Row, Col : Positive) return String is
      Buf : String (1 .. Max_CUP_Length);
      Pos : Natural := 0;
   begin
      Append_CUP (Buf, Pos, Row, Col);
      return Buf (1 .. Pos);
   end CUP;

   function Move_To
     (X, Y : Tui.Geometry.Coordinate) return String
   is
      Buf : String (1 .. Max_CUP_Length);
      Pos : Natural := 0;
   begin
      Append_Move_To (Buf, Pos, X, Y);
      return Buf (1 .. Pos);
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
      pragma Unreferenced (B);
      Chunk        : String (1 .. 4096);
      Pos          : Natural := 0;
      Active_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Has_Style    : Boolean := False;
      Prev_X       : Tui.Geometry.Coordinate := 0;
      Prev_Y       : Tui.Geometry.Coordinate := 0;
      Has_Prev     : Boolean := False;

      procedure Flush_Out;
      procedure Reserve;
      function Has_Control (S : String) return Boolean;

      procedure Flush_Out is
      begin
         if Pos > 0 then
            Emit (Chunk (1 .. Pos));
            Pos := 0;
         end if;
      end Flush_Out;

      procedure Reserve is
      begin
         if Pos > Chunk'Last - 256 then
            Flush_Out;
         end if;
      end Reserve;

      function Has_Control (S : String) return Boolean is
      begin
         for Ch of S loop
            if Character'Pos (Ch) < 32
              or else Character'Pos (Ch) = 127
            then
               return True;
            end if;
         end loop;
         return False;
      end Has_Control;
   begin
      for C of Changes loop
         if not (Has_Prev
                 and then Prev_X < Tui.Geometry.Coordinate'Last
                 and then C.Y = Prev_Y
                 and then C.X = Prev_X + 1)
         then
            Reserve;
            Append_Move_To (Chunk, Pos, C.X, C.Y);
         end if;
         if not Has_Style or else C.Value.Style /= Active_Style then
            Reserve;
            Append_Char (Chunk, Pos, ESC);
            Append_Char (Chunk, Pos, '[');
            Append_Char (Chunk, Pos, '0');
            Append_Char (Chunk, Pos, 'm');
            declare
               Any : Boolean;
            begin
               Encode_SGR (C.Value.Style, Chunk, Pos, Any);
            end;
            Active_Style := C.Value.Style;
            Has_Style := True;
         end if;
         Reserve;
         declare
            Sym : constant String :=
              Tui.Buffer.Display_Symbol (C.Value);
         begin
            Append (Chunk, Pos, Sym);
            if Has_Control (Sym) then
               Has_Prev := False;
               Has_Style := False;
            else
               Prev_X := C.X;
               Prev_Y := C.Y;
               Has_Prev := True;
            end if;
         end;
      end loop;
      Flush_Out;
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
