--  Block: bordered container with optional padding, titles and styles.
--  The record is private; Make builds a block and Set_* functions return a
--  modified copy. Border glyphs come from Tui.Symbols border sets.

with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;

package Tui.Widgets.Block is

   --  Border drawing style. Mirrors ratatui BorderType plus Custom; the
   --  existing values keep their original order for compatibility.
   --  @enum None Draw no border or titles.
   --  @enum Plain Light box-drawing border.
   --  @enum Rounded Rounded-corner box border.
   --  @enum Double Double-line box border.
   --  @enum Thick Heavy box border.
   --  @enum Light_Double_Dashed Light double-dashed box border.
   --  @enum Heavy_Double_Dashed Heavy double-dashed box border.
   --  @enum Light_Triple_Dashed Light triple-dashed box border.
   --  @enum Heavy_Triple_Dashed Heavy triple-dashed box border.
   --  @enum Light_Quadruple_Dashed Light quadruple-dashed box border.
   --  @enum Heavy_Quadruple_Dashed Heavy quadruple-dashed box border.
   --  @enum Quadrant_Inside Half-block border drawn inside the area.
   --  @enum Quadrant_Outside Half-block border drawn outside the area.
   --  @enum Custom Draw the glyphs in the block's Border_Set field.
   type Border_Kind is
     (None,
      Plain,
      Rounded,
      Double,
      Thick,
      Light_Double_Dashed,
      Heavy_Double_Dashed,
      Light_Triple_Dashed,
      Heavy_Triple_Dashed,
      Light_Quadruple_Dashed,
      Heavy_Quadruple_Dashed,
      Quadrant_Inside,
      Quadrant_Outside,
      Custom);

   --  Which border sides to draw. Ignored when Kind is None.
   --  @field Top Draw top border.
   --  @field Bottom Draw bottom border.
   --  @field Left Draw left border.
   --  @field Right Draw right border.
   type Borders is record
      Top    : Boolean := True;
      Bottom : Boolean := True;
      Left   : Boolean := True;
      Right  : Boolean := True;
   end record;

   --  All four border sides enabled.
   All_Borders : constant Borders := (others => True);
   --  No border sides enabled.
   No_Borders  : constant Borders := (others => False);

   --  Bordered container widget with optional padding, titles and styles.
   type Block is new Widget with private;

   --  Builds a block from explicit field values.
   --  @param Kind Border style; Custom draws Border_Set.
   --  @param Sides Border sides to draw.
   --  @param Padding Inner padding.
   --  @param Style Base style for the block area.
   --  @param Border_Style Style for border glyphs.
   --  @param Title_Style Base style patched under title line and span styles.
   --  @param Top_Title Title shown in the top border.
   --  @param Bottom_Title Title shown in the bottom border.
   --  @param Title_Align Default alignment for both titles.
   --  @param Border_Set Custom border glyphs used when Kind is Custom.
   --  @param Top_Title_Align Top title alignment; overrides Title_Align
   --    when not Left.
   --  @param Bottom_Title_Align Bottom title alignment; overrides
   --    Title_Align when not Left.
   --  @return Configured block.
   function Make
     (Kind               : Border_Kind := Plain;
      Sides              : Borders := All_Borders;
      Padding            : Tui.Geometry.Margin := (others => 0);
      Style              : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Top_Title          : String := "";
      Bottom_Title       : String := "";
      Title_Align        : Tui.Text.Alignment := Tui.Text.Left;
      Border_Set         : Tui.Symbols.Border_Set :=
        Tui.Symbols.Border_Plain;
      Top_Title_Align    : Tui.Text.Alignment := Tui.Text.Left;
      Bottom_Title_Align : Tui.Text.Alignment := Tui.Text.Left) return Block;

   --  Sets the border kind.
   --  @param Self Block to update.
   --  @param Kind New border kind.
   --  @return Updated copy.
   function Set_Kind (Self : Block; Kind : Border_Kind) return Block;

   --  Sets custom border glyphs and switches Kind to Custom. Calling
   --  Set_Kind afterwards replaces the kind and ignores these glyphs.
   --  @param Self Block to update.
   --  @param Set Custom border set.
   --  @return Updated copy.
   function Set_Border_Set
     (Self : Block; Set : Tui.Symbols.Border_Set) return Block;

   --  Sets which border sides are drawn.
   --  @param Self Block to update.
   --  @param Sides New border sides.
   --  @return Updated copy.
   function Set_Borders (Self : Block; Sides : Borders) return Block;

   --  Sets inner padding.
   --  @param Self Block to update.
   --  @param Padding New padding.
   --  @return Updated copy.
   function Set_Padding
     (Self : Block; Padding : Tui.Geometry.Margin) return Block;

   --  Sets the base style.
   --  @param Self Block to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style (Self : Block; Style : Tui.Style.Style) return Block;

   --  Sets the border style.
   --  @param Self Block to update.
   --  @param Style New border style.
   --  @return Updated copy.
   function Set_Border_Style
     (Self : Block; Style : Tui.Style.Style) return Block;

   --  Sets the title style.
   --  @param Self Block to update.
   --  @param Style New title style.
   --  @return Updated copy.
   function Set_Title_Style
     (Self : Block; Style : Tui.Style.Style) return Block;

   --  Sets the top border title as plain text.
   --  @param Self Block to update.
   --  @param Title New top title.
   --  @return Updated copy.
   function Set_Top_Title (Self : Block; Title : String) return Block;

   --  Sets the top border title as a styled line; span and line styles
   --  layer over Title_Style. The line's Align field is not used; use
   --  Set_Top_Title_Align to align the title.
   --  @param Self Block to update.
   --  @param Title New styled top title.
   --  @return Updated copy.
   function Set_Top_Title
     (Self : Block; Title : Tui.Text.Line) return Block;

   --  Sets the bottom border title as plain text.
   --  @param Self Block to update.
   --  @param Title New bottom title.
   --  @return Updated copy.
   function Set_Bottom_Title (Self : Block; Title : String) return Block;

   --  Sets the bottom border title as a styled line; span and line styles
   --  layer over Title_Style. The line's Align field is not used; use
   --  Set_Bottom_Title_Align to align the title.
   --  @param Self Block to update.
   --  @param Title New styled bottom title.
   --  @return Updated copy.
   function Set_Bottom_Title
     (Self : Block; Title : Tui.Text.Line) return Block;

   --  Sets title alignment for top and bottom titles.
   --  @param Self Block to update.
   --  @param Align New title alignment.
   --  @return Updated copy.
   function Set_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block;

   --  Sets the top title alignment only.
   --  @param Self Block to update.
   --  @param Align New top title alignment.
   --  @return Updated copy.
   function Set_Top_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block;

   --  Sets the bottom title alignment only.
   --  @param Self Block to update.
   --  @param Align New bottom title alignment.
   --  @return Updated copy.
   function Set_Bottom_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block;

   --  True when Kind is not None.
   --  @param Self Block to inspect.
   --  @return True when a border is configured.
   function Has_Border (Self : Block) return Boolean;

   --  Base style applied to the block area before borders and titles.
   --  @param Self Block to inspect.
   --  @return Base style.
   function Style (Self : Block) return Tui.Style.Style;

   --  Area minus borders actually drawn (Kind not None and side enabled)
   --  and Padding, saturating width and height at zero.
   --  @param Self Block to measure.
   --  @param Area Outer rectangle.
   --  @return Inner content rectangle.
   function Inner
     (Self : Block;
      Area : Tui.Geometry.Rect) return Tui.Geometry.Rect;

   --  Renders the block background, border and titles into B.
   --  @param Self Block to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : Block;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Block is new Widget with record
      Kind               : Border_Kind := Plain;
      Sides              : Borders := All_Borders;
      Border_Set         : Tui.Symbols.Border_Set :=
        Tui.Symbols.Border_Plain;
      Top_Title          : Tui.Text.Line :=
        (Spans => Tui.Text.Span_Vectors.Empty_Vector,
         Align => Tui.Text.Left,
         Style => Tui.Style.Default_Style);
      Bottom_Title       : Tui.Text.Line :=
        (Spans => Tui.Text.Span_Vectors.Empty_Vector,
         Align => Tui.Text.Left,
         Style => Tui.Style.Default_Style);
      Top_Title_Align    : Tui.Text.Alignment := Tui.Text.Left;
      Bottom_Title_Align : Tui.Text.Alignment := Tui.Text.Left;
      Padding            : Tui.Geometry.Margin := (others => 0);
      Style              : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style        : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

end Tui.Widgets.Block;
