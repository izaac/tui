--  Table: grid of rows and cells with optional header and footer, column
--  width constraints, column spacing, row height and margins, block, styles
--  and row/column/cell highlight. Selection and scroll offset live in
--  caller-owned Tui.Widgets.State.Table_State passed in out; the stateless
--  Widget.Render draws with a fresh default state (no selection, offset 0),
--  matching ratatui's Widget implementation for &Table.
--
--  Rendering follows ratatui 0.30.2: the optional block is drawn first, the
--  inner content area is cleared with the base style (Block style patched
--  with Table style), header and footer rows occupy the top and bottom of
--  the content area, data rows scroll between them with row height and top
--  and bottom margins, and every cell is clipped to its column width and
--  row height. Column widths come from Tui.Layout.Split over the available
--  column area (after the selection gutter), so Layout constraints and Flex
--  modes apply. The selection gutter reserves the highlight symbol display
--  width according to Highlight_Spacing; the selected row, column and cell
--  highlight styles are patched in that order (row, then column, then cell).
--  Out-of-range row and column selections clamp to the last row or column;
--  an empty table clears row selection and offset; offset is updated to the
--  first visible row so the selected row stays visible, or honored as given
--  when nothing is selected.
--
--  Deliberate differences from ratatui (documented in docs/parity.md):
--  column solving uses Tui.Layout.Split priority bounds, Fill and Flex
--  semantics instead of ratatui's kasuari solver; empty column widths
--  default to equal Fill (1) constraints; more than Tui.Layout.Max_Constraints
--  constraints fall back to equal-width columns instead of raising; drawing
--  is clipped to the table content area; a row taller than the rows area
--  is clipped to the viewport instead of blanking it; Row.Height is a
--  Positive value (at least 1).

with Ada.Containers.Vectors;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Layout;
with Tui.Style;
with Tui.Text;
with Tui.Widgets.Block;

