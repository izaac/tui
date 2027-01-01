--  Tabs: horizontal tab bar with one optionally selected title. Titles are
--  Tui.Text.Line values so each can carry its own style; selected is a
--  zero-based index matching ratatui (0 selects the first title). The
--  divider defaults to the vertical box-drawing glyph and each tab has one
--  space of padding on either side. Render draws the first inner row of the
--  optional block after clearing the inner area with the base style.

with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;
with Tui.Text;
with Tui.Widgets.Block;

package Tui.Widgets.Tabs is

   use type Tui.Text.Line;

   --  Growable vector of tab titles.
   package Title_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Tui.Text.Line);

   --  Default vertical box-drawing divider glyph.
   Default_Divider : constant String := Tui.Symbols.UTF8 (16#2502#);

   --  Horizontal tab bar widget.
   type Tabs is new Widget with private;

   --  Builds a tab bar from explicit field values.
   --  @param Titles Tab titles in display order.
   --  @param Selected Zero-based selected title index.
   --  @param Style Base style for the tab area.
   --  @param Highlight_Style Style for the selected title.
   --  @param Divider Separator drawn between titles.
   --  @param Padding_Left Text drawn before each title.
   --  @param Padding_Right Text drawn after each title.
   --  @param Block Optional surrounding block.
   --  @return Configured tab bar.
   function Make
     (Titles          : Title_Vectors.Vector := Title_Vectors.Empty_Vector;
      Selected        : Natural := 0;
      Style           : Tui.Style.Style := Tui.Style.Default_Style;
      Highlight_Style : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Divider         : String := Default_Divider;
      Padding_Left    : String := " ";
      Padding_Right   : String := " ";
      Block           : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None))
      return Tabs;

   --  Replaces all titles.
   --  @param Self Tabs to update.
   --  @param Titles New title vector.
   --  @return Updated copy.
   function Set_Titles
     (Self : Tabs; Titles : Title_Vectors.Vector) return Tabs;

   --  Appends one title.
   --  @param Self Tabs to update.
   --  @param Title Title text.
   --  @param Style Title style.
   --  @return Updated copy.
   function Add_Title
     (Self  : Tabs;
      Title : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Tabs;

   --  Selects the zero-based title index.
   --  @param Self Tabs to update.
   --  @param Index Title index to select.
   --  @return Updated copy.
   function Set_Selected (Self : Tabs; Index : Natural) return Tabs;

   --  Clears the selected title.
   --  @param Self Tabs to update.
   --  @return Updated copy.
   function Clear_Selection (Self : Tabs) return Tabs;

   --  Sets the base style.
   --  @param Self Tabs to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs;

   --  Sets the selected-title highlight style.
   --  @param Self Tabs to update.
   --  @param Style New highlight style.
   --  @return Updated copy.
   function Set_Highlight_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs;

   --  Sets the title divider text.
   --  @param Self Tabs to update.
   --  @param Divider New divider.
   --  @return Updated copy.
   function Set_Divider (Self : Tabs; Divider : String) return Tabs;

   --  Sets left and right title padding.
   --  @param Self Tabs to update.
   --  @param Left Left padding text.
   --  @param Right Right padding text.
   --  @return Updated copy.
   function Set_Padding
     (Self : Tabs; Left, Right : String) return Tabs;

   --  Sets the left title padding.
   --  @param Self Tabs to update.
   --  @param Padding New left padding.
   --  @return Updated copy.
   function Set_Padding_Left
     (Self : Tabs; Padding : String) return Tabs;

   --  Sets the right title padding.
   --  @param Self Tabs to update.
   --  @param Padding New right padding.
   --  @return Updated copy.
   function Set_Padding_Right
     (Self : Tabs; Padding : String) return Tabs;

   --  Sets the surrounding block.
   --  @param Self Tabs to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : Tabs; Block : Tui.Widgets.Block.Block) return Tabs;

   --  Renders the tab bar and its block into B.
   --  @param Self Tabs to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : Tabs;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Tabs is new Widget with record
      Titles          : Title_Vectors.Vector;
      Selected        : Natural := 0;
      Has_Selection   : Boolean := True;
      Style           : Tui.Style.Style := Tui.Style.Default_Style;
      Highlight_Style : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Divider         : Ada.Strings.Unbounded.Unbounded_String;
      Padding_Left    : Ada.Strings.Unbounded.Unbounded_String;
      Padding_Right   : Ada.Strings.Unbounded.Unbounded_String;
      Block           : Tui.Widgets.Block.Block;
   end record;

end Tui.Widgets.Tabs;
