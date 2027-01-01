--  State: caller-owned state types for stateful widgets. Every state type
--  derives from Tui.Widgets.Widget_State so it can be passed class-wide to
--  StatefulWidget.Render and Tui.Widgets.Draw. List_State tracks selection
--  and scroll offset for List; Table_State tracks row, column and cell
--  selection plus row offset for the (deferred) Table widget;
--  Scrollbar_State tracks content length, position and viewport length for
--  the (deferred) Scrollbar widget. Default initialization is the reset
--  state: nothing selected, offset and counters zero.

package Tui.Widgets.State is

   --  Caller-owned state for Tui.Widgets.List. Selected is a zero-based
   --  item index matching ratatui ListState; offset is the index of the
   --  first item to display.
   type List_State is new Widget_State with private;

   --  True when an item is selected.
   --  @param S List state to inspect.
   --  @return True when Has_Selection is set.
   function Has_Selection (S : List_State) return Boolean;

   --  Selected zero-based item index. Returns 0 when nothing is selected;
   --  test Has_Selection first to distinguish that from selecting item 0.
   --  @param S List state to inspect.
   --  @return Selected index or 0 when none.
   function Selected (S : List_State) return Natural;

   --  Index of the first item to display.
   --  @param S List state to inspect.
   --  @return Zero-based scroll offset.
   function Offset (S : List_State) return Natural;

   --  Selects a zero-based item index without changing the scroll offset.
   --  The index is not clamped here; List.Render clamps an out-of-range
   --  selection to the last item like ratatui 0.30.2.
   --  @param S List state to update.
   --  @param Index Zero-based item index.
   procedure Set_Selected (S : in out List_State; Index : Natural);

   --  Clears the selection and resets the scroll offset to 0, matching
   --  ratatui ListState.select(None).
   --  @param S List state to update.
   procedure Clear_Selection (S : in out List_State);

   --  Selects the next item, or item 0 when nothing is selected. Saturates
   --  at Natural'Last (the ratatui usize::MAX sentinel) until render clamps
   --  it to the last real item.
   --  @param S List state to update.
   procedure Select_Next (S : in out List_State);

   --  Selects the previous item, or Natural'Last (the ratatui usize::MAX
   --  sentinel, clamped by render to the last item) when nothing is
   --  selected. Saturates at 0.
   --  @param S List state to update.
   procedure Select_Previous (S : in out List_State);

   --  Selects item 0.
   --  @param S List state to update.
   procedure Select_First (S : in out List_State);

   --  Selects the last item using the Natural'Last sentinel, clamped to the
   --  last real item when the list renders.
   --  @param S List state to update.
   procedure Select_Last (S : in out List_State);

   --  Sets the zero-based index of the first item to display. The value is
   --  clamped to the last item index by List.Render.
   --  @param S List state to update.
   --  @param Offset New scroll offset.
   procedure Set_Offset (S : in out List_State; Offset : Natural);

   --  Resets to the default state: no selection and offset 0.
   --  @param S List state to reset.
   procedure Reset (S : in out List_State);

   --  Caller-owned state for the deferred Table widget. Row and column
   --  selections are independent; a cell selection exists only when both
   --  are set, matching ratatui TableState.selected_cell.
   type Table_State is new Widget_State with private;

   --  Index of the first displayed row.
   --  @param S Table state to inspect.
   --  @return Zero-based row offset.
   function Offset (S : Table_State) return Natural;

   --  Sets the zero-based first displayed row index.
   --  @param S Table state to update.
   --  @param Offset New row offset.
   procedure Set_Offset (S : in out Table_State; Offset : Natural);

   --  True when a row is selected.
   --  @param S Table state to inspect.
   --  @return True when a selected row is set.
   function Has_Row_Selection (S : Table_State) return Boolean;

   --  Selected row index, or 0 when no row is selected.
   --  @param S Table state to inspect.
   --  @return Selected zero-based row index or 0.
   function Selected_Row (S : Table_State) return Natural;

   --  Selects a zero-based row without changing offset or column selection.
   --  @param S Table state to update.
   --  @param Row Zero-based row index.
   procedure Select_Row (S : in out Table_State; Row : Natural);

   --  Clears row selection and resets the row offset to 0, matching ratatui
   --  TableState.select(None). Column selection is unchanged.
   --  @param S Table state to update.
   procedure Clear_Row_Selection (S : in out Table_State);

   --  True when a column is selected.
   --  @param S Table state to inspect.
   --  @return True when a selected column is set.
   function Has_Column_Selection (S : Table_State) return Boolean;

   --  Selected column index, or 0 when no column is selected.
   --  @param S Table state to inspect.
   --  @return Selected zero-based column index or 0.
   function Selected_Column (S : Table_State) return Natural;

   --  Selects a zero-based column without changing row selection or offset.
   --  @param S Table state to update.
   --  @param Column Zero-based column index.
   procedure Select_Column (S : in out Table_State; Column : Natural);

   --  Clears column selection; row selection and offset are unchanged.
   --  @param S Table state to update.
   procedure Clear_Column_Selection (S : in out Table_State);

   --  True when both a row and a column are selected.
   --  @param S Table state to inspect.
   --  @return True when a selected cell pair is available.
   function Has_Cell_Selection (S : Table_State) return Boolean;

   --  Selected cell coordinates. Returns 0, 0 when either selection is
   --  absent; test Has_Cell_Selection first.
   --  @param S Table state to inspect.
   --  @param Row Selected row index or 0.
   --  @param Column Selected column index or 0.
   procedure Selected_Cell
     (S      : Table_State;
      Row    : out Natural;
      Column : out Natural);

   --  Selects a cell by setting both row and column. Offset is unchanged.
   --  @param S Table state to update.
   --  @param Row Zero-based row index.
   --  @param Column Zero-based column index.
   procedure Select_Cell
     (S      : in out Table_State;
      Row    : Natural;
      Column : Natural);

   --  Clears both row and column selection and resets the row offset to 0,
   --  matching ratatui TableState.select_cell(None).
   --  @param S Table state to update.
   procedure Clear_Cell_Selection (S : in out Table_State);

   --  Resets to the default state: no selections and offset 0.
   --  @param S Table state to reset.
   procedure Reset (S : in out Table_State);

   --  Caller-owned state for the deferred Scrollbar widget: total scrollable
   --  content length, current position, and viewport length (0 lets the
   --  widget use the track length).
   type Scrollbar_State is new Widget_State with private;

   --  Total scrollable content length.
   --  @param S Scrollbar state to inspect.
   --  @return Content length.
   function Content_Length (S : Scrollbar_State) return Natural;

   --  Sets the total scrollable content length.
   --  @param S Scrollbar state to update.
   --  @param Length New content length.
   procedure Set_Content_Length
     (S      : in out Scrollbar_State;
      Length : Natural);

   --  Current scroll position.
   --  @param S Scrollbar state to inspect.
   --  @return Current position.
   function Position (S : Scrollbar_State) return Natural;

   --  Sets the current scroll position without clamping.
   --  @param S Scrollbar state to update.
   --  @param Pos New position.
   procedure Set_Position (S : in out Scrollbar_State; Pos : Natural);

   --  Viewport content length; 0 means use the track length.
   --  @param S Scrollbar state to inspect.
   --  @return Viewport length.
   function Viewport_Length (S : Scrollbar_State) return Natural;

   --  Sets the viewport content length.
   --  @param S Scrollbar state to update.
   --  @param Length New viewport length.
   procedure Set_Viewport_Length
     (S      : in out Scrollbar_State;
      Length : Natural);

   --  Decrements position by one, saturating at 0.
   --  @param S Scrollbar state to update.
   procedure Prev (S : in out Scrollbar_State);

   --  Increments position by one, clamped to Content_Length - 1 (and to 0
   --  when content length is 0), matching ratatui ScrollbarState.next.
   --  @param S Scrollbar state to update.
   procedure Next (S : in out Scrollbar_State);

   --  Sets position to 0.
   --  @param S Scrollbar state to update.
   procedure First (S : in out Scrollbar_State);

   --  Sets position to Content_Length - 1, or 0 when content length is 0.
   --  @param S Scrollbar state to update.
   procedure Last (S : in out Scrollbar_State);

   --  Resets to the default state: all lengths and position 0.
   --  @param S Scrollbar state to reset.
   procedure Reset (S : in out Scrollbar_State);

private

   type List_State is new Widget_State with record
      Selected      : Natural := 0;
      Has_Selection : Boolean := False;
      Offset        : Natural := 0;
   end record;

   type Table_State is new Widget_State with record
      Row_Selected    : Natural := 0;
      Has_Row         : Boolean := False;
      Column_Selected : Natural := 0;
      Has_Column      : Boolean := False;
      Offset          : Natural := 0;
   end record;

   type Scrollbar_State is new Widget_State with record
      Content_Length : Natural := 0;
      Position       : Natural := 0;
      Viewport_Length : Natural := 0;
   end record;

end Tui.Widgets.State;
