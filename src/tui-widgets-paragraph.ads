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

   type Paragraph is new Tui.Widgets.Widget with private;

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

   function Set_Content
     (Self : Paragraph; Content : Tui.Text.Text) return Paragraph;
   function Set_Style
     (Self : Paragraph; Style : Tui.Style.Style) return Paragraph;
   function Set_Block
     (Self : Paragraph; Block : Tui.Widgets.Block.Block) return Paragraph;
   function Set_Wrap_Mode
     (Self : Paragraph;
      Mode : Tui.Wrap.Wrap_Mode) return Paragraph;
   function Set_Alignment
     (Self : Paragraph;
      Align : Tui.Text.Alignment) return Paragraph;
   function Clear_Alignment (Self : Paragraph) return Paragraph;
   function Set_Scroll
     (Self : Paragraph;
      Row  : Natural := 0;
      Col  : Natural := 0) return Paragraph;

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
