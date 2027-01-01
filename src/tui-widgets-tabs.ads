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

   package Title_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Tui.Text.Line);

   Default_Divider : constant String := Tui.Symbols.UTF8 (16#2502#);

   type Tabs is new Widget with private;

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

   function Set_Titles
     (Self : Tabs; Titles : Title_Vectors.Vector) return Tabs;
   function Add_Title
     (Self  : Tabs;
      Title : String;
      Style : Tui.Style.Style := Tui.Style.Default_Style) return Tabs;
   function Set_Selected (Self : Tabs; Index : Natural) return Tabs;
   function Clear_Selection (Self : Tabs) return Tabs;
   function Set_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs;
   function Set_Highlight_Style
     (Self : Tabs; Style : Tui.Style.Style) return Tabs;
   function Set_Divider (Self : Tabs; Divider : String) return Tabs;
   function Set_Padding
     (Self : Tabs; Left, Right : String) return Tabs;
   function Set_Padding_Left
     (Self : Tabs; Padding : String) return Tabs;
   function Set_Padding_Right
     (Self : Tabs; Padding : String) return Tabs;
   function Set_Block
     (Self : Tabs; Block : Tui.Widgets.Block.Block) return Tabs;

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
