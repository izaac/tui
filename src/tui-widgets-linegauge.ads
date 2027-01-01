--  LineGauge: single-row progress line with a left-aligned label and an
--  optional block. Ratio is clamped to 0.0 .. 1.0 at render time (NaN maps
--  to 0). The default label is the percentage padded to three digits before
--  the percent sign, matching ratatui's line gauge. The label and line are
--  drawn on the top inner row only. The label is followed by one blank cell,
--  then the line fills the rest of that row using the filled and unfilled
--  symbols and styles.

with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Widgets.Block;

package Tui.Widgets.LineGauge is

   Default_Filled_Symbol : constant String :=
     Tui.Symbols.UTF8 (16#2501#);
   Default_Unfilled_Symbol : constant String :=
     Tui.Symbols.UTF8 (16#2500#);

   type LineGauge is new Widget with private;

   function Make
     (Ratio        : Float := 0.0;
      Label        : String := "";
      Block        : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Unfilled_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Symbol : String := Default_Filled_Symbol;
      Unfilled_Symbol : String := Default_Unfilled_Symbol) return LineGauge;

   function Set_Ratio
     (Self : LineGauge; Ratio : Float) return LineGauge;
   function Set_Label
     (Self : LineGauge; Label : String) return LineGauge;
   function Clear_Label (Self : LineGauge) return LineGauge;
   function Set_Block
     (Self : LineGauge; Block : Tui.Widgets.Block.Block) return LineGauge;
   function Set_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;
   function Set_Filled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;
   function Set_Unfilled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;
   function Set_Filled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge;
   function Set_Unfilled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge;

   overriding procedure Render
     (Self : LineGauge;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type LineGauge is new Widget with record
      Ratio           : Float := 0.0;
      Label           : Ada.Strings.Unbounded.Unbounded_String;
      Has_Label       : Boolean := False;
      Block           : Tui.Widgets.Block.Block;
      Style           : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Style    : Tui.Style.Style := Tui.Style.Default_Style;
      Unfilled_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Symbol   : Ada.Strings.Unbounded.Unbounded_String;
      Unfilled_Symbol : Ada.Strings.Unbounded.Unbounded_String;
   end record;

end Tui.Widgets.LineGauge;