package Tui.Widgets.Table is

   --  One table cell: multi-line content, cell style and column span,
   --  matching ratatui Cell. Style is patched over the row and table base
   --  styles and under the Text, Line and Span styles. Column_Span 1 draws
   --  in one column; larger values span consecutive columns including their
   --  spacing; 0 skips the cell without consuming a column.
   --  @field Content Text lines rendered for the cell.
   --  @field Style Style patched across the cell area.
   --  @field Column_Span Number of columns the cell spans (0 skips).
   type Cell is record
      Content     : Tui.Text.Text := Tui.Text.Empty_Text;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1;
   end record;

   --  Builds a cell from multi-line text, cell style and column span.
   --  @param Content Cell text.
   --  @param Style Cell style.
   --  @param Column_Span Columns spanned; 0 skips the cell.
   --  @return New cell.
   function Make_Cell
     (Content     : Tui.Text.Text := Tui.Text.Empty_Text;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell;

   --  Builds a single-line cell from a String.
   --  @param Content Cell text.
   --  @param Style Cell style.
   --  @param Column_Span Columns spanned; 0 skips the cell.
   --  @return New cell.
   function Make_Cell
     (Content     : String;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell;

   --  Builds a single-line cell from a Line.
   --  @param Content Cell line.
   --  @param Style Cell style.
   --  @param Column_Span Columns spanned; 0 skips the cell.
   --  @return New cell.
   function Make_Cell
     (Content     : Tui.Text.Line;
      Style       : Tui.Style.Style := Tui.Style.Default_Style;
      Column_Span : Natural := 1) return Cell;

   --  Growable vector of cells.
   package Cell_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Cell);
   use type Cell_Vectors.Vector;

   --  One table row: cells, fixed height (at least 1), top and bottom
   --  margins and row style, matching ratatui Row with Positive height.
   --  @field Cells Cells in column order.
   --  @field Height Fixed row height in rows (at least 1).
   --  @field Top_Margin Blank rows before the row.
   --  @field Bottom_Margin Blank rows after the row.
   --  @field Style Style patched across the row area.
   type Row is record
      Cells         : Cell_Vectors.Vector := Cell_Vectors.Empty_Vector;
      Height        : Positive := 1;
      Top_Margin    : Natural := 0;
      Bottom_Margin : Natural := 0;
      Style         : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Builds a row from explicit fields.
   --  @param Cells Cells in column order.
   --  @param Height Row height (at least 1).
   --  @param Top_Margin Blank rows before the row.
   --  @param Bottom_Margin Blank rows after the row.
   --  @param Style Row style.
   --  @return New row.
   function Make_Row
     (Cells         : Cell_Vectors.Vector :=
        Cell_Vectors.Empty_Vector;
      Height        : Positive := 1;
      Top_Margin    : Natural := 0;
      Bottom_Margin : Natural := 0;
      Style         : Tui.Style.Style := Tui.Style.Default_Style)
      return Row;

   --  Growable vector of table rows.
   package Row_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Row);

   --  Empty column constraint array used as the default Widths argument.
   No_Widths : constant Tui.Layout.Constraint_Array (1 .. 0) :=
     [1 .. 0 => (Kind => Tui.Layout.Length, Value => 0, Denom => 1)];

   --  Table widget supporting both stateless Widget.Render and stateful
   --  StatefulWidget.Render with a Table_State.
   type Table is new Widget and StatefulWidget with private;

   --  Builds a table from explicit field values. Widths empty means equal
   --  Fill (1) columns; Column_Spacing defaults to 1 like ratatui;
   --  Flex_Mode defaults to Start like ratatui; highlight styles default to
   --  unstyled. Highlight_Symbol defaults to empty text; a non-empty symbol
   --  reserves its display width as a left gutter when highlight spacing is
   --  active.
   --  @param Rows Data rows in display order.
   --  @param Widths Column constraints; empty means equal-fill columns.
   --  @param Column_Spacing Blank cells between adjacent columns.
   --  @param Block Optional surrounding block.
   --  @param Style Base style for the table content.
   --  @param Header_Style Style patched over the header area.
   --  @param Footer_Style Style patched over the footer area.
   --  @param Row_Highlight_Style Style patched over the selected row.
   --  @param Column_Highlight_Style Style patched over the selected column.
   --  @param Cell_Highlight_Style Style patched over the selected cell.
   --  @param Highlight_Symbol Text drawn in the selection gutter.
   --  @param Highlight_Spacing When to reserve the symbol gutter.
   --  @param Flex_Mode Distribution of leftover column space.
   --  @return Configured table.
   function Make
     (Rows                   : Row_Vectors.Vector :=
        Row_Vectors.Empty_Vector;
      Widths                 : Tui.Layout.Constraint_Array :=
        No_Widths;
      Column_Spacing         : Natural := 1;
      Block                  : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style                  : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Header_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Footer_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Row_Highlight_Style    : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Column_Highlight_Style : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Cell_Highlight_Style   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Highlight_Symbol       : String := "";
      Highlight_Spacing      : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Flex_Mode              : Tui.Layout.Flex := Tui.Layout.Start)
      return Table;

   --  Replaces all data rows.
   --  @param Self Table to update.
   --  @param Rows New row vector.
   --  @return Updated copy.
   function Set_Rows
     (Self : Table; Rows : Row_Vectors.Vector) return Table;

   --  Appends one data row.
   --  @param Self Table to update.
   --  @param Item Row to append.
   --  @return Updated copy.
   function Add_Row (Self : Table; Item : Row) return Table;

   --  Sets the header row, displayed at the top of the content area.
   --  @param Self Table to update.
   --  @param Header Header row.
   --  @return Updated copy.
   function Set_Header (Self : Table; Header : Row) return Table;

   --  Removes the header row.
   --  @param Self Table to update.
   --  @return Updated copy.
   function Clear_Header (Self : Table) return Table;

   --  Sets the footer row, displayed at the bottom of the content area.
   --  @param Self Table to update.
   --  @param Footer Footer row.
   --  @return Updated copy.
   function Set_Footer (Self : Table; Footer : Row) return Table;

   --  Removes the footer row.
   --  @param Self Table to update.
   --  @return Updated copy.
   function Clear_Footer (Self : Table) return Table;

   --  Sets the surrounding block.
   --  @param Self Table to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : Table; Block : Tui.Widgets.Block.Block) return Table;

   --  Sets the base table style.
   --  @param Self Table to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the header row style.
   --  @param Self Table to update.
   --  @param Style New header style.
   --  @return Updated copy.
   function Set_Header_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the footer row style.
   --  @param Self Table to update.
   --  @param Style New footer style.
   --  @return Updated copy.
   function Set_Footer_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the selected row highlight style.
   --  @param Self Table to update.
   --  @param Style New row highlight style.
   --  @return Updated copy.
   function Set_Row_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the selected column highlight style.
   --  @param Self Table to update.
   --  @param Style New column highlight style.
   --  @return Updated copy.
   function Set_Column_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the selected cell highlight style.
   --  @param Self Table to update.
   --  @param Style New cell highlight style.
   --  @return Updated copy.
   function Set_Cell_Highlight_Style
     (Self : Table; Style : Tui.Style.Style) return Table;

   --  Sets the highlight symbol from plain text.
   --  @param Self Table to update.
   --  @param Symbol New highlight symbol text.
   --  @return Updated copy.
   function Set_Highlight_Symbol
     (Self : Table; Symbol : String) return Table;

   --  Sets the highlight symbol from styled or multi-line text.
   --  @param Self Table to update.
   --  @param Symbol New highlight symbol text.
   --  @return Updated copy.
   function Set_Highlight_Symbol
     (Self : Table; Symbol : Tui.Text.Text) return Table;

   --  Sets when the highlight symbol gutter is reserved.
   --  @param Self Table to update.
   --  @param Spacing New highlight spacing policy.
   --  @return Updated copy.
   function Set_Highlight_Spacing
     (Self    : Table;
      Spacing : Tui.Widgets.Highlight_Spacing) return Table;

   --  Sets the spacing between adjacent columns.
   --  @param Self Table to update.
   --  @param Spacing Blank cells between columns.
   --  @return Updated copy.
   function Set_Column_Spacing
     (Self : Table; Spacing : Natural) return Table;

   --  Sets the column width constraints. Empty means equal-fill columns.
   --  @param Self Table to update.
   --  @param Widths New column constraints.
   --  @return Updated copy.
   function Set_Column_Widths
     (Self   : Table;
      Widths : Tui.Layout.Constraint_Array) return Table;

   --  Sets the flex mode used to place leftover column space.
   --  @param Self Table to update.
   --  @param Flex_Mode New flex mode.
   --  @return Updated copy.
   function Set_Flex_Mode
     (Self : Table; Flex_Mode : Tui.Layout.Flex) return Table;

   --  Number of data rows in the table (header and footer excluded).
   --  @param Self Table to inspect.
   --  @return Data row count.
   function Length (Self : Table) return Natural;

   --  True when the table has no data rows.
   --  @param Self Table to inspect.
   --  @return True when Length is zero.
   function Is_Empty (Self : Table) return Boolean;

   --  Number of columns: the maximum cell count across data rows, header
   --  and footer, or 0 when all are absent.
   --  @param Self Table to inspect.
   --  @return Column count.
   function Column_Count (Self : Table) return Natural;

   --  Renders the table statelessly with a fresh default Table_State (no
   --  selection, offset 0), matching ratatui's Widget implementation.
   --  @param Self Table to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : Table;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

   --  Renders the table with caller-owned state. State must be a
   --  Tui.Widgets.State.Table_State; any other Widget_State raises
   --  Constraint_Error with a clear message before drawing. Selection and
   --  offset may be updated in State as described in the package header.
   --  @param Self Table to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   --  @param State Caller-owned Table_State as class-wide Widget_State.
   --  @exception Constraint_Error State is not a Table_State.
   overriding procedure Render
     (Self  : Table;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class);

private

   use type Tui.Layout.Constraint;

   package Constraint_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Tui.Layout.Constraint);

   type Table is new Widget and StatefulWidget with record
      Rows                   : Row_Vectors.Vector :=
        Row_Vectors.Empty_Vector;
      Header                 : Row;
      Has_Header             : Boolean := False;
      Footer                 : Row;
      Has_Footer             : Boolean := False;
      Widths                 : Constraint_Vectors.Vector;
      Column_Spacing         : Natural := 1;
      Block                  : Tui.Widgets.Block.Block;
      Style                  : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Header_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Footer_Style           : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Row_Highlight_Style    : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Column_Highlight_Style : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Cell_Highlight_Style   : Tui.Style.Style :=
        Tui.Style.Default_Style;
      Highlight_Symbol       : Tui.Text.Text := Tui.Text.Empty_Text;
      Highlight_Spacing      : Tui.Widgets.Highlight_Spacing :=
        Tui.Widgets.When_Selected;
      Flex_Mode              : Tui.Layout.Flex := Tui.Layout.Start;
   end record;

end Tui.Widgets.Table;
