--  List: vertical list of styled, optionally multi-line items with optional
--  selection, highlight symbol and scrolling. Items are ListItem values
--  holding Tui.Text.Text content and an item style. Selection and scroll
--  offset live in caller-owned Tui.Widgets.State.List_State passed in out;
--  the stateless Widget.Render draws with a fresh default state (no
--  selection, offset 0), matching ratatui's Widget impl for &List.
--
--  Rendering follows ratatui 0.30.2: the optional block is drawn first,
--  the inner content area is cleared with the base style (Block style
--  patched with List style), visible items are laid top-to-bottom or
--  bottom-to-top by line height, item rows receive Item style plus Text,
--  Line and Span styles, the selected item row is patched with
--  Highlight_Style across the full content width including the symbol
--  gutter, and an out-of-range selection clamps to the last item. Offset
--  is updated to the first visible item index to keep the selected item
--  visible; when nothing is selected the offset is honored, and an empty
--  list clears selection and offset.
--
--  Deliberate differences from ratatui (documented in docs/parity.md):
--  Highlight_Symbol is plain text rather than a styled Line; the
--  scroll_padding builder is not exposed; an item taller than the content
--  area is clipped to the content area instead of blanking the viewport.

with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;
with Tui.Widgets.Block;

package Tui.Widgets.List is

   --  One list item: multi-line text content plus an item style, matching
   --  ratatui ListItem. Height is the number of lines; width is the maximum
   --  display width across lines.
   --  @field Content Text lines rendered for the item.
   --  @field Style Style layered over the list and block base styles.
   type ListItem is record
      Content : Tui.Text.Text := Tui.Text.Empty_Text;
      Style   : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Builds a list item from multi-line text and an item style.
   --  @param Content Text lines to display.
   --  @param Style Item style.
   --  @return New list item.
   function Make
     (Content : Tui.Text.Text;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem;

   --  Builds a list item from multi-line text (same as Make).
   --  @param Content Item text.
   --  @param Style Item style.
   --  @return New list item.
   function New_Item
     (Content : Tui.Text.Text;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem;

   --  Builds a single-line list item from a String.
   --  @param Content Item text.
   --  @param Style Item style.
   --  @return New list item.
   function New_Item
     (Content : String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem;

   --  Builds a single-line list item from a Line.
   --  @param Content Item text line.
   --  @param Style Item style.
   --  @return New list item.
   function New_Item
     (Content : Tui.Text.Line;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return ListItem;

   --  Height of Item in rows (line count of Content).
   --  @param Item List item to measure.
   --  @return Number of lines.
   function Height (Item : ListItem) return Natural;

   --  Maximum display width of Item's lines.
   --  @param Item List item to measure.
   --  @return Maximum line display width.
   function Width (Item : ListItem) return Natural;

   --  Growable vector of list items.
   package Item_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => ListItem);

   --  Display direction of the list.
   --  @enum Top_To_Bottom First item at the top, matching ratatui default.
   --  @enum Bottom_To_Top First item at the bottom, stacking upward.
   type List_Direction is (Top_To_Bottom, Bottom_To_Top);

   --  List widget supporting both stateless Widget.Render and stateful
   --  StatefulWidget.Render with a List_State.
   type List is new Widget and StatefulWidget with private;

   --  Builds a list from explicit field values. Highlight_Style defaults to
   --  reversed, matching ratatui. Highlight_Symbol defaults to empty text
   --  (no symbol); a non-empty symbol reserves its display width as a left
   --  gutter when highlight spacing is active. Repeat_Highlight_Symbol
   --  defaults to False like ratatui 0.30.2.
   --  @param Items Items in display order.
   --  @param Style Base style for the list area.
   --  @param Block Optional surrounding block.
   --  @param Highlight_Style Style patched over the selected item row.
   --  @param Highlight_Symbol Text drawn in the gutter for the selection.
   --  @param Repeat_Highlight_Symbol Repeat symbol on every selected line.
   --  @param Highlight_Spacing When to reserve the symbol gutter.
   --  @param Direction Top-to-bottom or bottom-to-top display.
   --  @return Configured list.
   function Make
     (Items                   : Item_Vectors.Vector :=
        Item_Vectors.Empty_Vector;
      Style                   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Block                   : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Highlight_Style         : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Highlight_Symbol        : String := "";
      Repeat_Highlight_Symbol : Boolean := False;
      Highlight_Spacing       : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Direction               : List_Direction := Top_To_Bottom)
      return List;

   --  Replaces all items.
   --  @param Self List to update.
   --  @param Items New item vector.
   --  @return Updated copy.
   function Set_Items
     (Self : List; Items : Item_Vectors.Vector) return List;

   --  Appends one list item.
   --  @param Self List to update.
   --  @param Item Item to append.
   --  @return Updated copy.
   function Add_Item (Self : List; Item : ListItem) return List;

   --  Appends a single-line item built from Content and Style.
   --  @param Self List to update.
   --  @param Content Item text.
   --  @param Style Item style.
   --  @return Updated copy.
   function Add_Item
     (Self    : List;
      Content : String;
      Style   : Tui.Style.Style := Tui.Style.Default_Style) return List;

   --  Sets the base style.
   --  @param Self List to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : List; Style : Tui.Style.Style) return List;

   --  Sets the surrounding block.
   --  @param Self List to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : List; Block : Tui.Widgets.Block.Block) return List;

   --  Sets the selected-item highlight style.
   --  @param Self List to update.
   --  @param Style New highlight style.
   --  @return Updated copy.
   function Set_Highlight_Style
     (Self : List; Style : Tui.Style.Style) return List;

   --  Sets the highlight symbol text; empty draws no symbol.
   --  @param Self List to update.
   --  @param Symbol New highlight symbol.
   --  @return Updated copy.
   function Set_Highlight_Symbol (Self : List; Symbol : String) return List;

   --  Sets whether the highlight symbol repeats on all selected item lines.
   --  @param Self List to update.
   --  @param Repeat True to repeat on every line of a selected item.
   --  @return Updated copy.
   function Set_Repeat_Highlight_Symbol
     (Self : List; Repeat : Boolean) return List;

   --  Sets when the highlight symbol gutter is reserved.
   --  @param Self List to update.
   --  @param Spacing New highlight spacing policy.
   --  @return Updated copy.
   function Set_Highlight_Spacing
     (Self    : List;
      Spacing : Tui.Widgets.Highlight_Spacing) return List;

   --  Sets the display direction.
   --  @param Self List to update.
   --  @param Direction New direction.
   --  @return Updated copy.
   function Set_Direction
     (Self : List; Direction : List_Direction) return List;

   --  Number of items in the list.
   --  @param Self List to inspect.
   --  @return Item count.
   function Length (Self : List) return Natural;

   --  True when the list has no items.
   --  @param Self List to inspect.
   --  @return True when Length is zero.
   function Is_Empty (Self : List) return Boolean;

   --  Renders the list statelessly with a fresh default List_State (no
   --  selection, offset 0), matching ratatui's Widget implementation.
   --  @param Self List to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : List;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

   --  Renders the list with caller-owned state. State must be a
   --  Tui.Widgets.State.List_State; any other Widget_State raises
   --  Constraint_Error with a clear message before drawing. Selection and
   --  offset may be updated in State as described in the package header.
   --  @param Self List to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   --  @param State Caller-owned List_State as class-wide Widget_State.
   --  @exception Constraint_Error State is not a List_State.
   overriding procedure Render
     (Self  : List;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class);

private

   type List is new Widget and StatefulWidget with record
      Items                   : Item_Vectors.Vector;
      Style                   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Block                   : Tui.Widgets.Block.Block;
      Highlight_Style         : Tui.Style.Style :=
        Tui.Style.With_Modifier
          (Tui.Style.Default_Style, Tui.Style.Reversed);
      Highlight_Symbol        : Ada.Strings.Unbounded.Unbounded_String;
      Repeat_Highlight_Symbol : Boolean := False;
      Highlight_Spacing       : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Direction               : List_Direction := Top_To_Bottom;
   end record;

end Tui.Widgets.List;
