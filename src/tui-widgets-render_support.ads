--  Shared widget rendering helpers: ratio clamping, percent formatting,
--  alignment offsets, and single-cell glyph drawing. Pure widget support,
--  no terminal IO.

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;

package Tui.Widgets.Render_Support is

   --  Clamps a ratio to 0 .. 1; NaN maps to 0.
   --  @param Ratio Requested ratio.
   --  @return Clamped ratio.
   function Clamp_Ratio (Ratio : Float) return Float;

   --  Formats Ratio as a rounded percent string. Pad_Number_To left-pads
   --  the number with spaces to at least that many characters.
   --  @param Ratio Ratio in 0 .. 1.
   --  @param Pad_Number_To Minimum number width (0 disables padding).
   --  @return Formatted percent text.
   function Percent_Text
     (Ratio         : Float;
      Pad_Number_To : Natural := 0) return String;

   --  Leading offset for Content_W cells aligned inside Container_W cells.
   --  Returns 0 when the content does not fit.
   --  @param Align Alignment mode.
   --  @param Container_W Available width in cells.
   --  @param Content_W Content width in cells.
   --  @return Left offset in cells.
   function Align_Offset
     (Align       : Tui.Text.Alignment;
      Container_W : Natural;
      Content_W   : Natural) return Natural;

   --  Leading cells to skip when Content_W overflows Container_W.
   --  Returns 0 when the content fits.
   --  @param Align Alignment mode.
   --  @param Container_W Available width in cells.
   --  @param Content_W Content width in cells.
   --  @return Skipped leading cells.
   function Align_Skip
     (Align       : Tui.Text.Alignment;
      Container_W : Natural;
      Content_W   : Natural) return Natural;

   --  Writes Glyph in one cell when it is 1 .. 32 bytes and inside B.
   --  @param B Buffer to update.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   --  @param Glyph Cell glyph text.
   --  @param Style Cell style.
   procedure Draw_Glyph
     (B     : in out Tui.Buffer.Buffer;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style);

   --  Writes Glyph clipped to Clip and to one cell, preserving wide glyph
   --  clipping semantics.
   --  @param B Buffer to update.
   --  @param Clip Clip rectangle.
   --  @param X Column coordinate.
   --  @param Y Row coordinate.
   --  @param Glyph Cell glyph text.
   --  @param Style Cell style.
   procedure Draw_Glyph
     (B     : in out Tui.Buffer.Buffer;
      Clip  : Tui.Geometry.Rect;
      X, Y  : Tui.Geometry.Coordinate;
      Glyph : String;
      Style : Tui.Style.Style);

end Tui.Widgets.Render_Support;
