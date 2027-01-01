--  Block: bordered container with optional padding, titles and styles.
--  The record is private; Make builds a block and Set_* functions return a
--  modified copy. Border glyphs come from Tui.Symbols border sets.

with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;

package Tui.Widgets.Block is

   type Border_Kind is (None, Plain, Rounded, Double, Thick);

   --  Which border sides to draw. Ignored when Kind is None.
   type Borders is record
      Top    : Boolean := True;
      Bottom : Boolean := True;
      Left   : Boolean := True;
      Right  : Boolean := True;
   end record;

   All_Borders : constant Borders := (others => True);
   No_Borders  : constant Borders := (others => False);

   type Block is new Widget with private;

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

   function Set_Kind (Self : Block; Kind : Border_Kind) return Block;
   function Set_Borders (Self : Block; Sides : Borders) return Block;
   function Set_Padding
     (Self : Block; Padding : Tui.Geometry.Margin) return Block;
   function Set_Style (Self : Block; Style : Tui.Style.Style) return Block;
   function Set_Border_Style
     (Self : Block; Style : Tui.Style.Style) return Block;
   function Set_Title_Style
     (Self : Block; Style : Tui.Style.Style) return Block;
   function Set_Top_Title (Self : Block; Title : String) return Block;
   function Set_Bottom_Title (Self : Block; Title : String) return Block;
   function Set_Title_Align
     (Self : Block; Align : Tui.Text.Alignment) return Block;

   --  True when Kind is not None.
   function Has_Border (Self : Block) return Boolean;

   --  Base style applied to the block area before borders and titles.
   function Style (Self : Block) return Tui.Style.Style;

   --  Area minus borders actually drawn (Kind not None and side enabled)
   --  and Padding, saturating width and height at zero.
   function Inner
     (Self : Block;
      Area : Tui.Geometry.Rect) return Tui.Geometry.Rect;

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
