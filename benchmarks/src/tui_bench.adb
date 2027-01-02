with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Tui.Backends;
with Tui.Backends.ANSI;
with Tui.Buffer;
with Tui.Canvas;
with Tui.Geometry;
with Tui.Style;
with Tui.Terminal;
with Tui.Testing;
with Tui.Text;
with Tui.Wrap;
with Tui.Widgets;
with Tui.Widgets.Paragraph;

procedure Tui_Bench is
   use Ada.Real_Time;
   use type Tui.Geometry.Coordinate;

   Sink : Long_Long_Integer := 0;

   type Bench_Action is access procedure;

   Modulus : constant Long_Long_Integer := 1_000_000_007;

   Area_80x24 : constant Tui.Geometry.Rect :=
     (X => 0, Y => 0, Width => 80, Height => 24);

   type Memory_Backend is new Tui.Backends.Backend with record
      Area   : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 80, Height => 24);
      Drawn  : Long_Long_Integer := 0;
   end record;

   overriding procedure Size
     (B : in out Memory_Backend;
      R : out Tui.Geometry.Rect);

   overriding procedure Draw
     (B       : in out Memory_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector);

   overriding procedure Flush (B : in out Memory_Backend);
   overriding procedure Clear (B : in out Memory_Backend);

   overriding procedure Clear_Region
     (B    : in out Memory_Backend;
      Kind : Tui.Backends.Clear_Type);

   overriding procedure Enter_Alternate_Screen
     (B : in out Memory_Backend);
   overriding procedure Leave_Alternate_Screen
     (B : in out Memory_Backend);
   overriding procedure Hide_Cursor (B : in out Memory_Backend);
   overriding procedure Show_Cursor (B : in out Memory_Backend);

   overriding procedure Set_Cursor_Position
     (B : in out Memory_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate);

   overriding procedure Get_Cursor_Position
     (B : in out Memory_Backend;
      P : out Tui.Backends.Cursor_Position);

   overriding procedure Size
     (B : in out Memory_Backend;
      R : out Tui.Geometry.Rect)
   is
   begin
      R := B.Area;
   end Size;

   overriding procedure Draw
     (B       : in out Memory_Backend;
      Changes : Tui.Buffer.Change_Vectors.Vector)
   is
   begin
      B.Drawn := B.Drawn + Long_Long_Integer (Natural (Changes.Length));
   end Draw;

   overriding procedure Flush (B : in out Memory_Backend) is
      pragma Unreferenced (B);
   begin
      null;
   end Flush;

   overriding procedure Clear (B : in out Memory_Backend) is
      pragma Unreferenced (B);
   begin
      null;
   end Clear;

   overriding procedure Clear_Region
     (B    : in out Memory_Backend;
      Kind : Tui.Backends.Clear_Type)
   is
      pragma Unreferenced (B, Kind);
   begin
      null;
   end Clear_Region;

   overriding procedure Enter_Alternate_Screen
     (B : in out Memory_Backend)
   is
      pragma Unreferenced (B);
   begin
      null;
   end Enter_Alternate_Screen;

   overriding procedure Leave_Alternate_Screen
     (B : in out Memory_Backend)
   is
      pragma Unreferenced (B);
   begin
      null;
   end Leave_Alternate_Screen;

   overriding procedure Hide_Cursor (B : in out Memory_Backend) is
      pragma Unreferenced (B);
   begin
      null;
   end Hide_Cursor;

   overriding procedure Show_Cursor (B : in out Memory_Backend) is
      pragma Unreferenced (B);
   begin
      null;
   end Show_Cursor;

   overriding procedure Set_Cursor_Position
     (B : in out Memory_Backend;
      X : Tui.Geometry.Coordinate;
      Y : Tui.Geometry.Coordinate)
   is
      pragma Unreferenced (B, X, Y);
   begin
      null;
   end Set_Cursor_Position;

   overriding procedure Get_Cursor_Position
     (B : in out Memory_Backend;
      P : out Tui.Backends.Cursor_Position)
   is
      pragma Unreferenced (B);
   begin
      P := (X => 0, Y => 0);
   end Get_Cursor_Position;

   Utf8_Sample : constant String :=
     "caf" & Character'Val (16#C3#) & Character'Val (16#A9#)
     & " " & Character'Val (16#E2#) & Character'Val (16#9C#)
     & Character'Val (16#93#) & " ok";

   Utf8_Span : constant Tui.Text.Span := Tui.Text.To_Span (Utf8_Sample);

   function Img (N : Long_Long_Integer) return String is
     (Ada.Strings.Fixed.Trim
        (Long_Long_Integer'Image (N), Ada.Strings.Both));

   function Mix
     (Acc   : Long_Long_Integer;
      Value : Long_Long_Integer) return Long_Long_Integer
   is ((Acc * 31 + Value) mod Modulus);

   function Blank_Cell return Tui.Buffer.Cell is
     ((Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String (" "),
       Style  => Tui.Style.Default_Style,
       Skip   => False));

   procedure Bench_Diff is
      Prev    : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_80x24);
      Cur     : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_80x24);
      Mark    : constant Tui.Buffer.Cell :=
        (Symbol => Tui.Buffer.Symbol_Strings.To_Bounded_String ("X"),
         Style  => Tui.Style.Default_Style,
         Skip   => False);
      Changes : Tui.Buffer.Change_Vectors.Vector;
      Acc     : Long_Long_Integer := 0;
   begin
      Tui.Buffer.Fill (Prev, Blank_Cell);
      Tui.Buffer.Fill (Cur, Blank_Cell);
      for I in 0 .. 9 loop
         Tui.Buffer.Set
           (Cur, Tui.Geometry.Coordinate (I * 7),
            Tui.Geometry.Coordinate (I mod 24), Mark);
      end loop;
      for I in 1 .. 2_000 loop
         Changes := Tui.Buffer.Diff (Prev, Cur);
         Acc := Mix (Acc, Long_Long_Integer (Natural (Changes.Length)));
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Diff;

   procedure Bench_Set_String is
      B        : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_80x24);
      Row_Text : constant String (1 .. 78) := (others => 'x');
      Acc      : Long_Long_Integer := 0;
      Y        : Tui.Geometry.Coordinate;
      Sym      : Tui.Buffer.Symbol_String;
   begin
      Tui.Buffer.Fill (B, Blank_Cell);
      for I in 1 .. 20_000 loop
         Y := Tui.Geometry.Coordinate (I mod 24);
         Tui.Buffer.Set_String (B, 0, Y, Row_Text);
         Sym := Tui.Buffer.Get (B, 0, Y).Symbol;
         Acc := Mix
           (Acc, Long_Long_Integer
              (Tui.Buffer.Symbol_Strings.Length (Sym)));
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Set_String;

   procedure Bench_Set_Span is
      B   : Tui.Buffer.Buffer := Tui.Buffer.Create (Area_80x24);
      Acc : Long_Long_Integer := 0;
      Y   : Tui.Geometry.Coordinate;
      Sym : Tui.Buffer.Symbol_String;
   begin
      Tui.Buffer.Fill (B, Blank_Cell);
      for I in 1 .. 20_000 loop
         Y := Tui.Geometry.Coordinate (I mod 24);
         Tui.Buffer.Set_Span (B, 0, Y, Utf8_Span);
         Sym := Tui.Buffer.Get (B, 0, Y).Symbol;
         Acc := Mix
           (Acc, Long_Long_Integer
              (Tui.Buffer.Symbol_Strings.Length (Sym)));
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Set_Span;

   procedure Bench_Draw_Line is
      Cv  : Tui.Canvas.Canvas := Tui.Canvas.Create (21, 78);
      Acc : Long_Long_Integer := 0;
   begin
      Tui.Canvas.Clear (Cv);
      for I in 1 .. 20_000 loop
         Tui.Canvas.Draw_Line (Cv, 0, 0, 155, 83);
         Acc := Mix
           (Acc, (if Tui.Canvas.Is_Set (Cv, 0, 0) then 1 else 0));
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Draw_Line;

   procedure Bench_To_Cell is
      Cv  : Tui.Canvas.Canvas := Tui.Canvas.Create (21, 78);
      Acc : Long_Long_Integer := 0;
   begin
      Tui.Canvas.Clear (Cv);
      Tui.Canvas.Draw_Line (Cv, 0, 0, 155, 83);
      for I in 1 .. 2_000 loop
         for Row in 1 .. 21 loop
            for Col in 1 .. 78 loop
               declare
                  Glyph : constant String := Tui.Canvas.To_Cell
                    (Cv, Tui.Canvas.Dot_Size (Row),
                     Tui.Canvas.Dot_Size (Col));
               begin
                  Acc := Mix
                    (Acc, Long_Long_Integer (Glyph'Length)
                       + Long_Long_Integer
                         (Character'Pos (Glyph (Glyph'First))));
               end;
            end loop;
         end loop;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_To_Cell;

   procedure Bench_Style_To_SGR is
      SGR_Style : constant Tui.Style.Style :=
        (Fg => Tui.Style.To_Optional (Tui.Style.Rgb (255, 128, 0)),
         Bg => Tui.Style.To_Optional (Tui.Style.Indexed (17)),
         Underline => Tui.Style.Default_Style.Underline,
         Modifiers =>
           Tui.Style.With_Modifier
             (Tui.Style.With_Modifier
                (Tui.Style.With_Modifier
                   (Tui.Style.No_Modifiers, Tui.Style.Bold),
                 Tui.Style.Italic),
              Tui.Style.Underlined));
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 50_000 loop
         declare
            S : constant String :=
              Tui.Backends.ANSI.Style_To_SGR (SGR_Style);
         begin
            Acc := Mix
              (Acc, Long_Long_Integer (S'Length)
                 + Long_Long_Integer
                   (Character'Pos (S (S'First))));
         end;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Style_To_SGR;

   --  Draws a box with a short label into F for the Testing.Render case.
   procedure Draw_Box (F : in out Tui.Terminal.Frame) is
      B    : Tui.Buffer.Buffer renames F.B.all;
      R    : constant Tui.Geometry.Rect := Tui.Buffer.Area (B);
      W    : constant Natural := Natural (R.Width);
      H    : constant Natural := Natural (R.Height);
      Top  : String (1 .. W) := [others => '-'];
      Side : String (1 .. W) := [others => ' '];
   begin
      Top (Top'First) := '+';
      Top (Top'Last) := '+';
      Side (Side'First) := '|';
      Side (Side'Last) := '|';
      Tui.Buffer.Set_String (B, R.X, R.Y, Top);
      for Row in 1 .. H - 2 loop
         Tui.Buffer.Set_String
           (B, R.X, Tui.Geometry.Coordinate (Natural (R.Y) + Row),
            Side);
      end loop;
      Tui.Buffer.Set_String
        (B, R.X, Tui.Geometry.Coordinate (Natural (R.Y) + H - 1), Top);
      Tui.Buffer.Set_String
        (B, Tui.Geometry.Coordinate (Natural (R.X) + 2),
         Tui.Geometry.Coordinate (Natural (R.Y) + 2),
         "tui benchmark box and text");
   end Draw_Box;

   Wrap_Sample : constant String :=
     "the quick brown fox jumps over the lazy dog "
     & "pack my box with five dozen liquor jugs "
     & "sphinx of black quartz judge my vow "
     & "how vexingly quick daft zebras jump";

   procedure Bench_Wrap_Line is
      L   : constant Tui.Text.Line := Tui.Text.To_Line (Wrap_Sample);
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 5_000 loop
         declare
            Wrapped : constant Tui.Text.Line_Vectors.Vector :=
              Tui.Wrap.Wrap_Line (L, 20, Tui.Wrap.Trim);
         begin
            Acc := Mix (Acc, Long_Long_Integer (Natural (Wrapped.Length)));
         end;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Wrap_Line;

   procedure Bench_Terminal_Draw is
      Backend : aliased Memory_Backend;
      Term    : Tui.Terminal.Terminal :=
        Tui.Terminal.Create
          (Backend'Unchecked_Access, Raw_Mode => False);
      Acc     : Long_Long_Integer := 0;
   begin
      for I in 1 .. 2_000 loop
         Term.Draw (Draw_Box'Access);
         Acc := Mix (Acc, Backend.Drawn);
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Terminal_Draw;

   Paragraph_Area : constant Tui.Geometry.Rect :=
     (X => 0, Y => 0, Width => 60, Height => 8);

   Paragraph_Content : constant Tui.Text.Text :=
     Tui.Text.To_Text (Wrap_Sample & " " & Wrap_Sample);

   Wrapped_Paragraph : constant Tui.Widgets.Paragraph.Paragraph :=
     Tui.Widgets.Paragraph.Make
       (Content   => Paragraph_Content,
        Wrap_Mode => Tui.Wrap.Trim);

   procedure Draw_Wrapped (F : in out Tui.Terminal.Frame) is
      B : Tui.Buffer.Buffer renames F.B.all;
      R : constant Tui.Geometry.Rect := Tui.Terminal.Area (F);
   begin
      Tui.Widgets.Draw (Wrapped_Paragraph, R, B);
   end Draw_Wrapped;

   procedure Bench_Paragraph_Wrapped is
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 1_000 loop
         declare
            B : constant Tui.Buffer.Buffer :=
              Tui.Testing.Render (Paragraph_Area, Draw_Wrapped'Access);
         begin
            Acc := Mix
              (Acc, Long_Long_Integer
                 (Tui.Buffer.Symbol_Strings.Length
                    (Tui.Buffer.Get (B, 0, 0).Symbol)));
         end;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Paragraph_Wrapped;

   procedure Bench_Render is
      B   : Tui.Buffer.Buffer;
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 1_000 loop
         B := Tui.Testing.Render (Area_80x24, Draw_Box'Access);
         Acc := Mix
           (Acc, Long_Long_Integer
              (Tui.Buffer.Symbol_Strings.Length
                 (Tui.Buffer.Get (B, 0, 0).Symbol)));
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_Render;

   procedure Bench_To_Text is
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area_80x24, Draw_Box'Access);
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 1_000 loop
         declare
            T : constant String := Tui.Testing.To_Text (B);
         begin
            Acc := Mix
              (Acc, Long_Long_Integer (T'Length)
                 + Long_Long_Integer
                   (Character'Pos (T (T'First))));
         end;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_To_Text;

   procedure Bench_To_SVG is
      B : constant Tui.Buffer.Buffer :=
        Tui.Testing.Render (Area_80x24, Draw_Box'Access);
      Acc : Long_Long_Integer := 0;
   begin
      for I in 1 .. 20 loop
         declare
            S : constant String := Tui.Testing.To_SVG (B);
         begin
            Acc := Mix
              (Acc, Long_Long_Integer (S'Length)
                 + Long_Long_Integer
                   (Character'Pos (S (S'First))));
         end;
      end loop;
      Sink := Mix (Sink, Acc);
   end Bench_To_SVG;

   procedure Measure
     (Name       : String;
      Iterations : Positive;
      Action     : Bench_Action)
   is
      Best     : Time_Span := Time_Span_Zero;
      Elapsed  : Time_Span;
      Total_Ns : Long_Long_Integer;
      Ns_Op    : Long_Long_Integer;
      Ops_Sec  : Long_Long_Integer;
   begin
      Action.all;
      for Run in 1 .. 3 loop
         declare
            Start : constant Time := Clock;
         begin
            Action.all;
            Elapsed := Clock - Start;
         end;
         if Best = Time_Span_Zero or else Elapsed < Best then
            Best := Elapsed;
         end if;
      end loop;
      Total_Ns := Long_Long_Integer (To_Duration (Best) * 1.0E9);
      if Total_Ns < 1 then
         Total_Ns := 1;
      end if;
      Ns_Op := Total_Ns / Long_Long_Integer (Iterations);
      if Ns_Op < 1 then
         Ns_Op := 1;
      end if;
      Ops_Sec := Long_Long_Integer (Iterations) * 1_000_000_000
        / Total_Ns;
      Ada.Text_IO.Put_Line
        ("| " & Name & " | " & Img (Long_Long_Integer (Iterations))
         & " | " & Img (Ns_Op) & " | " & Img (Ops_Sec) & " |");
   end Measure;

begin
   Ada.Text_IO.Put_Line ("| Benchmark | Iterations | ns/op | ops/sec |");
   Ada.Text_IO.Put_Line ("| --- | ---: | ---: | ---: |");
   Measure
     ("Buffer.Diff 80x24 (10 changed)", 2_000, Bench_Diff'Access);
   Measure
     ("Buffer.Set_String row (78 cells)", 20_000,
      Bench_Set_String'Access);
   Measure
     ("Buffer.Set_Span UTF-8 row", 20_000, Bench_Set_Span'Access);
   Measure
     ("Canvas.Draw_Line diagonal (78x21)", 20_000,
      Bench_Draw_Line'Access);
   Measure
     ("Canvas.To_Cell full grid (78x21)", 2_000,
      Bench_To_Cell'Access);
   Measure
     ("ANSI.Style_To_SGR (fg/bg/mods)", 50_000,
      Bench_Style_To_SGR'Access);
   Measure
     ("Wrap.Wrap_Line 200 chars width 20", 5_000,
      Bench_Wrap_Line'Access);
   Measure
     ("Terminal.Draw 80x24 frame (memory)", 2_000,
      Bench_Terminal_Draw'Access);
   Measure
     ("Paragraph wrapped render 60x8", 1_000,
      Bench_Paragraph_Wrapped'Access);
   Measure
     ("Testing.Render 80x24 box+text", 1_000, Bench_Render'Access);
   Measure
     ("Testing.To_Text 80x24", 1_000, Bench_To_Text'Access);
   Measure
     ("Testing.To_SVG 80x24", 20, Bench_To_SVG'Access);
   Ada.Text_IO.Put_Line
     (Ada.Text_IO.Standard_Error,
      "sink: " & Img (Sink));
end Tui_Bench;
