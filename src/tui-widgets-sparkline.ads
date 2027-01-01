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

   --  One sparkline sample, optionally absent.
   --  @field Present True when Amount is a real sample.
   --  @field Amount Sample value when Present is True.
   type Optional_Value is record
      Present : Boolean := False;
      Amount  : Natural := 0;
   end record;

   --  Absent sample.
   No_Value : constant Optional_Value :=
     (Present => False, Amount => 0);

   --  Present sample holding Amount.
   --  @param Amount Sample value.
   --  @return Optional value with Present True.
   function Value (Amount : Natural) return Optional_Value is
     ((Present => True, Amount => Amount));

   --  Growable vector of sparkline samples.
   package Value_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Optional_Value);

   --  Horizontal bar drawing direction.
   --  @enum Left_To_Right Draw oldest samples on the left.
   --  @enum Right_To_Left Draw oldest samples on the right.
   type Render_Direction is (Left_To_Right, Right_To_Left);

   --  Compact one-row bar chart widget.
   type Sparkline is new Widget with private;

   --  Builds a sparkline from explicit field values.
   --  @param Values Samples in display order.
   --  @param Block Optional surrounding block.
   --  @param Style Base style for the sparkline area.
   --  @param Max Explicit maximum when Override_Max is True.
   --  @param Override_Max Use Max instead of the largest sample.
   --  @param Bar_Set Glyphs indexed by level 0 .. 8.
   --  @param Absent_Glyph Glyph for absent samples.
   --  @param Absent_Style Style for absent samples.
   --  @param Direction Bar rendering direction.
   --  @return Configured sparkline.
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

   --  Replaces all samples.
   --  @param Self Sparkline to update.
   --  @param Values New sample vector.
   --  @return Updated copy.
   function Set_Data
     (Self : Sparkline; Values : Value_Vectors.Vector) return Sparkline;

   --  Appends a present sample.
   --  @param Self Sparkline to update.
   --  @param Amount Sample value.
   --  @return Updated copy.
   function Add_Value
     (Self : Sparkline; Amount : Natural) return Sparkline;

   --  Appends an absent sample.
   --  @param Self Sparkline to update.
   --  @return Updated copy.
   function Add_Absent (Self : Sparkline) return Sparkline;

   --  Sets the surrounding block.
   --  @param Self Sparkline to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : Sparkline; Block : Tui.Widgets.Block.Block) return Sparkline;

   --  Sets the base style.
   --  @param Self Sparkline to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline;

   --  Sets and enables the explicit maximum.
   --  @param Self Sparkline to update.
   --  @param Max New maximum value.
   --  @return Updated copy.
   function Set_Max
     (Self : Sparkline; Max : Natural) return Sparkline;

   --  Clears the explicit maximum.
   --  @param Self Sparkline to update.
   --  @return Updated copy.
   function Clear_Max (Self : Sparkline) return Sparkline;

   --  Sets the bar glyph set.
   --  @param Self Sparkline to update.
   --  @param Bar_Set New bar glyphs.
   --  @return Updated copy.
   function Set_Bar_Set
     (Self : Sparkline;
      Bar_Set : Tui.Symbols.Bar_Array) return Sparkline;

   --  Sets the glyph used for absent samples.
   --  @param Self Sparkline to update.
   --  @param Glyph New absent glyph.
   --  @return Updated copy.
   function Set_Absent_Glyph
     (Self : Sparkline; Glyph : String) return Sparkline;

   --  Sets the style used for absent samples.
   --  @param Self Sparkline to update.
   --  @param Style New absent style.
   --  @return Updated copy.
   function Set_Absent_Style
     (Self : Sparkline; Style : Tui.Style.Style) return Sparkline;

   --  Sets the rendering direction.
   --  @param Self Sparkline to update.
   --  @param Direction New direction.
   --  @return Updated copy.
   function Set_Direction
     (Self : Sparkline;
      Direction : Render_Direction) return Sparkline;

   --  Renders the sparkline and its block into B.
   --  @param Self Sparkline to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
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
