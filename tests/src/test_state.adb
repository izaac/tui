with AUnit.Assertions;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Widgets;
with Tui.Widgets.State;

package body Test_State is
   use AUnit.Assertions;
   use Tui.Widgets.State;

   type Counter_State is new Tui.Widgets.Widget_State with record
      Count : Natural := 0;
   end record;

   type Counter_Widget is new Tui.Widgets.StatefulWidget with null record;

   overriding procedure Render
     (Self  : Counter_Widget;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Tui.Widgets.Widget_State'Class);

   overriding procedure Render
     (Self  : Counter_Widget;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Tui.Widgets.Widget_State'Class)
   is
      pragma Unreferenced (Self);
   begin
      if State not in Counter_State then
         raise Constraint_Error with "Counter_Widget needs Counter_State";
      end if;
      declare
         S : Counter_State renames Counter_State (State);
      begin
         S.Count := S.Count + 1;
         if not Tui.Geometry.Is_Empty (Area) then
            Tui.Buffer.Set_String
              (B, Area.X, Area.Y, "x",
               Style => Tui.Style.Default_Style);
         end if;
      end;
   end Render;

   overriding procedure Register_Tests (T : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_List_State'Access,
         "List_State defaults, setters and navigation");
      Register_Routine
        (T, Test_Table_State'Access,
         "Table_State row, column, cell and offset");
      Register_Routine
        (T, Test_Table_State_Navigation'Access,
         "Table_State navigation and scroll helpers");
      Register_Routine
        (T, Test_Scrollbar_State'Access,
         "Scrollbar_State fields and navigation");
      Register_Routine
        (T, Test_Scrollbar_Scroll'Access,
         "Scrollbar_State scroll direction helper");
      Register_Routine
        (T, Test_Stateful_Dispatch'Access,
         "StatefulWidget trait dispatches derived state");
   end Register_Tests;

   overriding function Name (T : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Test_State");
   end Name;

   overriding function Location (T : Test_Case)
     return AUnit.Test_Info.Tested_Location
   is
      pragma Unreferenced (T);
   begin
      return (Tested_File => null, Tested_Line => -1,
              Tested_Column => -1, Tested_Name => null);
   end Location;

   procedure Test_List_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : List_State;
   begin
      Assert (not Has_Selection (S), "default has no selection");
      Assert (Selected (S) = 0, "default selected getter is 0");
      Assert (Offset (S) = 0, "default offset is 0");

      Set_Selected (S, 2);
      Assert (Has_Selection (S) and then Selected (S) = 2,
              "Set_Selected selects index");
      Assert (Offset (S) = 0, "selecting does not move offset");

      Set_Offset (S, 5);
      Assert (Offset (S) = 5, "Set_Offset updates offset");
      Set_Selected (S, 3);
      Assert (Offset (S) = 5,
              "selecting another item keeps offset");

      Clear_Selection (S);
      Assert (not Has_Selection (S), "Clear_Selection clears");
      Assert (Selected (S) = 0 and then Offset (S) = 0,
              "Clear_Selection resets selected and offset");

      Select_Next (S);
      Assert (Has_Selection (S) and then Selected (S) = 0,
              "Select_Next with none selects first");
      Select_Next (S);
      Assert (Selected (S) = 1, "Select_Next advances");
      Select_Previous (S);
      Assert (Selected (S) = 0, "Select_Previous moves back");
      Select_Previous (S);
      Assert (Selected (S) = 0, "Select_Previous saturates at 0");
      Select_First (S);
      Assert (Selected (S) = 0, "Select_First selects 0");
      Select_Last (S);
      Assert (Selected (S) = Natural'Last,
              "Select_Last uses usize max sentinel");
      Select_Next (S);
      Assert (Selected (S) = Natural'Last,
              "Select_Next saturates at sentinel");
      Select_Previous (S);
      Assert (Selected (S) = Natural'Last - 1,
              "Select_Previous moves off sentinel");

      declare
         T2 : List_State;
      begin
         Select_Previous (T2);
         Assert (Has_Selection (T2)
                 and then Selected (T2) = Natural'Last,
                 "Select_Previous with none selects sentinel");
      end;

      Set_Offset (S, 9);
      Reset (S);
      Assert (not Has_Selection (S)
              and then Selected (S) = 0
              and then Offset (S) = 0,
              "Reset restores defaults");
   end Test_List_State;

   procedure Test_Table_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Table_State;
      R, C : Natural := 99;
   begin
      Assert (Offset (S) = 0, "default table offset is 0");
      Assert (not Has_Row_Selection (S)
              and then not Has_Column_Selection (S)
              and then not Has_Cell_Selection (S),
              "default table has no selections");
      Assert (Selected_Row (S) = 0 and then Selected_Column (S) = 0,
              "default table index getters are 0");

      Set_Offset (S, 4);
      Select_Row (S, 2);
      Assert (Has_Row_Selection (S) and then Selected_Row (S) = 2,
              "Select_Row sets row");
      Assert (Offset (S) = 4, "Select_Row keeps offset");
      Select_Column (S, 3);
      Assert (Has_Column_Selection (S)
              and then Selected_Column (S) = 3,
              "Select_Column sets column");
      Assert (Has_Cell_Selection (S), "row plus column is a cell");
      Selected_Cell (S, R, C);
      Assert (R = 2 and then C = 3, "Selected_Cell reads row and col");

      Clear_Row_Selection (S);
      Assert (not Has_Row_Selection (S)
              and then Offset (S) = 0
              and then Has_Column_Selection (S),
              "Clear_Row_Selection resets offset, keeps column");
      Assert (not Has_Cell_Selection (S),
              "cell requires both selections");
      Selected_Cell (S, R, C);
      Assert (R = 0 and then C = 0,
              "Selected_Cell is 0,0 without a cell");

      Set_Offset (S, 7);
      Select_Cell (S, 5, 6);
      Assert (Offset (S) = 7, "Select_Cell keeps offset");
      Assert (Selected_Row (S) = 5 and then Selected_Column (S) = 6,
              "Select_Cell sets both indexes");
      Clear_Column_Selection (S);
      Assert (Has_Row_Selection (S)
              and then not Has_Column_Selection (S)
              and then Offset (S) = 7,
              "Clear_Column_Selection keeps row and offset");
      Clear_Cell_Selection (S);
      Assert (not Has_Row_Selection (S)
              and then not Has_Column_Selection (S)
              and then Offset (S) = 0,
              "Clear_Cell_Selection clears both and offset");

      Set_Offset (S, 2);
      Select_Cell (S, 1, 1);
      Reset (S);
      Assert (Offset (S) = 0
              and then not Has_Row_Selection (S)
              and then not Has_Column_Selection (S),
              "table Reset restores defaults");
   end Test_Table_State;

   procedure Test_Table_State_Navigation
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Table_State;
      S2 : Table_State;
   begin
      --  Row navigation mirrors ratatui TableState with sentinels.
      Select_Next (S);
      Assert (Has_Row_Selection (S) and then Selected_Row (S) = 0,
              "Select_Next with none selects row 0");
      Select_Next (S);
      Assert (Selected_Row (S) = 1, "Select_Next advances row");
      Select_Previous (S);
      Assert (Selected_Row (S) = 0, "Select_Previous moves row back");
      Select_Previous (S);
      Assert (Selected_Row (S) = 0,
              "Select_Previous saturates at 0");
      Select_First (S);
      Assert (Selected_Row (S) = 0, "Select_First selects row 0");
      Select_Last (S);
      Assert (Selected_Row (S) = Natural'Last,
              "Select_Last uses usize max sentinel");
      Select_Next (S);
      Assert (Selected_Row (S) = Natural'Last,
              "Select_Next saturates at sentinel");
      Select_Previous (S);
      Assert (Selected_Row (S) = Natural'Last - 1,
              "Select_Previous moves off sentinel");
      Select_Previous (S2);
      Assert (Has_Row_Selection (S2)
              and then Selected_Row (S2) = Natural'Last,
              "Select_Previous with none selects sentinel");

      --  Navigation leaves offset and column selection alone.
      Reset (S);
      Set_Offset (S, 4);
      Select_Column (S, 2);
      Select_Next (S);
      Assert (Offset (S) = 4 and then Has_Column_Selection (S)
              and then Selected_Column (S) = 2,
              "row navigation keeps offset and column");

      --  Column navigation mirrors ratatui select_*_column.
      Reset (S);
      Select_Next_Column (S);
      Assert (Has_Column_Selection (S)
              and then Selected_Column (S) = 0,
              "Select_Next_Column with none selects column 0");
      Select_Next_Column (S);
      Assert (Selected_Column (S) = 1,
              "Select_Next_Column advances column");
      Select_Previous_Column (S);
      Assert (Selected_Column (S) = 0,
              "Select_Previous_Column moves column back");
      Select_Previous_Column (S);
      Assert (Selected_Column (S) = 0,
              "Select_Previous_Column saturates at 0");
      Select_First_Column (S);
      Assert (Selected_Column (S) = 0,
              "Select_First_Column selects column 0");
      Select_Last_Column (S);
      Assert (Selected_Column (S) = Natural'Last,
              "Select_Last_Column uses sentinel");
      Select_Next_Column (S);
      Assert (Selected_Column (S) = Natural'Last,
              "Select_Next_Column saturates at sentinel");
      Select_Previous_Column (S);
      Assert (Selected_Column (S) = Natural'Last - 1,
              "Select_Previous_Column moves off sentinel");
      Select_Previous_Column (S2);
      Assert (Has_Column_Selection (S2)
              and then Selected_Column (S2) = Natural'Last,
              "Select_Previous_Column with none selects sentinel");

      --  Scroll helpers mirror scroll_*_by saturation.
      Reset (S);
      Scroll_Down_By (S, 4);
      Assert (Has_Row_Selection (S) and then Selected_Row (S) = 4,
              "Scroll_Down_By from none selects amount");
      Scroll_Down_By (S, 3);
      Assert (Selected_Row (S) = 7, "Scroll_Down_By advances row");
      Scroll_Down_By (S, Natural'Last);
      Assert (Selected_Row (S) = Natural'Last,
              "Scroll_Down_By saturates at sentinel");
      Reset (S);
      Scroll_Down_By (S, 6);
      Scroll_Up_By (S, 4);
      Assert (Selected_Row (S) = 2, "Scroll_Up_By moves row up");
      Scroll_Up_By (S, 4);
      Assert (Selected_Row (S) = 0, "Scroll_Up_By saturates at 0");
      Reset (S2);
      Scroll_Up_By (S2, 3);
      Assert (Has_Row_Selection (S2) and then Selected_Row (S2) = 0,
              "Scroll_Up_By from none selects row 0");

      Reset (S);
      Set_Offset (S, 5);
      Scroll_Right_By (S, 4);
      Assert (Has_Column_Selection (S)
              and then Selected_Column (S) = 4
              and then Offset (S) = 5,
              "Scroll_Right_By selects column and keeps offset");
      Scroll_Right_By (S, Natural'Last);
      Assert (Selected_Column (S) = Natural'Last,
              "Scroll_Right_By saturates at sentinel");
      Reset (S);
      Scroll_Right_By (S, 12);
      Scroll_Left_By (S, 4);
      Assert (Selected_Column (S) = 8,
              "Scroll_Left_By moves column left");
      Scroll_Left_By (S, 20);
      Assert (Selected_Column (S) = 0,
              "Scroll_Left_By saturates at 0");
      Reset (S2);
      Scroll_Left_By (S2, 3);
      Assert (Has_Column_Selection (S2)
              and then Selected_Column (S2) = 0,
              "Scroll_Left_By from none selects column 0");
   end Test_Table_State_Navigation;

   procedure Test_Scrollbar_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Scrollbar_State;
   begin
      Assert (Content_Length (S) = 0
              and then Position (S) = 0
              and then Viewport_Length (S) = 0,
              "scrollbar state defaults to zero");

      Set_Content_Length (S, 10);
      Set_Position (S, 3);
      Set_Viewport_Length (S, 4);
      Assert (Content_Length (S) = 10
              and then Position (S) = 3
              and then Viewport_Length (S) = 4,
              "scrollbar setters and getters round trip");

      Prev (S);
      Assert (Position (S) = 2, "Prev decrements position");
      First (S);
      Prev (S);
      Assert (Position (S) = 0, "Prev saturates at 0");
      Next (S);
      Assert (Position (S) = 1, "Next increments position");
      Last (S);
      Assert (Position (S) = 9, "Last is content length minus one");
      Next (S);
      Assert (Position (S) = 9, "Next clamps at last position");

      Set_Position (S, 42);
      Assert (Position (S) = 42, "Set_Position stores unclamped");
      Next (S);
      Assert (Position (S) = 9, "Next clamps oversized position");

      Set_Content_Length (S, 0);
      Set_Position (S, 5);
      Next (S);
      Assert (Position (S) = 0, "Next with zero content clamps to 0");
      Last (S);
      Assert (Position (S) = 0, "Last with zero content is 0");

      Reset (S);
      Assert (Content_Length (S) = 0
              and then Position (S) = 0
              and then Viewport_Length (S) = 0,
              "scrollbar Reset restores defaults");
   end Test_Scrollbar_State;

   procedure Test_Scrollbar_Scroll
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      S : Scrollbar_State;
   begin
      Set_Content_Length (S, 5);
      Set_Position (S, 2);
      Scroll (S, Forward);
      Assert (Position (S) = 3, "Forward increments position");
      Scroll (S, Backward);
      Assert (Position (S) = 2, "Backward decrements position");
      Scroll (S, Backward);
      Scroll (S, Backward);
      Assert (Position (S) = 0, "Backward saturates at 0");
      Scroll (S, Backward);
      Assert (Position (S) = 0, "Backward stays at 0");
      Scroll (S, Forward);
      Scroll (S, Forward);
      Scroll (S, Forward);
      Scroll (S, Forward);
      Scroll (S, Forward);
      Assert (Position (S) = 4, "Forward clamps at last position");
      Set_Content_Length (S, 0);
      Set_Position (S, 3);
      Scroll (S, Forward);
      Assert (Position (S) = 0, "Forward with zero content clamps to 0");
   end Test_Scrollbar_Scroll;

   procedure Test_Stateful_Dispatch
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Area : constant Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 3, Height => 1);
      Buf : Tui.Buffer.Buffer := Tui.Buffer.Create (Area);
      W : constant Counter_Widget := (null record);
      S : Counter_State;
   begin
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (S.Count = 1, "class-wide Draw dispatches to Render");
      Assert (Tui.Buffer.Symbol_Strings.To_String
                (Tui.Buffer.Get (Buf, 0, 0).Symbol) = "x",
              "custom stateful widget writes buffer");
      Tui.Widgets.Draw (W, Area, Buf, S);
      Assert (S.Count = 2, "state persists across draws");
   end Test_Stateful_Dispatch;

end Test_State;
