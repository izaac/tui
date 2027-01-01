--  Sparkline: compact one-row bar chart. Values may be absent (No_Value)
--  and absent slots render blank with the absent glyph and style. Scaling
--  uses the explicit max when set, otherwise the largest present value (or
--  1 when no value is present); each present value maps to floor(value * 8
--  / max) clamped to 1 .. 8, indexing the eight block glyphs of the bar
--  set (1 is lowest, 8 full). A zero max or zero value yields level 1, the
--  lowest bar. Bars are bottom-aligned in the inner area: only its last
--  row is drawn. Data wider than the area keeps the first min(count, width)
--  values like ratatui 0.30.2. Left-to-right is the default direction.

with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Widgets.Block;

package Tui.Widgets.Sparkline is

   type Optional_Value is record
      Present : Boolean := False;
      Amount  : Natural := 0;
   end record;

   No_Value : constant Optional_Value :=
     (Present => False, Amount => 0);

   function Value (Amount : Natural) return Optional_Value is
     ((Present => True, Amount => Amount));

   package Value_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Optional_Value);

   type Render_Direction is (Left_To_Right, Right_To_Left);

   type Sparkline is new Widget with private;

   function Make
     (Values       : Value_Vectors.Vector := Value_Vectors.Empty_Vector;
      Block        : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Max          : Natural := 0;
      Override_Max : Boolean := False;
      Bar_Set      : Tui.Symbols.Bar_Array := Tui.Symbols.Bar_Eighth;
      Absent_Glyph : String := " ";
      Absent_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Direction    : Render_Direction := Left_To_Right) return Sparkline;

   function Set_Data
     (Self : Sparkline; Values : Value_Vectors.Vector) return Sparkline;
   function Add_Value
     (Self : Sparkline; Amount : Natural) return Sparkline;
   function Add_Absent (Self : Sparkline) return Sparkline;
   function Set_Block
     (Self : Sparkline; Block : Tui.Widgets.Block.Block) return Sparkline;
   function Set_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline;
   function Set_Max
     (Self : Sparkline; Max : Natural) return Sparkline;
   function Clear_Max (Self : Sparkline) return Sparkline;
   function Set_Bar_Set
     (Self : Sparkline;
      Bar_Set : Tui.Symbols.Bar_Array) return Sparkline;
   function Set_Absent_Glyph
     (Self : Sparkline; Glyph : String) return Sparkline;
   function Set_Absent_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline;
   function Set_Direction
     (Self : Sparkline;
      Direction : Render_Direction) return Sparkline;

   overriding procedure Render
     (Self : Sparkline;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Sparkline is new Widget with record
      Values       : Value_Vectors.Vector;
      Block        : Tui.Widgets.Block.Block;
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Max          : Natural := 0;
      Use_Max      : Boolean := False;
      Bar_Set      : Tui.Symbols.Bar_Array := Tui.Symbols.Bar_Eighth;
      Absent_Glyph : Ada.Strings.Unbounded.Unbounded_String;
      Absent_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Direction    : Render_Direction := Left_To_Right;
   end record;

end Tui.Widgets.Sparkline;
