--  Block: bordered container with optional padding, titles and styles.
--  The record is private; Make builds a block and Set_* functions return a
--  modified copy. Border glyphs come from Tui.Symbols border sets.

with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;

package Tui.Widgets.Block is

   --  Border drawing style.
   --  @enum None Draw no border.
   --  @enum Plain Light box-drawing border.
   --  @enum Rounded Rounded-corner box border.
   --  @enum Double Double-line box border.
   --  @enum Thick Heavy box border.
   type Border_Kind is (None, Plain, Rounded, Double, Thick);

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
   --  @param Kind Border style.
   --  @param Sides Border sides to draw.
   --  @param Padding Inner padding.
   --  @param Style Base style for the block area.
   --  @param Border_Style Style for border glyphs.
   --  @param Title_Style Style for top and bottom titles.
   --  @param Top_Title Title shown in the top border.
   --  @param Bottom_Title Title shown in the bottom border.
   --  @param Title_Align Alignment of both titles.
   --  @return Configured block.
   function Make
     (Kind         : Border_Kind := Plain;
      Sides        : Borders := All_Borders;
      Padding      : Tui.Geometry.Margin := (others => 0);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Top_Title    : String := "";
      Bottom_Title : String := "";
      Title_Align  : Tui.Text.Alignment := Tui.Text.Left) return Block;

   --  Sets the border kind.
   --  @param Self Block to update.
   --  @param Kind New border kind.
   --  @return Updated copy.
   function Set_Kind (Self : Block; Kind : Border_Kind) return Block;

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

   --  Sets the top border title.
   --  @param Self Block to update.
   --  @param Title New top title.
   --  @return Updated copy.
   function Set_Top_Title (Self : Block; Title : String) return Block;

   --  Sets the bottom border title.
   --  @param Self Block to update.
   --  @param Title New bottom title.
   --  @return Updated copy.
   function Set_Bottom_Title (Self : Block; Title : String) return Block;

   --  Sets title alignment for top and bottom titles.
   --  @param Self Block to update.
   --  @param Align New title alignment.
   --  @return Updated copy.
   function Set_Title_Align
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
      Kind         : Border_Kind := Plain;
      Sides        : Borders := All_Borders;
      Top_Title    : Ada.Strings.Unbounded.Unbounded_String;
      Bottom_Title : Ada.Strings.Unbounded.Unbounded_String;
      Title_Align  : Tui.Text.Alignment := Tui.Text.Left;
      Padding      : Tui.Geometry.Margin := (others => 0);
      Style        : Tui.Style.Style := Tui.Style.Default_Style;
      Border_Style : Tui.Style.Style := Tui.Style.Default_Style;
      Title_Style  : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

end Tui.Widgets.Block;
