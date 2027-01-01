--  Gauge: multi-row progress bar with an optional block and a centered
--  label. Ratio is clamped to 0.0 .. 1.0 at render time (NaN maps to 0).
--  Every inner row is filled; without Use_Unicode the count is rounded to
--  nearest, and with Use_Unicode the total eighths (floor of ratio * width
--  * 8) split into full cells and at most one partial eighth-level block
--  glyph from Tui.Symbols.Bar_Eighth. The default label is the
--  rounded percentage; a custom label is clipped to the inner width and
--  centered on the middle inner row. Gauge style applies to all bar cells
--  and label style patches over base and gauge styles. Filled and empty
--  glyphs default to the full block and light shade and may be customized.

with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Widgets.Block;

package Tui.Widgets.Gauge is

   Default_Filled_Glyph : constant String :=
     Tui.Symbols.UTF8 (16#2588#);
   Default_Empty_Glyph : constant String :=
     Tui.Symbols.UTF8 (16#2591#);

   type Gauge is new Widget with private;

   function Make
     (Ratio       : Float := 0.0;
      Label       : String := "";
      Block       : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Gauge_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Label_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Glyph : String := Default_Filled_Glyph;
      Empty_Glyph  : String := Default_Empty_Glyph;
      Use_Unicode  : Boolean := False) return Gauge;

   function Set_Ratio (Self : Gauge; Ratio : Float) return Gauge;
   function Set_Label (Self : Gauge; Label : String) return Gauge;
   function Clear_Label (Self : Gauge) return Gauge;
   function Set_Block
     (Self : Gauge; Block : Tui.Widgets.Block.Block) return Gauge;
   function Set_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge;
   function Set_Gauge_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge;
   function Set_Label_Style
     (Self : Gauge; Style : Tui.Style.Style) return Gauge;
   function Set_Filled_Glyph
     (Self : Gauge; Glyph : String) return Gauge;
   function Set_Empty_Glyph
     (Self : Gauge; Glyph : String) return Gauge;
   function Set_Use_Unicode
     (Self : Gauge; Enabled : Boolean := True) return Gauge;

   overriding procedure Render
     (Self : Gauge;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Gauge is new Widget with record
      Ratio        : Float := 0.0;
      Label        : Ada.Strings.Unbounded.Unbounded_String;
      Has_Label    : Boolean := False;
      Block        : Tui.Widgets.Block.Block;
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Gauge_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Label_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Filled_Glyph : Ada.Strings.Unbounded.Unbounded_String;
      Empty_Glyph  : Ada.Strings.Unbounded.Unbounded_String;
      Use_Unicode  : Boolean := False;
   end record;

end Tui.Widgets.Gauge;
