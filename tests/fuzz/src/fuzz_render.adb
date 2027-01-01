--  AFL++ harness for widgets and Buffer.Diff. Derives a buffer area,
--  a sub-area, styled text, and widget parameters from the input bytes,
--  renders each widget, and checks every diff coordinate is in bounds.

with Fuzz_Support;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;
with Tui.Wrap;
with Tui.Widgets;
with Tui.Widgets.Block;
with Tui.Widgets.Gauge;
with Tui.Widgets.LineGauge;
with Tui.Widgets.Paragraph;
with Tui.Widgets.Sparkline;
with Tui.Widgets.Tabs;

procedure Fuzz_Render is
   Data : constant String := Fuzz_Support.Read_Stdin;

   function Byte_At (Index : Natural; Default : Natural := 0) return Natural
   is (Fuzz_Support.Byte_At (Data, Index, Default));

   function Style_At (Index : Natural) return Tui.Style.Style
   is (Fuzz_Support.Style_From_Byte
         (Character'Val (Byte_At (Index) mod 256)));

   function Rect_Of
     (X, Y, W, H : Natural) return Tui.Geometry.Rect
   is ((X      => Tui.Geometry.Coordinate (X),
        Y      => Tui.Geometry.Coordinate (Y),
        Width  => Tui.Geometry.Coordinate (W),
        Height => Tui.Geometry.Coordinate (H)));

   function Derived_Block
     (Offset : Natural) return Tui.Widgets.Block.Block;

   function Derived_Block
     (Offset : Natural) return Tui.Widgets.Block.Block
   is
      Kind : constant Tui.Widgets.Block.Border_Kind :=
        Tui.Widgets.Block.Border_Kind'Val (Byte_At (Offset) mod 5);
      Sides : constant Tui.Widgets.Block.Borders :=
        (Top    => Byte_At (Offset + 1) mod 2 = 1,
         Bottom => Byte_At (Offset + 2) mod 2 = 1,
         Left   => Byte_At (Offset + 3) mod 2 = 1,
         Right  => Byte_At (Offset + 4) mod 2 = 1);
      Padding : constant Tui.Geometry.Margin :=
        (Horizontal => Byte_At (Offset + 5) mod 3,
         Vertical   => Byte_At (Offset + 6) mod 2);
      Top_Title : constant String :=
        Fuzz_Support.Cyclic (Data, Offset + 7, Byte_At (Offset + 8) mod 6);
      Bottom_Title : constant String :=
        Fuzz_Support.Cyclic (Data, Offset + 9, Byte_At (Offset + 10) mod 6);
      Title_Align : constant Tui.Text.Alignment :=
        Tui.Text.Alignment'Val (Byte_At (Offset + 11) mod 3);
   begin
      return Tui.Widgets.Block.Make
        (Kind         => Kind,
         Sides        => Sides,
         Padding      => Padding,
         Style        => Style_At (Offset + 12),
         Border_Style => Style_At (Offset + 13),
         Title_Style  => Style_At (Offset + 14),
         Top_Title    => Top_Title,
         Bottom_Title => Bottom_Title,
         Title_Align  => Title_Align);
   end Derived_Block;

   procedure Check_Diff
     (Previous, Current : Tui.Buffer.Buffer);

   procedure Check_Diff
     (Previous, Current : Tui.Buffer.Buffer)
   is
      Area    : constant Tui.Geometry.Rect := Tui.Buffer.Area (Current);
      Changes : constant Tui.Buffer.Change_Vectors.Vector :=
        Tui.Buffer.Diff (Previous, Current);
      Cells   : constant Natural :=
        Natural (Area.Width) * Natural (Area.Height);
   begin
      for C of Changes loop
         pragma Assert (Tui.Geometry.Contains (Area, C.X, C.Y));
      end loop;
      pragma Assert (Natural (Changes.Length) <= Cells);
      if Tui.Geometry.Is_Empty (Area) then
         pragma Assert (Changes.Is_Empty);
      end if;
   end Check_Diff;

   procedure Render_Check
     (W         : Tui.Widgets.Widget'Class;
      Buf_Area  : Tui.Geometry.Rect;
      Draw_Area : Tui.Geometry.Rect);

   procedure Render_Check
     (W         : Tui.Widgets.Widget'Class;
      Buf_Area  : Tui.Geometry.Rect;
      Draw_Area : Tui.Geometry.Rect)
   is
      Previous : constant Tui.Buffer.Buffer :=
        Tui.Buffer.Create (Buf_Area);
      Current  : Tui.Buffer.Buffer := Tui.Buffer.Create (Buf_Area);
   begin
      Tui.Widgets.Draw (W, Draw_Area, Current);
      Check_Diff (Previous, Current);
   end Render_Check;

   W  : constant Natural := Byte_At (0) mod 31;
   H  : constant Natural := Byte_At (1) mod 31;
   RX : constant Natural := Byte_At (2) mod (W + 1);
   RY : constant Natural := Byte_At (3) mod (H + 1);
   RW : constant Natural := Byte_At (4) mod (W - RX + 1);
   RH : constant Natural := Byte_At (5) mod (H - RY + 1);
   Buf_Area  : constant Tui.Geometry.Rect := Rect_Of (0, 0, W, H);
   Draw_Area : constant Tui.Geometry.Rect := Rect_Of (RX, RY, RW, RH);
   Text_Bytes : constant String :=
     (if Data'Length > 256
      then Data (Data'First + 256 .. Data'Last)
      else "");
begin
   --  Paragraph with styled spans and a derived block.
   declare
      Content : constant Tui.Text.Text :=
        Fuzz_Support.Styled_Text
          (Text_Bytes,
           Tui.Text.Alignment'Val (Byte_At (60) mod 3),
           Byte_At (61));
      P : Tui.Widgets.Paragraph.Paragraph :=
        Tui.Widgets.Paragraph.Make
          (Content            => Content,
           Style              => Style_At (62),
           Block              => Derived_Block (30),
           Wrap_Mode          =>
             Tui.Wrap.Wrap_Mode'Val (Byte_At (63) mod 3),
           Scroll_Row         => Byte_At (64),
           Scroll_Col         => Byte_At (65),
           Alignment          =>
             Tui.Text.Alignment'Val (Byte_At (66) mod 3),
           Override_Alignment => Byte_At (67) mod 2 = 1);
   begin
      P := Tui.Widgets.Paragraph.Set_Style (P, Style_At (68));
      P := Tui.Widgets.Paragraph.Set_Alignment
        (P, Tui.Text.Alignment'Val (Byte_At (69) mod 3));
      P := Tui.Widgets.Paragraph.Set_Scroll
        (P, Row => Byte_At (70), Col => Byte_At (71));
      Render_Check (P, Buf_Area, Draw_Area);
   end;

   --  Tabs built from byte-derived styled titles.
   declare
      Title_Count : constant Natural := Byte_At (80) mod 4;
      Titles : Tui.Widgets.Tabs.Title_Vectors.Vector;
   begin
      for I in 1 .. Title_Count loop
         Titles.Append
           (Fuzz_Support.Styled_Line
              (Fuzz_Support.Cyclic
                 (Data, 81 + I * 7, Byte_At (82 + I) mod 7),
               Byte_At (83 + I),
               Tui.Text.Alignment'Val (Byte_At (84 + I) mod 3)));
      end loop;
      declare
         T : Tui.Widgets.Tabs.Tabs :=
           Tui.Widgets.Tabs.Make
             (Titles          => Titles,
              Selected        => Byte_At (90),
              Style           => Style_At (91),
              Highlight_Style => Style_At (92),
              Divider         =>
                Fuzz_Support.Cyclic (Data, 93, Byte_At (94) mod 4),
              Padding_Left    =>
                Fuzz_Support.Cyclic (Data, 95, Byte_At (96) mod 3),
              Padding_Right   =>
                Fuzz_Support.Cyclic (Data, 97, Byte_At (98) mod 3),
              Block           => Derived_Block (100));
      begin
         if Byte_At (99) mod 2 = 1 then
            T := Tui.Widgets.Tabs.Clear_Selection (T);
         else
            T := Tui.Widgets.Tabs.Set_Selected (T, Byte_At (90));
         end if;
         Render_Check (T, Buf_Area, Draw_Area);
      end;
   end;

   --  Gauge with byte-derived ratio, label, glyphs and block.
   declare
      G : Tui.Widgets.Gauge.Gauge :=
        Tui.Widgets.Gauge.Make
          (Ratio       => (Float (Byte_At (110)) - 128.0) / 64.0,
           Label       =>
             Fuzz_Support.Cyclic (Data, 111, Byte_At (112) mod 8),
           Block       => Derived_Block (120),
           Style       => Style_At (140),
           Gauge_Style => Style_At (141),
           Label_Style => Style_At (142),
           Filled_Glyph =>
             Fuzz_Support.Cyclic (Data, 143, Byte_At (144) mod 4),
           Empty_Glyph =>
             Fuzz_Support.Cyclic (Data, 145, Byte_At (146) mod 4),
           Use_Unicode => Byte_At (147) mod 2 = 1);
   begin
      G := Tui.Widgets.Gauge.Set_Ratio
        (G, (Float (Byte_At (148)) - 128.0) / 64.0);
      if Byte_At (149) mod 2 = 1 then
         G := Tui.Widgets.Gauge.Clear_Label (G);
      end if;
      Render_Check (G, Buf_Area, Draw_Area);
   end;

   --  LineGauge.
   declare
      LG : Tui.Widgets.LineGauge.LineGauge :=
        Tui.Widgets.LineGauge.Make
          (Ratio          => (Float (Byte_At (150)) - 128.0) / 64.0,
           Label          =>
             Fuzz_Support.Cyclic (Data, 151, Byte_At (152) mod 8),
           Block          => Derived_Block (160),
           Style          => Style_At (180),
           Filled_Style   => Style_At (181),
           Unfilled_Style => Style_At (182),
           Filled_Symbol  =>
             Fuzz_Support.Cyclic (Data, 183, Byte_At (184) mod 4),
           Unfilled_Symbol =>
             Fuzz_Support.Cyclic (Data, 185, Byte_At (186) mod 4));
   begin
      LG := Tui.Widgets.LineGauge.Set_Label
        (LG, Fuzz_Support.Cyclic (Data, 187, Byte_At (188) mod 8));
      Render_Check (LG, Buf_Area, Draw_Area);
   end;

   --  Sparkline with present, absent and zero values.
   declare
      Count : constant Natural := Byte_At (190) mod 9;
      Values : Tui.Widgets.Sparkline.Value_Vectors.Vector;
   begin
      for I in 1 .. Count loop
         if Byte_At (191 + I) mod 4 = 0 then
            Values.Append (Tui.Widgets.Sparkline.No_Value);
         else
            Values.Append
              (Tui.Widgets.Sparkline.Value (Byte_At (200 + I) * 13));
         end if;
      end loop;
      declare
         SP : Tui.Widgets.Sparkline.Sparkline :=
           Tui.Widgets.Sparkline.Make
             (Values       => Values,
              Block        => Derived_Block (210),
              Style        => Style_At (230),
              Max          => Byte_At (231) * 7,
              Override_Max => Byte_At (232) mod 2 = 1,
              Absent_Glyph =>
                Fuzz_Support.Cyclic (Data, 233, Byte_At (234) mod 4),
              Absent_Style => Style_At (235),
              Direction    =>
                Tui.Widgets.Sparkline.Render_Direction'Val
                  (Byte_At (236) mod 2));
      begin
         SP := Tui.Widgets.Sparkline.Set_Direction
           (SP,
            Tui.Widgets.Sparkline.Render_Direction'Val
              (Byte_At (237) mod 2));
         Render_Check (SP, Buf_Area, Draw_Area);
      end;
   end;

   --  Standalone Block rendering.
   Render_Check (Derived_Block (240), Buf_Area, Draw_Area);
end Fuzz_Render;
