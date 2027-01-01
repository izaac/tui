--  Paragraph: multi-line styled text with optional block, alignment,
--  wrapping and row/column scroll. Builder style like Block. Rendering
--  clears the content area to blank with the base style (Block style,
--  then Paragraph style, then Text style), wraps to the content width,
--  then draws aligned lines clipped to the content area.
--  Alignment rule: paragraph alignment (when set) overrides line and text
--  alignment; otherwise a non-Left Line.Align wins, else Text.Align.

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;
with Tui.Wrap;
with Tui.Widgets.Block;

package Tui.Widgets.Paragraph is

   --  Multi-line text widget with block, wrapping, alignment and scroll.
   type Paragraph is new Tui.Widgets.Widget with private;

   --  Builds a paragraph from explicit field values.
   --  @param Content Text to display.
   --  @param Style Base style for the paragraph area.
   --  @param Block Optional surrounding block.
   --  @param Wrap_Mode Wrapping mode applied to content lines.
   --  @param Scroll_Row First visible row offset.
   --  @param Scroll_Col First visible column offset.
   --  @param Alignment Alignment used when Override_Alignment is True.
   --  @param Override_Alignment Override line and text alignment.
   --  @return Configured paragraph.
   function Make
     (Content           : Tui.Text.Text := Tui.Text.Empty_Text;
      Style             : Tui.Style.Style := Tui.Style.Default_Style;
      Block             : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Wrap_Mode         : Tui.Wrap.Wrap_Mode := Tui.Wrap.None;
      Scroll_Row        : Natural := 0;
      Scroll_Col        : Natural := 0;
      Alignment         : Tui.Text.Alignment := Tui.Text.Left;
      Override_Alignment : Boolean := False) return Paragraph;

   --  Sets the paragraph content.
   --  @param Self Paragraph to update.
   --  @param Content New text.
   --  @return Updated copy.
   function Set_Content
     (Self : Paragraph; Content : Tui.Text.Text) return Paragraph;

   --  Sets the base style.
   --  @param Self Paragraph to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : Paragraph; Style : Tui.Style.Style) return Paragraph;

   --  Sets the surrounding block.
   --  @param Self Paragraph to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : Paragraph; Block : Tui.Widgets.Block.Block) return Paragraph;

   --  Sets the wrapping mode.
   --  @param Self Paragraph to update.
   --  @param Mode New wrap mode.
   --  @return Updated copy.
   function Set_Wrap_Mode
     (Self : Paragraph;
      Mode : Tui.Wrap.Wrap_Mode) return Paragraph;

   --  Sets and enables paragraph-level alignment override.
   --  @param Self Paragraph to update.
   --  @param Align Alignment to apply.
   --  @return Updated copy.
   function Set_Alignment
     (Self : Paragraph;
      Align : Tui.Text.Alignment) return Paragraph;

   --  Clears the paragraph alignment override.
   --  @param Self Paragraph to update.
   --  @return Updated copy.
   function Clear_Alignment (Self : Paragraph) return Paragraph;

   --  Sets row and column scroll offsets.
   --  @param Self Paragraph to update.
   --  @param Row First visible row.
   --  @param Col First visible column.
   --  @return Updated copy.
   function Set_Scroll
     (Self : Paragraph;
      Row  : Natural := 0;
      Col  : Natural := 0) return Paragraph;

   --  Renders the paragraph and its block into B.
   --  @param Self Paragraph to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : Paragraph;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Paragraph is new Tui.Widgets.Widget with record
      Content       : Tui.Text.Text;
      Style         : Tui.Style.Style := Tui.Style.Default_Style;
      Block         : Tui.Widgets.Block.Block;
      Wrap_Mode     : Tui.Wrap.Wrap_Mode := Tui.Wrap.None;
      Scroll_Row    : Natural := 0;
      Scroll_Col    : Natural := 0;
      Align         : Tui.Text.Alignment := Tui.Text.Left;
      Has_Alignment : Boolean := False;
   end record;

end Tui.Widgets.Paragraph;
