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

   --  Default glyph for filled line gauge segments (heavy horizontal).
   Default_Filled_Symbol : constant String :=
     Tui.Symbols.UTF8 (16#2501#);
   --  Default glyph for unfilled line gauge segments (light horizontal).
   Default_Unfilled_Symbol : constant String :=
     Tui.Symbols.UTF8 (16#2500#);

   --  Single-row progress line widget.
   type LineGauge is new Widget with private;

   --  Builds a line gauge from explicit field values.
   --  @param Ratio Progress ratio (clamped to 0.0 .. 1.0).
   --  @param Label Custom label; empty uses the padded percentage.
   --  @param Block Optional surrounding block.
   --  @param Style Base style for the gauge area.
   --  @param Filled_Style Style for filled cells.
   --  @param Unfilled_Style Style for unfilled cells.
   --  @param Filled_Symbol Glyph for filled cells.
   --  @param Unfilled_Symbol Glyph for unfilled cells.
   --  @return Configured line gauge.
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

   --  Sets the progress ratio.
   --  @param Self LineGauge to update.
   --  @param Ratio New ratio.
   --  @return Updated copy.
   function Set_Ratio
     (Self : LineGauge; Ratio : Float) return LineGauge;

   --  Sets a custom label.
   --  @param Self LineGauge to update.
   --  @param Label New label text.
   --  @return Updated copy.
   function Set_Label
     (Self : LineGauge; Label : String) return LineGauge;

   --  Restores the default percentage label.
   --  @param Self LineGauge to update.
   --  @return Updated copy.
   function Clear_Label (Self : LineGauge) return LineGauge;

   --  Sets the surrounding block.
   --  @param Self LineGauge to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : LineGauge; Block : Tui.Widgets.Block.Block) return LineGauge;

   --  Sets the base style.
   --  @param Self LineGauge to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;

   --  Sets the filled-segment style.
   --  @param Self LineGauge to update.
   --  @param Style New filled style.
   --  @return Updated copy.
   function Set_Filled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;

   --  Sets the unfilled-segment style.
   --  @param Self LineGauge to update.
   --  @param Style New unfilled style.
   --  @return Updated copy.
   function Set_Unfilled_Style
     (Self : LineGauge; Style : Tui.Style.Style) return LineGauge;

   --  Sets the filled-segment glyph.
   --  @param Self LineGauge to update.
   --  @param Symbol New filled glyph.
   --  @return Updated copy.
   function Set_Filled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge;

   --  Sets the unfilled-segment glyph.
   --  @param Self LineGauge to update.
   --  @param Symbol New unfilled glyph.
   --  @return Updated copy.
   function Set_Unfilled_Symbol
     (Self : LineGauge; Symbol : String) return LineGauge;

   --  Renders the line gauge and its block into B.
   --  @param Self LineGauge to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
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
