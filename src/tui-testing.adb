with Ada.Characters.Latin_1;
with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams;
with Ada.Streams.Stream_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Tui.Style;

package body Tui.Testing is

   use Ada.Strings.Unbounded;
   use type Ada.Streams.Stream_Element_Offset;
   use type Tui.Geometry.Coordinate;
   use type Tui.Style.Color_Kind;

   LF : constant Character := Ada.Characters.Latin_1.LF;

   Cell_Width  : constant Natural := 10;
   Cell_Height : constant Natural := 20;
   Font_Size   : constant Natural := 16;
   Default_Bg  : constant String := "#1e1e1e";
   Default_Fg  : constant String := "#cccccc";

   Ansi_16 : constant array (0 .. 15) of String (1 .. 7) :=
     ["#000000", "#800000", "#008000", "#808000",
      "#000080", "#800080", "#008080", "#c0c0c0",
      "#808080", "#ff0000", "#00ff00", "#ffff00",
      "#0000ff", "#ff00ff", "#00ffff", "#ffffff"];

   package String_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unbounded_String);

   function Blank_Cell return Tui.Buffer.Cell;

   function Img (N : Natural) return String;

   function Hex_Byte (N : Natural) return String;

   function Hex_Color (R, G, B : Natural) return String;

   function Indexed_Hex (I : Natural) return String;

   function Color_Hex
     (C       : Tui.Style.Color;
      Default : String) return String;

   procedure Resolve_Colors
     (S  : Tui.Style.Style;
      Fg : out Tui.Style.Color;
      Bg : out Tui.Style.Color);

   function Escape (S : String) return String;

   procedure Write_Raw (Path : String; Data : String);

   function Read_Raw (Path : String) return String;

   function Split_Lines (S : String) return String_Vectors.Vector;

   procedure Print_Diff
     (Path     : String;
      Expected : String;
      Actual   : String);

   function Blank_Cell return Tui.Buffer.Cell is
     ((Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (" "),
       Style  => Tui.Style.Default_Style,
       Skip   => False));

   function Render
     (Area : Tui.Geometry.Rect;
      Draw : access procedure (F : in out Tui.Terminal.Frame))
      return Tui.Buffer.Buffer
   is
      Local : aliased Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
   begin
      Tui.Buffer.Fill (Local, Blank_Cell);
      declare
         F : Tui.Terminal.Frame (B => Local'Access);
      begin
         Draw (F);
      end;
      return Local;
   end Render;

   function To_Text (B : Tui.Buffer.Buffer) return String is
      R      : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
      Result : Unbounded_String;
   begin
      if Tui.Geometry.Is_Empty (R) then
         return "";
      end if;
      for Row in R.Y .. Tui.Geometry.Bottom (R) - 1 loop
         declare
            Line : Unbounded_String;
         begin
            for Col in R.X .. Tui.Geometry.Right (R) - 1 loop
               declare
                  Cell : constant Tui.Buffer.Cell :=
                    Tui.Buffer.Get (B, Col, Row);
                  Sym : constant String :=
                    Tui.Buffer.Symbol_Strings.To_String (Cell.Symbol);
               begin
                  if not Cell.Skip then
                     if Sym'Length = 0 then
                        Append (Line, ' ');
                     else
                        Append (Line, Sym);
                     end if;
                  end if;
               end;
            end loop;
            declare
               S    : constant String := To_String (Line);
               Last : Natural := S'Last;
            begin
               while Last >= S'First and then S (Last) = ' ' loop
                  Last := Last - 1;
               end loop;
               if Last >= S'First then
                  Append (Result, S (S'First .. Last));
               end if;
               Append (Result, LF);
            end;
         end;
      end loop;
      return To_String (Result);
   end To_Text;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim
        (Natural'Image (N), Ada.Strings.Both));

   function Hex_Byte (N : Natural) return String is
      Hex_Digits : constant String := "0123456789abcdef";
      V          : constant Natural := N mod 256;
   begin
      return [Hex_Digits (V / 16 + 1), Hex_Digits (V mod 16 + 1)];
   end Hex_Byte;

   function Hex_Color (R, G, B : Natural) return String is
     ("#" & Hex_Byte (R) & Hex_Byte (G) & Hex_Byte (B));

   function Indexed_Hex (I : Natural) return String is
   begin
      if I < 16 then
         return Ansi_16 (I);
      elsif I < 232 then
         declare
            N     : constant Natural := I - 16;
            Steps : constant array (0 .. 5) of Natural :=
              [0, 95, 135, 175, 215, 255];
            R     : constant Natural := Steps (N / 36);
            G     : constant Natural := Steps ((N / 6) mod 6);
            B     : constant Natural := Steps (N mod 6);
         begin
            return Hex_Color (R, G, B);
         end;
      else
         declare
            V : constant Natural := 8 + 10 * (I - 232);
         begin
            return Hex_Color (V, V, V);
         end;
      end if;
   end Indexed_Hex;

   function Color_Hex
     (C       : Tui.Style.Color;
      Default : String) return String
   is
   begin
      case C.Kind is
         when Tui.Style.Reset =>
            return Default;
         when Tui.Style.Named =>
            return Ansi_16 (Tui.Style.Named_Color'Pos (C.Name));
         when Tui.Style.Indexed =>
            return Indexed_Hex (Natural (C.Index));
         when Tui.Style.Rgb =>
            return Hex_Color (Natural (C.R), Natural (C.G),
                              Natural (C.B));
      end case;
   end Color_Hex;

   procedure Resolve_Colors
     (S  : Tui.Style.Style;
      Fg : out Tui.Style.Color;
      Bg : out Tui.Style.Color)
   is
      F : constant Tui.Style.Color :=
        (if S.Fg.Set then S.Fg.Value else Tui.Style.Reset_Color);
      G : constant Tui.Style.Color :=
        (if S.Bg.Set then S.Bg.Value else Tui.Style.Reset_Color);
   begin
      if S.Modifiers (Tui.Style.Reversed) then
         Fg := G;
         Bg := F;
      else
         Fg := F;
         Bg := G;
      end if;
   end Resolve_Colors;

   function Escape (S : String) return String is
      Result : Unbounded_String;
   begin
      for Ch of S loop
         case Ch is
            when '&' =>
               Append (Result, "&amp;");
            when '<' =>
               Append (Result, "&lt;");
            when '>' =>
               Append (Result, "&gt;");
            when others =>
               Append (Result, Ch);
         end case;
      end loop;
      return To_String (Result);
   end Escape;

   function To_SVG (B : Tui.Buffer.Buffer) return String is
      R      : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
      W      : constant Natural :=
        Natural (R.Width) * Cell_Width;
      H      : constant Natural :=
        Natural (R.Height) * Cell_Height;
      Result : Unbounded_String;
   begin
      Append (Result,
        "<svg xmlns=""http://www.w3.org/2000/svg"" width=""" &
        Img (W) & """ height=""" & Img (H) & """ viewBox=""0 0 " &
        Img (W) & " " & Img (H) &
        """ font-family=""monospace"" font-size=""" &
        Img (Font_Size) & """>" & LF);
      Append (Result,
        "  <rect width=""" & Img (W) & """ height=""" & Img (H) &
        """ fill=""" & Default_Bg & """/>" & LF);
      for Row in R.Y .. Tui.Geometry.Bottom (R) - 1 loop
         for Col in R.X .. Tui.Geometry.Right (R) - 1 loop
            declare
               Cell : constant Tui.Buffer.Cell :=
                 Tui.Buffer.Get (B, Col, Row);
               Sym  : constant String :=
                 Tui.Buffer.Symbol_Strings.To_String (Cell.Symbol);
               Fg, Bg : Tui.Style.Color;
               X : constant Natural :=
                 Natural (Col - R.X) * Cell_Width;
               Y : constant Natural :=
                 Natural (Row - R.Y) * Cell_Height;
               Dec : Unbounded_String;
            begin
               Resolve_Colors (Cell.Style, Fg, Bg);
               if Bg.Kind /= Tui.Style.Reset then
                  Append (Result,
                    "  <rect x=""" & Img (X) & """ y=""" & Img (Y) &
                    """ width=""" & Img (Cell_Width) & """ height=""" &
                    Img (Cell_Height) & """ fill=""" &
                    Color_Hex (Bg, Default_Bg) & """/>" & LF);
               end if;
               if Sym'Length > 0 and then Sym /= " " then
                  Append (Result,
                    "  <text x=""" & Img (X) & """ y=""" &
                    Img (Y + 15) & """ fill=""" &
                    Color_Hex (Fg, Default_Fg) & """");
                  if Cell.Style.Modifiers (Tui.Style.Bold) then
                     Append (Result, " font-weight=""bold""");
                  end if;
                  if Cell.Style.Modifiers (Tui.Style.Italic) then
                     Append (Result, " font-style=""italic""");
                  end if;
                  if Cell.Style.Modifiers (Tui.Style.Dim) then
                     Append (Result, " opacity=""0.5""");
                  end if;
                  if Cell.Style.Modifiers (Tui.Style.Underlined) then
                     Append (Dec, "underline");
                  end if;
                  if Cell.Style.Modifiers (Tui.Style.Crossed_Out) then
                     if Length (Dec) > 0 then
                        Append (Dec, " ");
                     end if;
                     Append (Dec, "line-through");
                  end if;
                  if Length (Dec) > 0 then
                     Append (Result,
                       " text-decoration=""" & To_String (Dec) & """");
                  end if;
                  Append (Result, ">" & Escape (Sym) & "</text>" & LF);
               end if;
            end;
         end loop;
      end loop;
      Append (Result, "</svg>" & LF);
      return To_String (Result);
   end To_SVG;

   function Updating return Boolean is
   begin
      return Ada.Environment_Variables.Exists ("UPDATE_SNAPSHOTS")
        and then
          Ada.Environment_Variables.Value ("UPDATE_SNAPSHOTS") = "1";
   end Updating;

   procedure Write_Raw (Path : String; Data : String) is
      F : Ada.Streams.Stream_IO.File_Type;
   begin
      Ada.Streams.Stream_IO.Create
        (F, Ada.Streams.Stream_IO.Out_File, Path);
      if Data'Length > 0 then
         declare
            Buf : Ada.Streams.Stream_Element_Array (1 .. Data'Length);
         begin
            for I in Data'Range loop
               Buf (Ada.Streams.Stream_Element_Offset
                      (I - Data'First + 1)) :=
                 Ada.Streams.Stream_Element (Character'Pos (Data (I)));
            end loop;
            Ada.Streams.Stream_IO.Write (F, Buf);
         end;
      end if;
      Ada.Streams.Stream_IO.Close (F);
   exception
      when others =>
         if Ada.Streams.Stream_IO.Is_Open (F) then
            Ada.Streams.Stream_IO.Close (F);
         end if;
         raise;
   end Write_Raw;

   function Read_Raw (Path : String) return String is
      F  : Ada.Streams.Stream_IO.File_Type;
      Sz : Natural;
   begin
      Ada.Streams.Stream_IO.Open
        (F, Ada.Streams.Stream_IO.In_File, Path);
      Sz := Natural (Ada.Streams.Stream_IO.Size (F));
      declare
         Result : String (1 .. Sz);
         Buf    : Ada.Streams.Stream_Element_Array (1 .. 4096);
         Last   : Ada.Streams.Stream_Element_Offset;
         Pos    : Natural := 0;
      begin
         while Pos < Sz loop
            Ada.Streams.Stream_IO.Read (F, Buf, Last);
            exit when Last < Buf'First;
            for I in Buf'First .. Last loop
               exit when Pos >= Sz;
               Pos := Pos + 1;
               Result (Pos) :=
                 Character'Val (Natural (Buf (I)));
            end loop;
         end loop;
         Ada.Streams.Stream_IO.Close (F);
         return Result;
      end;
   exception
      when others =>
         if Ada.Streams.Stream_IO.Is_Open (F) then
            Ada.Streams.Stream_IO.Close (F);
         end if;
         raise;
   end Read_Raw;

   function Split_Lines (S : String) return String_Vectors.Vector is
      Result : String_Vectors.Vector;
      Start  : Natural;
   begin
      if S'Length = 0 then
         return Result;
      end if;
      Start := S'First;
      for I in S'Range loop
         if S (I) = LF then
            if I > Start then
               Result.Append
                 (To_Unbounded_String (S (Start .. I - 1)));
            else
               Result.Append (Null_Unbounded_String);
            end if;
            Start := I + 1;
         end if;
      end loop;
      if Start <= S'Last then
         Result.Append (To_Unbounded_String (S (Start .. S'Last)));
      end if;
      return Result;
   end Split_Lines;

   procedure Print_Diff
     (Path     : String;
      Expected : String;
      Actual   : String)
   is
      E         : constant String_Vectors.Vector := Split_Lines
        (Expected);
      A         : constant String_Vectors.Vector := Split_Lines
        (Actual);
      Max_Lines : constant Natural :=
        Natural'Max (Natural (E.Length), Natural (A.Length));
      Found     : Boolean := False;
   begin
      Ada.Text_IO.Put_Line ("snapshot mismatch: " & Path);
      for N in 1 .. Max_Lines loop
         declare
            Has_E  : constant Boolean :=
              N <= Natural (E.Length);
            Has_A  : constant Boolean :=
              N <= Natural (A.Length);
            E_Line : constant Unbounded_String :=
              (if Has_E then E.Element (N)
               else To_Unbounded_String ("<missing>"));
            A_Line : constant Unbounded_String :=
              (if Has_A then A.Element (N)
               else To_Unbounded_String ("<missing>"));
         begin
            if E_Line /= A_Line then
               Ada.Text_IO.Put_Line
                 ("  first differing line: " & Img (N));
               Ada.Text_IO.Put_Line
                 ("    expected: " & To_String (E_Line));
               Ada.Text_IO.Put_Line
                 ("    actual:   " & To_String (A_Line));
               Found := True;
               exit;
            end if;
         end;
      end loop;
      if not Found then
         Ada.Text_IO.Put_Line
           ("  bytes differ outside line content");
      end if;
      Ada.Text_IO.Put_Line ("  --- actual content ---");
      if Actual'Length = 0 then
         Ada.Text_IO.Put_Line ("  <empty>");
      else
         Ada.Text_IO.Put (Actual);
         if Actual (Actual'Last) /= LF then
            Ada.Text_IO.New_Line;
         end if;
      end if;
      Ada.Text_IO.Put_Line ("  --- end actual ---");
   end Print_Diff;

   procedure Check_Snapshot (Path : String; Actual : String) is
      Parent : constant String :=
        Ada.Directories.Containing_Directory (Path);
   begin
      if Updating then
         if Parent'Length > 0 and then Parent /= "."
           and then Parent /= ""
         then
            Ada.Directories.Create_Path (Parent);
         end if;
         Write_Raw (Path, Actual);
         return;
      end if;
      if not Ada.Directories.Exists (Path) then
         Ada.Text_IO.Put_Line ("snapshot missing: " & Path);
         Ada.Text_IO.Put_Line ("  --- actual content ---");
         if Actual'Length = 0 then
            Ada.Text_IO.Put_Line ("  <empty>");
         else
            Ada.Text_IO.Put (Actual);
            if Actual (Actual'Last) /= LF then
               Ada.Text_IO.New_Line;
            end if;
         end if;
         Ada.Text_IO.Put_Line ("  --- end actual ---");
         raise Snapshot_Mismatch with "missing snapshot: " & Path;
      end if;
      declare
         Expected : constant String := Read_Raw (Path);
      begin
         if Expected /= Actual then
            Print_Diff (Path, Expected, Actual);
            raise Snapshot_Mismatch with "snapshot mismatch: " & Path;
         end if;
      end;
   end Check_Snapshot;

end Tui.Testing;
