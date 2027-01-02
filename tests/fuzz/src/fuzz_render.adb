--  AFL++ harness for widgets and Buffer.Diff. Derives a buffer area,
--  a sub-area, styled text, and widget parameters from the input bytes,
--  renders each widget, and checks every diff coordinate is in bounds.

with Fuzz_Support;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Layout;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;
with Tui.Wrap;
with Tui.Widgets;
with Tui.Widgets.Block;
with Tui.Widgets.Chart;
with Tui.Widgets.Gauge;
with Tui.Widgets.LineGauge;
with Tui.Widgets.List;
with Tui.Widgets.Paragraph;
with Tui.Widgets.Scrollbar;
with Tui.Widgets.Sparkline;
with Tui.Widgets.State;
with Tui.Widgets.Table;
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
        Tui.Widgets.Block.Border_Kind'Val
          (Byte_At (Offset) mod
             (Tui.Widgets.Block.Border_Kind'Pos
                (Tui.Widgets.Block.Custom) + 1));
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
      Border_Set : constant Tui.Symbols.Border_Set :=
        (case Byte_At (Offset + 15) mod 4 is
            when 0 => Tui.Symbols.Border_Quadrant_Inside,
            when 1 => Tui.Symbols.Border_Light_Double_Dashed,
            when 2 => Tui.Symbols.Border_Empty,
            when others => Tui.Symbols.Border_Quadrant_Outside);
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
         Title_Align  => Title_Align,
         Border_Set   => Border_Set);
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

   procedure Stateful_Check
     (W         : Tui.Widgets.StatefulWidget'Class;
      State     : in out Tui.Widgets.Widget_State'Class;
      Buf_Area  : Tui.Geometry.Rect;
      Draw_Area : Tui.Geometry.Rect);

   procedure Stateful_Check
     (W         : Tui.Widgets.StatefulWidget'Class;
      State     : in out Tui.Widgets.Widget_State'Class;
      Buf_Area  : Tui.Geometry.Rect;
      Draw_Area : Tui.Geometry.Rect)
   is
      Previous : constant Tui.Buffer.Buffer :=
        Tui.Buffer.Create (Buf_Area);
      Current  : Tui.Buffer.Buffer := Tui.Buffer.Create (Buf_Area);
   begin
      Tui.Widgets.Draw (W, Draw_Area, Current, State);
      Check_Diff (Previous, Current);
   end Stateful_Check;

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

   --  List stateless and stateful with derived items, block and state.
   declare
      Items : Tui.Widgets.List.Item_Vectors.Vector;
      Count : constant Natural := Byte_At (500) mod 5;
   begin
      for I in 1 .. Count loop
         declare
            Content : constant String :=
              Fuzz_Support.Cyclic
                (Data, 501 + I * 5, Byte_At (502 + I) mod 10);
            Txt : constant Tui.Text.Text :=
              (if Byte_At (503 + I) mod 2 = 0
               then Tui.Text.To_Text
                 (Content,
                  Tui.Text.Alignment'Val (Byte_At (504 + I) mod 3))
               else Fuzz_Support.Styled_Text
                 (Content,
                  Tui.Text.Alignment'Val (Byte_At (504 + I) mod 3),
                  Byte_At (505 + I)));
         begin
            Items.Append
              (Tui.Widgets.List.New_Item (Txt, Style_At (506 + I)));
         end;
      end loop;
      declare
         L : constant Tui.Widgets.List.List :=
           Tui.Widgets.List.Make
             (Items => Items,
              Style => Style_At (511),
              Block => Derived_Block (512),
              Highlight_Style => Style_At (532),
              Highlight_Symbol =>
                Fuzz_Support.Cyclic
                  (Data, 533, Byte_At (534) mod 4),
              Repeat_Highlight_Symbol => Byte_At (535) mod 2 = 1,
              Highlight_Spacing =>
                Tui.Widgets.Highlight_Spacing'Val
                  (Byte_At (536) mod 3),
              Direction =>
                Tui.Widgets.List.List_Direction'Val
                  (Byte_At (537) mod 2));
         St : Tui.Widgets.State.List_State;
      begin
         if Byte_At (538) mod 2 = 1 then
            Tui.Widgets.State.Set_Selected (St, Byte_At (539));
         else
            Tui.Widgets.State.Set_Offset (St, Byte_At (539));
         end if;
         Stateful_Check (L, St, Buf_Area, Draw_Area);
         Render_Check (L, Buf_Area, Draw_Area);
      end;
   end;

   --  Table with derived rows, cells, spans, header/footer and state.
   declare
      Rows : Tui.Widgets.Table.Row_Vectors.Vector;
      Row_Count : constant Natural := Byte_At (540) mod 4;
   begin
      for R in 1 .. Row_Count loop
         declare
            Cells : Tui.Widgets.Table.Cell_Vectors.Vector;
            Cell_Count : constant Natural :=
              Byte_At (541 + R) mod 4;
         begin
            for C in 1 .. Cell_Count loop
               declare
                  Content : constant String :=
                    Fuzz_Support.Cyclic
                      (Data, 550 + R * 13 + C * 3,
                       Byte_At (542 + R * 5 + C) mod 8);
               begin
                  Cells.Append
                    (Tui.Widgets.Table.Make_Cell
                       (Content => Fuzz_Support.Styled_Text
                          (Content,
                           Tui.Text.Alignment'Val
                             (Byte_At (543 + R * 5 + C) mod 3),
                           Byte_At (544 + R * 5 + C)),
                        Style => Style_At (545 + R * 3 + C),
                        Column_Span =>
                          Byte_At (546 + R * 3 + C) mod 3));
               end;
            end loop;
            Rows.Append
              (Tui.Widgets.Table.Make_Row
                 (Cells => Cells,
                  Height => Positive
                    (1 + Byte_At (547 + R) mod 3),
                  Top_Margin => Byte_At (548 + R) mod 2,
                  Bottom_Margin => Byte_At (549 + R) mod 2,
                  Style => Style_At (560 + R)));
         end;
      end loop;
      declare
         T : Tui.Widgets.Table.Table :=
           Tui.Widgets.Table.Make
             (Rows => Rows,
              Column_Spacing => Byte_At (570) mod 3,
              Block => Derived_Block (571),
              Style => Style_At (591),
              Header_Style => Style_At (592),
              Footer_Style => Style_At (593),
              Row_Highlight_Style => Style_At (594),
              Column_Highlight_Style => Style_At (595),
              Cell_Highlight_Style => Style_At (596),
              Highlight_Symbol =>
                Fuzz_Support.Cyclic
                  (Data, 597, Byte_At (598) mod 4),
              Highlight_Spacing =>
                Tui.Widgets.Highlight_Spacing'Val
                  (Byte_At (599) mod 3),
              Flex_Mode =>
                Tui.Layout.Flex'Val (Byte_At (600) mod 7));
         St : Tui.Widgets.State.Table_State;
      begin
         if Byte_At (601) mod 2 = 1 then
            declare
               Header_Cells : Tui.Widgets.Table.Cell_Vectors.Vector;
               Footer_Cells : Tui.Widgets.Table.Cell_Vectors.Vector;
            begin
               Header_Cells.Append
                 (Tui.Widgets.Table.Make_Cell
                    ("H", Style_At (602)));
               Footer_Cells.Append
                 (Tui.Widgets.Table.Make_Cell
                    ("F", Style_At (603)));
               if Byte_At (604) mod 2 = 1 then
                  T := Tui.Widgets.Table.Set_Header
                    (T, Tui.Widgets.Table.Make_Row
                       (Cells => Header_Cells, Height => 1));
               end if;
               if Byte_At (605) mod 2 = 1 then
                  T := Tui.Widgets.Table.Set_Footer
                    (T, Tui.Widgets.Table.Make_Row
                       (Cells => Footer_Cells, Height => 1));
               end if;
            end;
         end if;
         if Byte_At (606) mod 2 = 1 then
            Tui.Widgets.State.Select_Row (St, Byte_At (607));
         end if;
         if Byte_At (608) mod 2 = 1 then
            Tui.Widgets.State.Select_Column (St, Byte_At (609));
         end if;
         Tui.Widgets.State.Set_Offset (St, Byte_At (610));
         Stateful_Check (T, St, Buf_Area, Draw_Area);
         Render_Check (T, Buf_Area, Draw_Area);
      end;
   end;

   --  Scrollbar over all orientations, symbol states and part styles.
   declare
      Orientation : constant
        Tui.Widgets.Scrollbar.Scrollbar_Orientation :=
          Tui.Widgets.Scrollbar.Scrollbar_Orientation'Val
            (Byte_At (620) mod 4);
      SB : Tui.Widgets.Scrollbar.Scrollbar :=
        Tui.Widgets.Scrollbar.Make (Orientation);
      St : Tui.Widgets.State.Scrollbar_State;
   begin
      SB := Tui.Widgets.Scrollbar.Set_Thumb_Symbol
        (SB, Fuzz_Support.Cyclic
           (Data, 621, Byte_At (622) mod 4));
      if Byte_At (623) mod 2 = 1 then
         SB := Tui.Widgets.Scrollbar.Set_Track_Symbol
           (SB, Fuzz_Support.Cyclic
              (Data, 624, Byte_At (625) mod 4));
      else
         SB := Tui.Widgets.Scrollbar.Clear_Track_Symbol (SB);
      end if;
      if Byte_At (626) mod 2 = 1 then
         SB := Tui.Widgets.Scrollbar.Clear_Begin_Symbol (SB);
      else
         SB := Tui.Widgets.Scrollbar.Set_Begin_Symbol
           (SB, Fuzz_Support.Cyclic
              (Data, 627, Byte_At (628) mod 4));
      end if;
      if Byte_At (629) mod 2 = 1 then
         SB := Tui.Widgets.Scrollbar.Clear_End_Symbol (SB);
      else
         SB := Tui.Widgets.Scrollbar.Set_End_Symbol
           (SB, Fuzz_Support.Cyclic
              (Data, 630, Byte_At (631) mod 4));
      end if;
      SB := Tui.Widgets.Scrollbar.Set_Style
        (SB, Style_At (632));
      SB := Tui.Widgets.Scrollbar.Set_Thumb_Style
        (SB, Style_At (633));
      SB := Tui.Widgets.Scrollbar.Set_Track_Style
        (SB, Style_At (634));
      SB := Tui.Widgets.Scrollbar.Set_Begin_Style
        (SB, Style_At (635));
      SB := Tui.Widgets.Scrollbar.Set_End_Style
        (SB, Style_At (636));
      Tui.Widgets.State.Set_Content_Length
        (St, Byte_At (637) * 5);
      Tui.Widgets.State.Set_Position (St, Byte_At (638));
      Tui.Widgets.State.Set_Viewport_Length
        (St, Byte_At (639) * 2);
      Stateful_Check (SB, St, Buf_Area, Draw_Area);
   end;

   --  Chart with derived datasets, axes, labels, legend and block.
   declare
      Datasets : Tui.Widgets.Chart.Dataset_Vectors.Vector;
      D_Count : constant Natural := Byte_At (640) mod 3;
   begin
      for D in 1 .. D_Count loop
         declare
            Set : Tui.Widgets.Chart.Dataset :=
              Tui.Widgets.Chart.Make_Dataset
                (Name => Fuzz_Support.Cyclic
                   (Data, 641 + D * 3, Byte_At (642 + D) mod 5),
                 Kind => Tui.Widgets.Chart.Graph_Type'Val
                   (Byte_At (643 + D) mod 4),
                 Mark => Tui.Widgets.Chart.Marker'Val
                   (Byte_At (644 + D) mod 6),
                 Style => Style_At (645 + D),
                 Fill_To_Y =>
                   (Float (Byte_At (646 + D)) - 128.0) / 16.0);
            P_Count : constant Natural :=
              Byte_At (647 + D) mod 5;
         begin
            for P in 1 .. P_Count loop
               Set := Tui.Widgets.Chart.Add_Point
                 (Set,
                  X => (Float (Byte_At (650 + D * 9 + P * 2))
                        - 128.0) / 16.0,
                  Y => (Float (Byte_At (651 + D * 9 + P * 2))
                        - 128.0) / 16.0);
            end loop;
            Datasets.Append (Set);
         end;
      end loop;
      declare
         X_Axis : Tui.Widgets.Chart.Axis :=
           Tui.Widgets.Chart.Make_Axis
             (Title => Fuzz_Support.Cyclic
                (Data, 680, Byte_At (681) mod 5),
              Has_Bounds => Byte_At (682) mod 2 = 1,
              Min => (Float (Byte_At (683)) - 128.0) / 8.0,
              Max => (Float (Byte_At (684)) - 128.0) / 8.0,
              Label_Alignment => Tui.Text.Alignment'Val
                (Byte_At (685) mod 3),
              Style => Style_At (686));
         Y_Axis : Tui.Widgets.Chart.Axis :=
           Tui.Widgets.Chart.Make_Axis
             (Title => Fuzz_Support.Cyclic
                (Data, 687, Byte_At (688) mod 5),
              Has_Bounds => Byte_At (689) mod 2 = 1,
              Min => (Float (Byte_At (690)) - 128.0) / 8.0,
              Max => (Float (Byte_At (691)) - 128.0) / 8.0,
              Label_Alignment => Tui.Text.Alignment'Val
                (Byte_At (692) mod 3),
              Style => Style_At (693));
         C : Tui.Widgets.Chart.Chart :=
           Tui.Widgets.Chart.Make
             (Datasets => Datasets,
              X_Axis => X_Axis,
              Y_Axis => Y_Axis,
              Block => Derived_Block (694),
              Style => Style_At (714),
              Legend => Tui.Widgets.Chart.Legend_Position'Val
                (Byte_At (715) mod 8),
              Hidden_Legend => Byte_At (716) mod 2 = 1);
      begin
         for I in 1 .. 2 loop
            X_Axis := Tui.Widgets.Chart.Add_Label
              (X_Axis, Fuzz_Support.Cyclic
                 (Data, 717 + I * 2, Byte_At (718 + I) mod 3));
            Y_Axis := Tui.Widgets.Chart.Add_Label
              (Y_Axis, Fuzz_Support.Cyclic
                 (Data, 719 + I * 2, Byte_At (720 + I) mod 3));
         end loop;
         C := Tui.Widgets.Chart.Set_X_Axis (C, X_Axis);
         C := Tui.Widgets.Chart.Set_Y_Axis (C, Y_Axis);
         C := Tui.Widgets.Chart.Set_Legend_Position
           (C, Tui.Widgets.Chart.Legend_Position'Val
             (Byte_At (721) mod 8));
         Render_Check (C, Buf_Area, Draw_Area);
      end;
   end;

   --  Standalone Block rendering including custom border sets.
   Render_Check (Derived_Block (240), Buf_Area, Draw_Area);
end Fuzz_Render;
