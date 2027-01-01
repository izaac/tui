with AUnit.Test_Cases;
with Test_ANSI;
with Test_Block;
with Test_Buffer;
with Test_Canvas;
with Test_Chart;
with Test_Gauge;
with Test_Geometry;
with Test_Input;
with Test_Layout;
with Test_LineGauge;
with Test_List;
with Test_Math;
with Test_Paragraph;
with Test_Sparkline;
with Test_Scrollbar;
with Test_State;
with Test_Style;
with Test_Symbols;
with Test_Table;
with Test_Tabs;
with Test_Terminal;
with Test_Testing;
with Test_Text;
with Test_Tui;
with Test_Unicode;
with Test_Wrap;

package body Test_Suite is
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Ret : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
      Tui_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Tui.Test_Case;
      Style_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Style.Test_Case;
      Text_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Text.Test_Case;
      Buffer_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Buffer.Test_Case;
      Geometry_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Geometry.Test_Case;
      Layout_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Layout.Test_Case;
      Math_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Math.Test_Case;
      ANSI_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_ANSI.Test_Case;
      Canvas_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Canvas.Test_Case;
      Chart_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Chart.Test_Case;
      Symbols_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Symbols.Test_Case;
      Testing_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Testing.Test_Case;
      Block_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Block.Test_Case;
      Unicode_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Unicode.Test_Case;
      Wrap_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Wrap.Test_Case;
      Paragraph_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Paragraph.Test_Case;
      Tabs_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Tabs.Test_Case;
      Gauge_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Gauge.Test_Case;
      LineGauge_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_LineGauge.Test_Case;
      Sparkline_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Sparkline.Test_Case;
      Scrollbar_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Scrollbar.Test_Case;
      State_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_State.Test_Case;
      List_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_List.Test_Case;
      Table_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Table.Test_Case;
      Input_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Input.Test_Case;
      Terminal_Case : constant AUnit.Test_Cases.Test_Case_Access :=
        new Test_Terminal.Test_Case;
   begin
      Ret.Add_Test (Tui_Case);
      Ret.Add_Test (Style_Case);
      Ret.Add_Test (Text_Case);
      Ret.Add_Test (Buffer_Case);
      Ret.Add_Test (Geometry_Case);
      Ret.Add_Test (Layout_Case);
      Ret.Add_Test (Math_Case);
      Ret.Add_Test (ANSI_Case);
      Ret.Add_Test (Canvas_Case);
      Ret.Add_Test (Chart_Case);
      Ret.Add_Test (Symbols_Case);
      Ret.Add_Test (Testing_Case);
      Ret.Add_Test (Block_Case);
      Ret.Add_Test (Unicode_Case);
      Ret.Add_Test (Wrap_Case);
      Ret.Add_Test (Paragraph_Case);
      Ret.Add_Test (Tabs_Case);
      Ret.Add_Test (Gauge_Case);
      Ret.Add_Test (LineGauge_Case);
      Ret.Add_Test (Sparkline_Case);
      Ret.Add_Test (Scrollbar_Case);
      Ret.Add_Test (State_Case);
      Ret.Add_Test (List_Case);
      Ret.Add_Test (Table_Case);
      Ret.Add_Test (Input_Case);
      Ret.Add_Test (Terminal_Case);
      return Ret;
   end Suite;
end Test_Suite;
