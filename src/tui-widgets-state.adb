package body Tui.Widgets.State is

   function Has_Selection (S : List_State) return Boolean is
   begin
      return S.Has_Selection;
   end Has_Selection;

   function Selected (S : List_State) return Natural is
   begin
      if S.Has_Selection then
         return S.Selected;
      else
         return 0;
      end if;
   end Selected;

   function Offset (S : List_State) return Natural is
   begin
      return S.Offset;
   end Offset;

   procedure Set_Selected (S : in out List_State; Index : Natural) is
   begin
      S.Selected := Index;
      S.Has_Selection := True;
   end Set_Selected;

   procedure Clear_Selection (S : in out List_State) is
   begin
      S.Selected := 0;
      S.Has_Selection := False;
      S.Offset := 0;
   end Clear_Selection;

   procedure Select_Next (S : in out List_State) is
      Next : Natural;
   begin
      if not S.Has_Selection then
         Next := 0;
      elsif S.Selected = Natural'Last then
         Next := Natural'Last;
      else
         Next := S.Selected + 1;
      end if;
      S.Selected := Next;
      S.Has_Selection := True;
   end Select_Next;

   procedure Select_Previous (S : in out List_State) is
      Previous : Natural;
   begin
      if not S.Has_Selection then
         Previous := Natural'Last;
      elsif S.Selected = 0 then
         Previous := 0;
      else
         Previous := S.Selected - 1;
      end if;
      S.Selected := Previous;
      S.Has_Selection := True;
   end Select_Previous;

   procedure Select_First (S : in out List_State) is
   begin
      S.Selected := 0;
      S.Has_Selection := True;
   end Select_First;

   procedure Select_Last (S : in out List_State) is
   begin
      S.Selected := Natural'Last;
      S.Has_Selection := True;
   end Select_Last;

   procedure Set_Offset (S : in out List_State; Offset : Natural) is
   begin
      S.Offset := Offset;
   end Set_Offset;

   procedure Reset (S : in out List_State) is
   begin
      S.Selected := 0;
      S.Has_Selection := False;
      S.Offset := 0;
   end Reset;

   function Offset (S : Table_State) return Natural is
   begin
      return S.Offset;
   end Offset;

   procedure Set_Offset (S : in out Table_State; Offset : Natural) is
   begin
      S.Offset := Offset;
   end Set_Offset;

   function Has_Row_Selection (S : Table_State) return Boolean is
   begin
      return S.Has_Row;
   end Has_Row_Selection;

   function Selected_Row (S : Table_State) return Natural is
   begin
      if S.Has_Row then
         return S.Row_Selected;
      else
         return 0;
      end if;
   end Selected_Row;

   procedure Select_Row (S : in out Table_State; Row : Natural) is
   begin
      S.Row_Selected := Row;
      S.Has_Row := True;
   end Select_Row;

   procedure Clear_Row_Selection (S : in out Table_State) is
   begin
      S.Row_Selected := 0;
      S.Has_Row := False;
      S.Offset := 0;
   end Clear_Row_Selection;

   function Has_Column_Selection (S : Table_State) return Boolean is
   begin
      return S.Has_Column;
   end Has_Column_Selection;

   function Selected_Column (S : Table_State) return Natural is
   begin
      if S.Has_Column then
         return S.Column_Selected;
      else
         return 0;
      end if;
   end Selected_Column;

   procedure Select_Column (S : in out Table_State; Column : Natural) is
   begin
      S.Column_Selected := Column;
      S.Has_Column := True;
   end Select_Column;

   procedure Clear_Column_Selection (S : in out Table_State) is
   begin
      S.Column_Selected := 0;
      S.Has_Column := False;
   end Clear_Column_Selection;

   function Has_Cell_Selection (S : Table_State) return Boolean is
   begin
      return S.Has_Row and then S.Has_Column;
   end Has_Cell_Selection;

   procedure Selected_Cell
     (S      : Table_State;
      Row    : out Natural;
      Column : out Natural)
   is
   begin
      if S.Has_Row and then S.Has_Column then
         Row := S.Row_Selected;
         Column := S.Column_Selected;
      else
         Row := 0;
         Column := 0;
      end if;
   end Selected_Cell;

   procedure Select_Cell
     (S      : in out Table_State;
      Row    : Natural;
      Column : Natural)
   is
   begin
      S.Row_Selected := Row;
      S.Has_Row := True;
      S.Column_Selected := Column;
      S.Has_Column := True;
   end Select_Cell;

   procedure Clear_Cell_Selection (S : in out Table_State) is
   begin
      S.Row_Selected := 0;
      S.Has_Row := False;
      S.Column_Selected := 0;
      S.Has_Column := False;
      S.Offset := 0;
   end Clear_Cell_Selection;

   function Add_Sat (A, B : Natural) return Natural is
     (if B > Natural'Last - A then Natural'Last else A + B);

   function Sub_Sat (A, B : Natural) return Natural is
     (if B >= A then 0 else A - B);

   procedure Select_Next (S : in out Table_State) is
      Next : constant Natural :=
        (if S.Has_Row then Add_Sat (S.Row_Selected, 1) else 0);
   begin
      S.Row_Selected := Next;
      S.Has_Row := True;
   end Select_Next;

   procedure Select_Previous (S : in out Table_State) is
      Previous : constant Natural :=
        (if S.Has_Row then Sub_Sat (S.Row_Selected, 1)
         else Natural'Last);
   begin
      S.Row_Selected := Previous;
      S.Has_Row := True;
   end Select_Previous;

   procedure Select_First (S : in out Table_State) is
   begin
      S.Row_Selected := 0;
      S.Has_Row := True;
   end Select_First;

   procedure Select_Last (S : in out Table_State) is
   begin
      S.Row_Selected := Natural'Last;
      S.Has_Row := True;
   end Select_Last;

   procedure Select_Next_Column (S : in out Table_State) is
      Next : constant Natural :=
        (if S.Has_Column then Add_Sat (S.Column_Selected, 1) else 0);
   begin
      S.Column_Selected := Next;
      S.Has_Column := True;
   end Select_Next_Column;

   procedure Select_Previous_Column (S : in out Table_State) is
      Previous : constant Natural :=
        (if S.Has_Column then Sub_Sat (S.Column_Selected, 1)
         else Natural'Last);
   begin
      S.Column_Selected := Previous;
      S.Has_Column := True;
   end Select_Previous_Column;

   procedure Select_First_Column (S : in out Table_State) is
   begin
      S.Column_Selected := 0;
      S.Has_Column := True;
   end Select_First_Column;

   procedure Select_Last_Column (S : in out Table_State) is
   begin
      S.Column_Selected := Natural'Last;
      S.Has_Column := True;
   end Select_Last_Column;

   procedure Scroll_Down_By
     (S      : in out Table_State;
      Amount : Natural)
   is
      Base : constant Natural :=
        (if S.Has_Row then S.Row_Selected else 0);
   begin
      S.Row_Selected := Add_Sat (Base, Amount);
      S.Has_Row := True;
   end Scroll_Down_By;

   procedure Scroll_Up_By
     (S      : in out Table_State;
      Amount : Natural)
   is
      Base : constant Natural :=
        (if S.Has_Row then S.Row_Selected else 0);
   begin
      S.Row_Selected := Sub_Sat (Base, Amount);
      S.Has_Row := True;
   end Scroll_Up_By;

   procedure Scroll_Right_By
     (S      : in out Table_State;
      Amount : Natural)
   is
      Base : constant Natural :=
        (if S.Has_Column then S.Column_Selected else 0);
   begin
      S.Column_Selected := Add_Sat (Base, Amount);
      S.Has_Column := True;
   end Scroll_Right_By;

   procedure Scroll_Left_By
     (S      : in out Table_State;
      Amount : Natural)
   is
      Base : constant Natural :=
        (if S.Has_Column then S.Column_Selected else 0);
   begin
      S.Column_Selected := Sub_Sat (Base, Amount);
      S.Has_Column := True;
   end Scroll_Left_By;

   procedure Reset (S : in out Table_State) is
   begin
      S.Row_Selected := 0;
      S.Has_Row := False;
      S.Column_Selected := 0;
      S.Has_Column := False;
      S.Offset := 0;
   end Reset;

   function Content_Length (S : Scrollbar_State) return Natural is
   begin
      return S.Content_Length;
   end Content_Length;

   procedure Set_Content_Length
     (S      : in out Scrollbar_State;
      Length : Natural)
   is
   begin
      S.Content_Length := Length;
   end Set_Content_Length;

   function Position (S : Scrollbar_State) return Natural is
   begin
      return S.Position;
   end Position;

   procedure Set_Position (S : in out Scrollbar_State; Pos : Natural) is
   begin
      S.Position := Pos;
   end Set_Position;

   function Viewport_Length (S : Scrollbar_State) return Natural is
   begin
      return S.Viewport_Length;
   end Viewport_Length;

   procedure Set_Viewport_Length
     (S      : in out Scrollbar_State;
      Length : Natural)
   is
   begin
      S.Viewport_Length := Length;
   end Set_Viewport_Length;

   procedure Prev (S : in out Scrollbar_State) is
   begin
      if S.Position > 0 then
         S.Position := S.Position - 1;
      end if;
   end Prev;

   procedure Next (S : in out Scrollbar_State) is
      Limit : constant Natural :=
        (if S.Content_Length = 0 then 0 else S.Content_Length - 1);
      Incremented : constant Natural :=
        (if S.Position = Natural'Last then Natural'Last else S.Position + 1);
   begin
      if Incremented < Limit then
         S.Position := Incremented;
      else
         S.Position := Limit;
      end if;
   end Next;

   procedure First (S : in out Scrollbar_State) is
   begin
      S.Position := 0;
   end First;

   procedure Last (S : in out Scrollbar_State) is
   begin
      if S.Content_Length = 0 then
         S.Position := 0;
      else
         S.Position := S.Content_Length - 1;
      end if;
   end Last;

   procedure Scroll
     (S         : in out Scrollbar_State;
      Direction : Scroll_Direction)
   is
   begin
      case Direction is
         when Forward =>
            Next (S);
         when Backward =>
            Prev (S);
      end case;
   end Scroll;

   procedure Reset (S : in out Scrollbar_State) is
   begin
      S.Content_Length := 0;
      S.Position := 0;
      S.Viewport_Length := 0;
   end Reset;

end Tui.Widgets.State;
