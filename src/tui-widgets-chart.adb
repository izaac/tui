with Tui.Canvas;
with Tui.Chart_Math;
with Tui.Symbols;
with Tui.Unicode;

package body Tui.Widgets.Chart is

   use Ada.Strings.Unbounded;
   use type Tui.Geometry.Coordinate;
   use type Tui.Widgets.Block.Border_Kind;

   subtype LLF is Long_Long_Float;
   subtype LLI is Long_Long_Integer;

   type Float_Bounds is record
      Min : LLF := 0.0;
      Max : LLF := 1.0;
   end record;

   type Layout_Info is record
      Valid       : Boolean := False;
      Title_X_Set : Boolean := False;
      Title_X     : Tui.Geometry.Coordinate := 0;
      Title_X_Row : Tui.Geometry.Coordinate := 0;
      Title_Y_Set : Boolean := False;
      Title_Y_X   : Tui.Geometry.Coordinate := 0;
      Title_Y_Row : Tui.Geometry.Coordinate := 0;
      Label_X_Set : Boolean := False;
      Label_X_Row : Tui.Geometry.Coordinate := 0;
      Label_Y_Set : Boolean := False;
      Label_Y_X   : Tui.Geometry.Coordinate := 0;
      Axis_X_Set  : Boolean := False;
      Axis_X_Row  : Tui.Geometry.Coordinate := 0;
      Axis_Y_Set  : Boolean := False;
      Axis_Y_X    : Tui.Geometry.Coordinate := 0;
      Legend_Set  : Boolean := False;
      Legend      : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 0, Height => 0);
      Graph       : Tui.Geometry.Rect :=
        (X => 0, Y => 0, Width => 0, Height => 0);
   end record;

   --  Builders

   function Make_Dataset
     (Name      : String := "";
      Data      : Data_Vectors.Vector := Data_Vectors.Empty_Vector;
      Kind      : Graph_Type := Scatter;
      Mark      : Marker := Dot;
      Style     : Tui.Style.Style := Tui.Style.Default_Style;
      Fill_To_Y : Float := 0.0) return Dataset
   is
      --  IEEE NaN/Infinity values are stored as supplied and filtered
      --  by Finite before arithmetic; validity checks would reject them at
      --  storage time under -gnatVa, so suppress only this store.
      pragma Suppress (Validity_Check);
   begin
      return
        (Name        => To_Unbounded_String (Name),
         Data        => Data,
         Kind        => Kind,
         Plot_Marker => Mark,
         Style       => Style,
         Fill_To_Y   => Fill_To_Y);
   end Make_Dataset;

   function Set_Name (Self : Dataset; Name : String) return Dataset is
      Result : Dataset := Self;
   begin
      Result.Name := To_Unbounded_String (Name);
      return Result;
   end Set_Name;

   function Set_Data
     (Self : Dataset; Data : Data_Vectors.Vector) return Dataset
   is
      Result : Dataset := Self;
   begin
      Result.Data := Data;
      return Result;
   end Set_Data;

   function Add_Point
     (Self : Dataset; X, Y : Float) return Dataset
   is
      Result : Dataset := Self;
      --  Non-finite points are filtered before plotting; suppress the
      --  storage validity check so NaN/Infinity can be carried to Finite.
      pragma Suppress (Validity_Check);
   begin
      Result.Data.Append (Data_Point'(X => X, Y => Y));
      return Result;
   end Add_Point;

   function Set_Graph_Type
     (Self : Dataset; Kind : Graph_Type) return Dataset
   is
      Result : Dataset := Self;
   begin
      Result.Kind := Kind;
      return Result;
   end Set_Graph_Type;

   function Set_Marker (Self : Dataset; Mark : Marker) return Dataset is
      Result : Dataset := Self;
   begin
      Result.Plot_Marker := Mark;
      return Result;
   end Set_Marker;

   function Set_Style
     (Self : Dataset; Style : Tui.Style.Style) return Dataset
   is
      Result : Dataset := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Set_Fill_To_Y (Self : Dataset; Y : Float) return Dataset is
      Result : Dataset := Self;
      --  Fill_To_Y may be non-finite; Render_Dataset guards it.
      pragma Suppress (Validity_Check);
   begin
      Result.Fill_To_Y := Y;
      return Result;
   end Set_Fill_To_Y;

   function Make_Axis
     (Title           : String := "";
      Has_Bounds      : Boolean := False;
      Min             : Float := 0.0;
      Max             : Float := 1.0;
      Labels          : Label_Vectors.Vector :=
        Label_Vectors.Empty_Vector;
      Label_Alignment : Tui.Text.Alignment := Tui.Text.Left;
      Style           : Tui.Style.Style := Tui.Style.Default_Style)
      return Axis
   is
      --  Bounds may be non-finite; Resolve_Bounds filters them.
      pragma Suppress (Validity_Check);
   begin
      return
        (Title           => To_Unbounded_String (Title),
         Has_Bounds      => Has_Bounds,
         Min             => Min,
         Max             => Max,
         Labels          => Labels,
         Label_Alignment => Label_Alignment,
         Style           => Style);
   end Make_Axis;

   function Set_Title (Self : Axis; Title : String) return Axis is
      Result : Axis := Self;
   begin
      Result.Title := To_Unbounded_String (Title);
      return Result;
   end Set_Title;

   function Set_Bounds
     (Self : Axis; Min, Max : Float) return Axis
   is
      Result : Axis := Self;
      --  Bounds may be non-finite; Resolve_Bounds filters them.
      pragma Suppress (Validity_Check);
   begin
      Result.Has_Bounds := True;
      Result.Min := Min;
      Result.Max := Max;
      return Result;
   end Set_Bounds;

   function Clear_Bounds (Self : Axis) return Axis is
      Result : Axis := Self;
   begin
      Result.Has_Bounds := False;
      return Result;
   end Clear_Bounds;

   function Set_Labels
     (Self : Axis; Labels : Label_Vectors.Vector) return Axis
   is
      Result : Axis := Self;
   begin
      Result.Labels := Labels;
      return Result;
   end Set_Labels;

   function Add_Label (Self : Axis; Label : String) return Axis is
      Result : Axis := Self;
   begin
      Result.Labels.Append (To_Unbounded_String (Label));
      return Result;
   end Add_Label;

   function Set_Label_Alignment
     (Self : Axis; Align : Tui.Text.Alignment) return Axis
   is
      Result : Axis := Self;
   begin
      Result.Label_Alignment := Align;
      return Result;
   end Set_Label_Alignment;

   function Set_Style (Self : Axis; Style : Tui.Style.Style) return Axis is
      Result : Axis := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   function Make
     (Datasets      : Dataset_Vectors.Vector :=
        Dataset_Vectors.Empty_Vector;
      X_Axis        : Axis := Default_Axis;
      Y_Axis        : Axis := Default_Axis;
      Block         : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style         : Tui.Style.Style := Tui.Style.Default_Style;
      Legend        : Legend_Position := Top_Right;
      Hidden_Legend : Boolean := False) return Chart
   is
   begin
      return Result : Chart do
         Result.Datasets := Datasets;
         Result.X_Axis := X_Axis;
         Result.Y_Axis := Y_Axis;
         Result.Block := Block;
         Result.Style := Style;
         Result.Legend := Legend;
         Result.Hidden_Legend := Hidden_Legend;
      end return;
   end Make;

   function Set_Datasets
     (Self     : Chart;
      Datasets : Dataset_Vectors.Vector) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Datasets := Datasets;
      return Result;
   end Set_Datasets;

   function Add_Dataset (Self : Chart; Item : Dataset) return Chart is
      Result : Chart := Self;
   begin
      Result.Datasets.Append (Item);
      return Result;
   end Add_Dataset;

   function Set_X_Axis (Self : Chart; Value : Axis) return Chart is
      Result : Chart := Self;
   begin
      Result.X_Axis := Value;
      return Result;
   end Set_X_Axis;

   function Set_Y_Axis (Self : Chart; Value : Axis) return Chart is
      Result : Chart := Self;
   begin
      Result.Y_Axis := Value;
      return Result;
   end Set_Y_Axis;

   function Set_X_Bounds
     (Self : Chart; Min, Max : Float) return Chart
   is
      Result : Chart := Self;
   begin
      Result.X_Axis := Set_Bounds (Result.X_Axis, Min, Max);
      return Result;
   end Set_X_Bounds;

   function Set_Y_Bounds
     (Self : Chart; Min, Max : Float) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Y_Axis := Set_Bounds (Result.Y_Axis, Min, Max);
      return Result;
   end Set_Y_Bounds;

   function Set_Legend_Position
     (Self : Chart; Pos : Legend_Position) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Legend := Pos;
      Result.Hidden_Legend := False;
      return Result;
   end Set_Legend_Position;

   function Set_Hidden_Legend
     (Self : Chart; Hidden : Boolean := True) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Hidden_Legend := Hidden;
      return Result;
   end Set_Hidden_Legend;

   function Set_Block
     (Self : Chart; Block : Tui.Widgets.Block.Block) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Block := Block;
      return Result;
   end Set_Block;

   function Set_Style (Self : Chart; Style : Tui.Style.Style) return Chart
   is
      Result : Chart := Self;
   begin
      Result.Style := Style;
      return Result;
   end Set_Style;

   --  Numeric and text helpers

   function Finite (V : Float) return Boolean;
   function Floor_To_Int (X : LLF) return LLI;
   function Round_To_Int (X : LLF) return LLI;
   function Expand (Lo, Hi : LLF) return Float_Bounds;
   function Resolve_Bounds
     (A        : Axis;
      Use_X    : Boolean;
      Datasets : Dataset_Vectors.Vector) return Float_Bounds;
   function Marker_Res_Y (M : Marker) return Positive;
   function To_Canvas_Marker (M : Marker) return Tui.Canvas.Marker;
   procedure Map_Bounded
     (X, Y           : LLF;
      XB, YB         : Float_Bounds;
      Grid_W, Grid_H : LLI;
      GX, GY         : out LLI);
   procedure Clip_Segment
     (X1, Y1, X2, Y2 : in out LLF;
      XB, YB         : Float_Bounds;
      Visible        : out Boolean);
   procedure Fill_Segment
     (Cv : in out Tui.Canvas.Canvas;
      X1, Y1, X2, Y2 : Integer;
      Fill_Y : Integer;
      Max_X, Max_Y : Integer);
   function Label_Width (S : Unbounded_String) return Natural;
   procedure Draw_Text
     (B      : in out Tui.Buffer.Buffer;
      Clip   : Tui.Geometry.Rect;
      Row    : Tui.Geometry.Coordinate;
      X      : Tui.Geometry.Coordinate;
      W      : Natural;
      S      : String;
      Align  : Tui.Text.Alignment;
      Style  : Tui.Style.Style);
   procedure Put_Glyph
     (B    : in out Tui.Buffer.Buffer;
      Clip : Tui.Geometry.Rect;
      X, Y : Tui.Geometry.Coordinate;
      Sym  : String;
      St   : Tui.Style.Style);
   function Legend_Rect
     (Pos       : Legend_Position;
      Area      : Tui.Geometry.Rect;
      W, H      : LLI;
      X_Title_W : LLI;
      Y_Title_W : LLI;
      Ok        : out Boolean) return Tui.Geometry.Rect;
   function Compute_Layout
     (Self       : Chart;
      Chart_Area : Tui.Geometry.Rect) return Layout_Info;
   procedure Render_Dataset
     (B      : in out Tui.Buffer.Buffer;
      Graph  : Tui.Geometry.Rect;
      D      : Dataset;
      XB, YB : Float_Bounds;
      Base   : Tui.Style.Style);

   function Finite (V : Float) return Boolean is
      --  Compares IEEE values directly to reject NaN and infinities; the
      --  comparison itself needs validity checks suppressed under -gnatVa
      --  because NaN/Infinity are invalid Ada floating values.
      pragma Suppress (Validity_Check);
   begin
      return V <= Float'Last and then V >= -Float'Last;
   end Finite;

   function Floor_To_Int (X : LLF) return LLI is
      N : constant LLI := LLI (X);
   begin
      if LLF (N) > X and then N > LLI'First then
         return N - 1;
      end if;
      return N;
   end Floor_To_Int;

   function Round_To_Int (X : LLF) return LLI is
   begin
      if X >= 0.0 then
         return Floor_To_Int (X + 0.5);
      else
         return -Floor_To_Int (-X + 0.5);
      end if;
   end Round_To_Int;

   function Coord (V : LLI) return Tui.Geometry.Coordinate is
     (Tui.Chart_Math.Clamp_Coordinate (V));

   function Expand (Lo, Hi : LLF) return Float_Bounds is
      L : LLF := Lo;
      H : LLF := Hi;
      Span : LLF;
   begin
      if L > H then
         Span := L;
         L := H;
         H := Span;
      end if;
      if H > L then
         return (Min => L, Max => H);
      end if;
      if L /= 0.0 then
         Span := abs (L) * 0.05;
         if Span = 0.0 then
            Span := 0.5;
         end if;
      else
         Span := 0.5;
      end if;
      return (Min => L - Span, Max => H + Span);
   end Expand;

   function Resolve_Bounds
     (A        : Axis;
      Use_X    : Boolean;
      Datasets : Dataset_Vectors.Vector) return Float_Bounds
   is
      Found : Boolean := False;
      Lo    : LLF := 0.0;
      Hi    : LLF := 0.0;
      V     : LLF;
      --  Axis bounds and data may contain IEEE NaN/Infinity supplied by
      --  callers; validity checks would raise before Finite can reject
      --  them under -gnatVa, so suppress them in this scanning helper
      --  only (all arithmetic still uses explicit finite guards).
      pragma Suppress (Validity_Check);
   begin
      if A.Has_Bounds and then Finite (A.Min)
        and then Finite (A.Max)
      then
         return Expand (LLF (A.Min), LLF (A.Max));
      end if;
      for D of Datasets loop
         for P of D.Data loop
            if Finite (P.X) and then Finite (P.Y) then
               declare
                  Raw : constant Float := (if Use_X then P.X else P.Y);
               begin
                  V := LLF (Raw);
                  if not Found then
                     Lo := V;
                     Hi := V;
                     Found := True;
                  else
                     if V < Lo then
                        Lo := V;
                     end if;
                     if V > Hi then
                        Hi := V;
                     end if;
                  end if;
               end;
            end if;
         end loop;
      end loop;
      if not Found then
         return (Min => 0.0, Max => 1.0);
      end if;
      return Expand (Lo, Hi);
   end Resolve_Bounds;

   function To_Math_Marker (M : Marker) return Tui.Chart_Math.Marker_Kind;
   function To_Math_Marker (M : Marker) return Tui.Chart_Math.Marker_Kind is
   begin
      case M is
         when Braille =>
            return Tui.Chart_Math.Braille;
         when Dot =>
            return Tui.Chart_Math.Dot;
         when Block =>
            return Tui.Chart_Math.Block;
         when Bar =>
            return Tui.Chart_Math.Bar;
         when HalfBlock =>
            return Tui.Chart_Math.HalfBlock;
         when Quadrant =>
            return Tui.Chart_Math.Quadrant;
      end case;
   end To_Math_Marker;

   function Marker_Res_X (M : Marker) return Positive is
     (Tui.Chart_Math.Res_X (To_Math_Marker (M)));

   function Marker_Res_Y (M : Marker) return Positive is
     (Tui.Chart_Math.Res_Y (To_Math_Marker (M)));

   function Canvas_Max_Cols (M : Marker) return Natural is
     (Tui.Chart_Math.Max_Cols (To_Math_Marker (M)));

   function Canvas_Max_Rows (M : Marker) return Natural is
     (Tui.Chart_Math.Max_Rows (To_Math_Marker (M)));

   function To_Canvas_Marker (M : Marker) return Tui.Canvas.Marker is
   begin
      case M is
         when Braille =>
            return Tui.Canvas.Braille;
         when Dot =>
            return Tui.Canvas.Dot;
         when Block =>
            return Tui.Canvas.Block;
         when Bar =>
            return Tui.Canvas.Bar;
         when HalfBlock =>
            return Tui.Canvas.HalfBlock;
         when Quadrant =>
            return Tui.Canvas.Quadrant;
      end case;
   end To_Canvas_Marker;

   procedure Map_Bounded
     (X, Y           : LLF;
      XB, YB         : Float_Bounds;
      Grid_W, Grid_H : LLI;
      GX, GY         : out LLI)
   is
      TX : LLF := (X - XB.Min) / (XB.Max - XB.Min);
      TY : LLF := (YB.Max - Y) / (YB.Max - YB.Min);
   begin
      if TX < 0.0 then
         TX := 0.0;
      elsif TX > 1.0 then
         TX := 1.0;
      end if;
      if TY < 0.0 then
         TY := 0.0;
      elsif TY > 1.0 then
         TY := 1.0;
      end if;
      GX := Round_To_Int (TX * LLF (Grid_W - 1));
      GY := Round_To_Int (TY * LLF (Grid_H - 1));
      GX := LLI'Max (0, LLI'Min (Grid_W - 1, GX));
      GY := LLI'Max (0, LLI'Min (Grid_H - 1, GY));
   end Map_Bounded;

   procedure Clip_Segment
     (X1, Y1, X2, Y2 : in out LLF;
      XB, YB         : Float_Bounds;
      Visible        : out Boolean)
   is
      Dx : constant LLF := X2 - X1;
      Dy : constant LLF := Y2 - Y1;
      T0 : LLF := 0.0;
      T1 : LLF := 1.0;
      P  : array (1 .. 4) of LLF;
      Q  : array (1 .. 4) of LLF;
      R  : LLF;
   begin
      Visible := False;
      P := [-Dx, Dx, -Dy, Dy];
      Q := [X1 - XB.Min, XB.Max - X1, Y1 - YB.Min, YB.Max - Y1];
      for I in 1 .. 4 loop
         if P (I) = 0.0 then
            if Q (I) < 0.0 then
               return;
            end if;
         else
            R := Q (I) / P (I);
            if P (I) < 0.0 then
               if R > T0 then
                  T0 := R;
               end if;
            else
               if R < T1 then
                  T1 := R;
               end if;
            end if;
            if T0 > T1 then
               return;
            end if;
         end if;
      end loop;
      X1 := X1 + T0 * Dx;
      Y1 := Y1 + T0 * Dy;
      X2 := X1 + (T1 - T0) * Dx;
      Y2 := Y1 + (T1 - T0) * Dy;
      Visible := True;
   end Clip_Segment;

   procedure Fill_Segment
     (Cv : in out Tui.Canvas.Canvas;
      X1, Y1, X2, Y2 : Integer;
      Fill_Y : Integer;
      Max_X, Max_Y : Integer)
   is
      DX : constant LLI := abs (LLI (X2) - LLI (X1));
      DY : constant LLI := -abs (LLI (Y2) - LLI (Y1));
      SX : constant LLI := (if X1 < X2 then 1 else -1);
      SY : constant LLI := (if Y1 < Y2 then 1 else -1);
      Err : LLI := DX + DY;
      X : LLI := LLI (X1);
      Y : LLI := LLI (Y1);
      E2 : LLI;
      Lo, Hi : LLI;
   begin
      loop
         if X >= 0 and then X <= LLI (Max_X) then
            Lo := LLI'Min (Y, LLI (Fill_Y));
            Hi := LLI'Max (Y, LLI (Fill_Y));
            if Lo < 0 then
               Lo := 0;
            end if;
            if Hi > LLI (Max_Y) then
               Hi := LLI (Max_Y);
            end if;
            if Lo <= Hi then
               for V in Lo .. Hi loop
                  Tui.Canvas.Set_Dot
                    (Cv, Tui.Canvas.Dot_Size (X),
                     Tui.Canvas.Dot_Size (V));
               end loop;
            end if;
         end if;
         exit when X = LLI (X2) and then Y = LLI (Y2);
         E2 := 2 * Err;
         if E2 >= DY then
            Err := Err + DY;
            X := X + SX;
         end if;
         if E2 <= DX then
            Err := Err + DX;
            Y := Y + SY;
         end if;
      end loop;
   end Fill_Segment;

   function Label_Width (S : Unbounded_String) return Natural is
      T : constant String := To_String (S);
   begin
      if T'Length = 0 then
         return 0;
      end if;
      return Tui.Unicode.Display_Width (T);
   end Label_Width;

   procedure Draw_Text
     (B      : in out Tui.Buffer.Buffer;
      Clip   : Tui.Geometry.Rect;
      Row    : Tui.Geometry.Coordinate;
      X      : Tui.Geometry.Coordinate;
      W      : Natural;
      S      : String;
      Align  : Tui.Text.Alignment;
      Style  : Tui.Style.Style)
   is
      Area   : constant Tui.Geometry.Rect :=
        (X => X, Y => Row, Width => Tui.Geometry.Coordinate (W),
         Height => 1);
      Text_W : constant Natural :=
        (if S'Length = 0 then 0
         else Tui.Unicode.Display_Width (S));
      Start_X : Tui.Geometry.Coordinate := X;
   begin
      if W = 0 or else S'Length = 0 or else not Tui.Geometry.Contains
        (Clip, X, Row)
      then
         return;
      end if;
      if Text_W < W then
         case Align is
            when Tui.Text.Left =>
               Start_X := X;
            when Tui.Text.Center =>
               Start_X := X + Tui.Geometry.Coordinate ((W - Text_W) / 2);
            when Tui.Text.Right =>
               Start_X := X + Tui.Geometry.Coordinate (W - Text_W);
         end case;
      end if;
      Tui.Buffer.Set_Line_Clipped
        (B, Start_X, Row,
         Tui.Text.To_Line (S, Style => Style),
         Clip => Area, Max_Width => W);
   end Draw_Text;

   procedure Put_Glyph
     (B    : in out Tui.Buffer.Buffer;
      Clip : Tui.Geometry.Rect;
      X, Y : Tui.Geometry.Coordinate;
      Sym  : String;
      St   : Tui.Style.Style)
   is
      Cell_Clip : constant Tui.Geometry.Rect :=
        (X => X, Y => Y, Width => 1, Height => 1);
   begin
      if not Tui.Geometry.Contains (Clip, X, Y)
        or else not Tui.Geometry.Contains (Tui.Buffer.Area (B), X, Y)
      then
         return;
      end if;
      Tui.Buffer.Set_Line_Clipped
        (B, X, Y, Tui.Text.To_Line (Sym, Style => St),
         Clip => Cell_Clip, Max_Width => 1);
   end Put_Glyph;

   function Legend_Rect
     (Pos       : Legend_Position;
      Area      : Tui.Geometry.Rect;
      W, H      : LLI;
      X_Title_W : LLI;
      Y_Title_W : LLI;
      Ok        : out Boolean) return Tui.Geometry.Rect
   is
      L  : constant LLI := LLI (Area.X);
      T  : constant LLI := LLI (Area.Y);
      R  : constant LLI := L + LLI (Area.Width);
      B  : constant LLI := T + LLI (Area.Height);
      AW : constant LLI := LLI (Area.Width);
      AH : constant LLI := LLI (Area.Height);
      X  : LLI := L;
      Y  : LLI := T;
      Margin : constant LLI :=
        AH - H - (if X_Title_W /= 0 then 1 else 0)
        - (if Y_Title_W /= 0 then 1 else 0);
   begin
      Ok := False;
      if Margin < 0 or else W <= 0 or else H <= 0 then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      case Pos is
         when Top_Right =>
            X := R - W;
            Y := T;
            if W + Y_Title_W > AW then
               Y := T + 1;
            end if;
         when Top_Left =>
            X := L;
            Y := (if Y_Title_W /= 0 then T + 1 else T);
         when Top =>
            X := L + (AW - W) / 2;
            Y := T;
            if Y_Title_W > (AW - W) / 2 then
               Y := T + 1;
            end if;
         when Left =>
            X := L;
            Y := T + (AH - H) / 2;
            if Y_Title_W /= 0 then
               Y := Y + 1;
            end if;
            if X_Title_W /= 0 then
               Y := LLI'Max (T, Y - 1);
            end if;
         when Right =>
            X := R - W;
            Y := T + (AH - H) / 2;
            if Y_Title_W /= 0 then
               Y := Y + 1;
            end if;
            if X_Title_W /= 0 then
               Y := LLI'Max (T, Y - 1);
            end if;
         when Bottom_Left =>
            X := L;
            Y := B - H;
            if X_Title_W + W > AW then
               Y := Y - 1;
            end if;
         when Bottom_Right =>
            X := R - W;
            Y := B - H;
            if X_Title_W /= 0 then
               Y := Y - 1;
            end if;
         when Bottom =>
            X := L + (AW - W) / 2;
            Y := B - H;
            if X + W > R - X_Title_W then
               Y := Y - 1;
            end if;
      end case;
      if X < L or else Y < T or else X + W > R or else Y + H > B then
         return (X => 0, Y => 0, Width => 0, Height => 0);
      end if;
      Ok := True;
      return
        (X      => Coord (X),
         Y      => Coord (Y),
         Width  => Tui.Geometry.Coordinate (W),
         Height => Tui.Geometry.Coordinate (H));
   end Legend_Rect;

   function Compute_Layout
     (Self       : Chart;
      Chart_Area : Tui.Geometry.Rect) return Layout_Info
   is
      Result : Layout_Info;
      L : constant LLI := LLI (Chart_Area.X);
      R : constant LLI := L + LLI (Chart_Area.Width);
      T : constant LLI := LLI (Chart_Area.Y);
      B : constant LLI := T + LLI (Chart_Area.Height);
      X : LLI := L;
      Y : LLI := B - 1;
   begin
      if Tui.Geometry.Is_Empty (Chart_Area) then
         return Result;
      end if;
      if not Self.X_Axis.Labels.Is_Empty and then Y > T then
         Result.Label_X_Set := True;
         Result.Label_X_Row := Coord (Y);
         Y := Y - 1;
      end if;
      if not Self.Y_Axis.Labels.Is_Empty then
         Result.Label_Y_Set := True;
         Result.Label_Y_X := Coord (X);
      end if;
      declare
         Has_Y_Axis : constant Boolean :=
           not Self.Y_Axis.Labels.Is_Empty;
         Max_W : LLI := 0;
      begin
         for Item of Self.Y_Axis.Labels loop
            declare
               LW : constant LLI := LLI (Label_Width (Item));
            begin
               if LW > Max_W then
                  Max_W := LW;
               end if;
            end;
         end loop;
         if not Self.X_Axis.Labels.Is_Empty then
            declare
               W  : constant LLI :=
                 LLI (Label_Width (Self.X_Axis.Labels (1)));
               FW : LLI := 0;
            begin
               case Self.X_Axis.Label_Alignment is
                  when Tui.Text.Left =>
                     FW := LLI'Max (0, W - (if Has_Y_Axis then 1 else 0));
                  when Tui.Text.Center =>
                     FW := W / 2;
                  when Tui.Text.Right =>
                     FW := 0;
               end case;
               if FW > Max_W then
                  Max_W := FW;
               end if;
            end;
         end if;
         if Max_W > LLI (Chart_Area.Width) / 3 then
            Max_W := LLI (Chart_Area.Width) / 3;
         end if;
         X := X + Max_W;
      end;
      if not Self.X_Axis.Labels.Is_Empty and then Y > T then
         Result.Axis_X_Set := True;
         Result.Axis_X_Row := Coord (Y);
         Y := Y - 1;
      end if;
      if not Self.Y_Axis.Labels.Is_Empty and then X + 1 < R then
         Result.Axis_Y_Set := True;
         Result.Axis_Y_X := Coord (X);
         X := X + 1;
      end if;
      declare
         GW : constant LLI := R - X;
         GH : constant LLI := Y - T + 1;
      begin
         if GW <= 0 or else GH <= 0 then
            return Result;
         end if;
         Result.Graph :=
           (X      => Coord (X),
            Y      => Coord (T),
            Width  => Tui.Geometry.Coordinate (GW),
            Height => Tui.Geometry.Coordinate (GH));
         Result.Valid := True;
         if Length (Self.X_Axis.Title) > 0 then
            declare
               TW : constant LLI :=
                 LLI (Label_Width (Self.X_Axis.Title));
            begin
               if TW < GW and then GH > 2 then
                  Result.Title_X_Set := True;
                  Result.Title_X := Coord (X + GW - TW);
                  Result.Title_X_Row := Coord (Y);
               end if;
            end;
         end if;
         if Length (Self.Y_Axis.Title) > 0 then
            declare
               TW : constant LLI :=
                 LLI (Label_Width (Self.Y_Axis.Title));
            begin
               if TW + 1 < GW and then GH > 2 then
                  Result.Title_Y_Set := True;
                  Result.Title_Y_X := Coord (X);
                  Result.Title_Y_Row := Coord (T);
               end if;
            end;
         end if;
         if not Self.Hidden_Legend then
            declare
               Count   : LLI := 0;
               Inner_W : LLI := 0;
               Any     : Boolean := False;
               LW      : LLI;
            begin
               for D of Self.Datasets loop
                  if Length (D.Name) > 0 then
                     LW := LLI (Label_Width (D.Name));
                     if LW > 0 then
                        if LW > Inner_W then
                           Inner_W := LW;
                        end if;
                        Count := Count + 1;
                        Any := True;
                     end if;
                  end if;
               end loop;
               if Any and then Inner_W > 0 then
                  declare
                     LW_Tot : constant LLI := Inner_W + 2;
                     LH_Tot : constant LLI := Count + 2;
                     XT_W   : constant LLI :=
                       (if Result.Title_X_Set
                        then LLI (Label_Width (Self.X_Axis.Title))
                        else 0);
                     YT_W   : constant LLI :=
                       (if Result.Title_Y_Set
                        then LLI (Label_Width (Self.Y_Axis.Title))
                        else 0);
                     Ok : Boolean;
                     LR : Tui.Geometry.Rect;
                  begin
                     if LW_Tot <= GW and then LH_Tot <= GH then
                        LR := Legend_Rect
                          (Self.Legend, Result.Graph, LW_Tot, LH_Tot,
                           XT_W, YT_W, Ok);
                        if Ok then
                           Result.Legend_Set := True;
                           Result.Legend := LR;
                        end if;
                     end if;
                  end;
               end if;
            end;
         end if;
      end;
      return Result;
   end Compute_Layout;

   procedure Render_Dataset
     (B      : in out Tui.Buffer.Buffer;
      Graph  : Tui.Geometry.Rect;
      D      : Dataset;
      XB, YB : Float_Bounds;
      Base   : Tui.Style.Style)
   is
      --  Canvas.Dot_Size bounds dot coordinates (0 .. 4096), so the
      --  cell dimensions must be clamped by the marker resolution to keep
      --  Rows_N * Res_Y and Cols_N * Res_X inside Dot_Size. Limits:
      --  Braille 2048x1024, Quadrant 2048x2048, HalfBlock 4096x2048,
      --  Block/Bar/Dot 4096x4096. Larger areas plot in the clamped
      --  top-left canvas and never raise Constraint_Error.
      Rows_N : constant Natural :=
        Tui.Chart_Math.Clamp_Cells
          (Natural (Graph.Height), Canvas_Max_Rows (D.Plot_Marker));
      Cols_N : constant Natural :=
        Tui.Chart_Math.Clamp_Cells
          (Natural (Graph.Width), Canvas_Max_Cols (D.Plot_Marker));
      Grid_W : LLI;
      Grid_H : LLI;
      GX, GY : LLI;
      GX1, GY1, GX2, GY2 : LLI;
      Fill_Y : LLI;
      St     : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, D.Style);
      Cv     : Tui.Canvas.Canvas;
      Fill_Coord : LLF;
      --  Dataset coordinates and Fill_To_Y may be non-finite IEEE values;
      --  validity checks would raise before Finite can skip them under
      --  -gnatVa. Suppress only in this rasterizing helper; every value is
      --  filtered by Finite before bounds mapping or arithmetic.
      pragma Suppress (Validity_Check);
   begin
      if Rows_N = 0 or else Cols_N = 0 then
         return;
      end if;
      Grid_W :=
        LLI (Tui.Chart_Math.Grid_Dots
               (Cols_N, Marker_Res_X (D.Plot_Marker)));
      Grid_H :=
        LLI (Tui.Chart_Math.Grid_Dots
               (Rows_N, Marker_Res_Y (D.Plot_Marker)));
      Cv := Tui.Canvas.Create
        (Tui.Canvas.Dot_Size (Rows_N), Tui.Canvas.Dot_Size (Cols_N),
         To_Canvas_Marker (D.Plot_Marker));
      for P of D.Data loop
         if Finite (P.X) and then Finite (P.Y) then
            declare
               LX : constant LLF := LLF (P.X);
               LY : constant LLF := LLF (P.Y);
            begin
               if LX >= XB.Min and then LX <= XB.Max
                 and then LY >= YB.Min and then LY <= YB.Max
               then
                  Map_Bounded (LX, LY, XB, YB, Grid_W, Grid_H, GX, GY);
                  Tui.Canvas.Set_Dot
                    (Cv, Tui.Canvas.Dot_Size (GX),
                     Tui.Canvas.Dot_Size (GY));
               end if;
            end;
         end if;
      end loop;
      case D.Kind is
         when Scatter =>
            null;
         when Line =>
            if Natural (D.Data.Length) >= 2 then
               for I in 1 .. Natural (D.Data.Length) - 1 loop
                  declare
                     A : constant Data_Point := D.Data (I);
                     C : constant Data_Point := D.Data (I + 1);
                     X1 : LLF;
                     Y1 : LLF;
                     X2 : LLF;
                     Y2 : LLF;
                     Visible : Boolean;
                  begin
                     if Finite (A.X) and then Finite (A.Y)
                       and then Finite (C.X) and then Finite (C.Y)
                     then
                        X1 := LLF (A.X);
                        Y1 := LLF (A.Y);
                        X2 := LLF (C.X);
                        Y2 := LLF (C.Y);
                        Clip_Segment (X1, Y1, X2, Y2, XB, YB, Visible);
                        if Visible then
                           Map_Bounded
                             (X1, Y1, XB, YB, Grid_W, Grid_H, GX1, GY1);
                           Map_Bounded
                             (X2, Y2, XB, YB, Grid_W, Grid_H, GX2, GY2);
                           Tui.Canvas.Draw_Line
                             (Cv, Integer (GX1), Integer (GY1),
                              Integer (GX2), Integer (GY2));
                        end if;
                     end if;
                  end;
               end loop;
            end if;
         when Bar =>
            for P of D.Data loop
               if Finite (P.X) and then Finite (P.Y) then
                  declare
                     X1 : LLF := LLF (P.X);
                     Y1 : LLF := 0.0;
                     X2 : LLF := LLF (P.X);
                     Y2 : LLF := LLF (P.Y);
                     Visible : Boolean;
                  begin
                     Clip_Segment (X1, Y1, X2, Y2, XB, YB, Visible);
                     if Visible then
                        Map_Bounded
                          (X1, Y1, XB, YB, Grid_W, Grid_H, GX1, GY1);
                        Map_Bounded
                          (X2, Y2, XB, YB, Grid_W, Grid_H, GX2, GY2);
                        Tui.Canvas.Draw_Line
                          (Cv, Integer (GX1), Integer (GY1),
                           Integer (GX2), Integer (GY2));
                     end if;
                  end;
               end if;
            end loop;
         when Area =>
            Fill_Coord :=
              (if Finite (D.Fill_To_Y) then LLF (D.Fill_To_Y) else 0.0);
            if Fill_Coord < YB.Min then
               Fill_Coord := YB.Min;
            elsif Fill_Coord > YB.Max then
               Fill_Coord := YB.Max;
            end if;
            declare
               TY : constant LLF :=
                 (YB.Max - Fill_Coord) / (YB.Max - YB.Min);
               TY_C : LLF := TY;
            begin
               if TY_C < 0.0 then
                  TY_C := 0.0;
               elsif TY_C > 1.0 then
                  TY_C := 1.0;
               end if;
               Fill_Y := Round_To_Int (TY_C * LLF (Grid_H - 1));
               Fill_Y := LLI'Max (0, LLI'Min (Grid_H - 1, Fill_Y));
            end;
            if Natural (D.Data.Length) >= 2 then
               for I in 1 .. Natural (D.Data.Length) - 1 loop
                  declare
                     A : constant Data_Point := D.Data (I);
                     C : constant Data_Point := D.Data (I + 1);
                     X1 : LLF;
                     Y1 : LLF;
                     X2 : LLF;
                     Y2 : LLF;
                     Visible : Boolean;
                  begin
                     if Finite (A.X) and then Finite (A.Y)
                       and then Finite (C.X) and then Finite (C.Y)
                     then
                        X1 := LLF (A.X);
                        Y1 := LLF (A.Y);
                        X2 := LLF (C.X);
                        Y2 := LLF (C.Y);
                        Clip_Segment (X1, Y1, X2, Y2, XB, YB, Visible);
                        if Visible then
                           Map_Bounded
                             (X1, Y1, XB, YB, Grid_W, Grid_H, GX1, GY1);
                           Map_Bounded
                             (X2, Y2, XB, YB, Grid_W, Grid_H, GX2, GY2);
                           Fill_Segment
                             (Cv, Integer (GX1), Integer (GY1),
                              Integer (GX2), Integer (GY2),
                              Integer (Fill_Y),
                              Integer (Grid_W - 1),
                              Integer (Grid_H - 1));
                        end if;
                     end if;
                  end;
               end loop;
            end if;
      end case;
      for Row in 1 .. Rows_N loop
         for Col in 1 .. Cols_N loop
            declare
               Sym : constant String := Tui.Canvas.To_Cell
                 (Cv, Tui.Canvas.Dot_Size (Row),
                  Tui.Canvas.Dot_Size (Col));
            begin
               if Sym /= " " then
                  Put_Glyph
                    (B, Graph,
                     Graph.X + Tui.Geometry.Coordinate (Col - 1),
                     Graph.Y + Tui.Geometry.Coordinate (Row - 1),
                     Sym, St);
               end if;
            end;
         end loop;
      end loop;
   end Render_Dataset;

   overriding procedure Render
     (Self : Chart;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer)
   is
      Base    : constant Tui.Style.Style :=
        Tui.Style.Patch
          (Tui.Widgets.Block.Style (Self.Block), Self.Style);
      XStyle  : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.X_Axis.Style);
      YStyle  : constant Tui.Style.Style :=
        Tui.Style.Patch (Base, Self.Y_Axis.Style);
      Content : Tui.Geometry.Rect;
      Layout  : Layout_Info;
      XB, YB  : Float_Bounds;
   begin
      if Tui.Geometry.Is_Empty (Area) then
         return;
      end if;
      if Tui.Widgets.Block.Has_Border (Self.Block) then
         Tui.Widgets.Draw (Self.Block, Area, B);
      end if;
      Content := Tui.Widgets.Block.Inner (Self.Block, Area);
      if Tui.Geometry.Is_Empty (Content) then
         return;
      end if;
      Tui.Buffer.Clear_Area (B, Content);
      Tui.Buffer.Set_Style (B, Content, Base);
      Layout := Compute_Layout (Self, Content);
      if not Layout.Valid then
         return;
      end if;
      --  X axis labels
      if Layout.Label_X_Set
        and then Natural (Self.X_Axis.Labels.Length) >= 2
      then
         declare
            Count : constant Natural :=
              Natural (Self.X_Axis.Labels.Length);
            WB : constant Natural :=
              Natural (Layout.Graph.Width) / Count;
            WB_C : constant Tui.Geometry.Coordinate :=
              Tui.Geometry.Coordinate (WB);
            G : constant Tui.Geometry.Rect := Layout.Graph;
            First_W : constant Natural :=
              Label_Width (Self.X_Axis.Labels (1));
            Min_X : Tui.Geometry.Coordinate;
            Max_X : Tui.Geometry.Coordinate;
            LAlign : Tui.Text.Alignment;
         begin
            case Self.X_Axis.Label_Alignment is
               when Tui.Text.Left =>
                  Min_X := Content.X;
                  Max_X := G.X;
                  LAlign := Tui.Text.Right;
               when Tui.Text.Center =>
                  Min_X := Content.X;
                  Max_X := G.X + Tui.Geometry.Coordinate
                    (Natural'Min (WB, First_W));
                  LAlign := Tui.Text.Center;
               when Tui.Text.Right =>
                  Min_X :=
                    (if G.X > Content.X then G.X - 1 else Content.X);
                  Max_X := G.X + WB_C;
                  LAlign := Tui.Text.Left;
            end case;
            if Max_X > Min_X then
               Draw_Text
                 (B, Content, Layout.Label_X_Row, Min_X,
                  Natural (Max_X - Min_X),
                  To_String (Self.X_Axis.Labels (1)), LAlign, XStyle);
            end if;
            for I in 2 .. Count - 1 loop
               declare
                  LX : constant Tui.Geometry.Coordinate :=
                    G.X + Tui.Geometry.Coordinate
                      (Natural (I - 1) * WB + 1);
                  LW : constant Natural :=
                    (if WB > 0 then WB - 1 else 0);
               begin
                  if LW > 0 and then LX < Tui.Geometry.Right (G) then
                     if Tui.Geometry.Coordinate (LW)
                       > Tui.Geometry.Right (G) - LX
                     then
                        Draw_Text
                          (B, Content, Layout.Label_X_Row, LX,
                           Natural
                             (Tui.Geometry.Right (G) - LX),
                           To_String (Self.X_Axis.Labels (I)),
                           Tui.Text.Center, XStyle);
                     else
                        Draw_Text
                          (B, Content, Layout.Label_X_Row, LX, LW,
                           To_String (Self.X_Axis.Labels (I)),
                           Tui.Text.Center, XStyle);
                     end if;
                  end if;
               end;
            end loop;
            declare
               Last_X : constant Tui.Geometry.Coordinate :=
                 Tui.Geometry.Right (G) - WB_C;
            begin
               if WB > 0 then
                  Draw_Text
                    (B, Content, Layout.Label_X_Row, Last_X, WB,
                     To_String (Self.X_Axis.Labels (Count)),
                     Tui.Text.Right, XStyle);
               end if;
            end;
         end;
      end if;
      --  Y axis labels
      if Layout.Label_Y_Set
        and then Natural (Self.Y_Axis.Labels.Length) >= 2
      then
         declare
            Count : constant Natural :=
              Natural (Self.Y_Axis.Labels.Length);
            GH : constant Natural := Natural (Layout.Graph.Height);
            G : constant Tui.Geometry.Rect := Layout.Graph;
            LW : constant Natural :=
              (if G.X > Content.X + 1
               then Natural (G.X - Content.X) - 1 else 0);
         begin
            if GH > 0 and then LW > 0 then
               for I in 0 .. Count - 1 loop
                  declare
                     DY : constant Natural :=
                       (I * (GH - 1)) / (Count - 1);
                     Row : constant Tui.Geometry.Coordinate :=
                       G.Y + Tui.Geometry.Coordinate (GH - 1 - DY);
                  begin
                     Draw_Text
                       (B, Content, Row, Content.X, LW,
                        To_String (Self.Y_Axis.Labels (I + 1)),
                        Self.Y_Axis.Label_Alignment, YStyle);
                  end;
               end loop;
            end if;
         end;
      end if;
      --  Axis lines and corner
      if Layout.Axis_X_Set then
         for X in Layout.Graph.X .. Tui.Geometry.Right (Layout.Graph) - 1
         loop
            Put_Glyph
              (B, Content, X, Layout.Axis_X_Row,
               Tui.Symbols.Img (Tui.Symbols.Line_Normal.Horizontal),
               XStyle);
         end loop;
      end if;
      if Layout.Axis_Y_Set then
         for Y in Layout.Graph.Y .. Tui.Geometry.Bottom (Layout.Graph) - 1
         loop
            Put_Glyph
              (B, Content, Layout.Axis_Y_X, Y,
               Tui.Symbols.Img (Tui.Symbols.Line_Normal.Vertical),
               YStyle);
         end loop;
      end if;
      if Layout.Axis_X_Set and then Layout.Axis_Y_Set then
         Put_Glyph
           (B, Content, Layout.Axis_Y_X, Layout.Axis_X_Row,
            Tui.Symbols.Img (Tui.Symbols.Line_Normal.Bottom_Left), XStyle);
      end if;
      --  Datasets
      XB := Resolve_Bounds (Self.X_Axis, True, Self.Datasets);
      YB := Resolve_Bounds (Self.Y_Axis, False, Self.Datasets);
      for D of Self.Datasets loop
         Render_Dataset (B, Layout.Graph, D, XB, YB, Base);
      end loop;
      --  Titles
      if Layout.Title_X_Set then
         declare
            TW : constant Natural :=
              Label_Width (Self.X_Axis.Title);
            Avail : constant Natural :=
              Natural (Tui.Geometry.Right (Layout.Graph)
                       - Layout.Title_X);
         begin
            Draw_Text
              (B, Layout.Graph, Layout.Title_X_Row, Layout.Title_X,
               Natural'Min (TW, Avail), To_String (Self.X_Axis.Title),
               Tui.Text.Left, XStyle);
         end;
      end if;
      if Layout.Title_Y_Set then
         declare
            TW : constant Natural := Label_Width (Self.Y_Axis.Title);
            Avail : constant Natural :=
              Natural (Tui.Geometry.Right (Layout.Graph)
                       - Layout.Title_Y_X);
         begin
            Draw_Text
              (B, Layout.Graph, Layout.Title_Y_Row, Layout.Title_Y_X,
               Natural'Min (TW, Avail), To_String (Self.Y_Axis.Title),
               Tui.Text.Left, YStyle);
         end;
      end if;
      --  Legend
      if Layout.Legend_Set then
         declare
            LR : constant Tui.Geometry.Rect := Layout.Legend;
            Blk : constant Tui.Widgets.Block.Block :=
              Tui.Widgets.Block.Make
                (Kind         => Tui.Widgets.Block.Plain,
                 Style        => Base,
                 Border_Style => Base);
            Row_Idx : Natural := 0;
         begin
            Tui.Buffer.Clear_Area (B, LR);
            Tui.Buffer.Set_Style (B, LR, Base);
            Tui.Widgets.Draw (Blk, LR, B);
            for D of Self.Datasets loop
               if Length (D.Name) > 0
                 and then Label_Width (D.Name) > 0
               then
                  declare
                     Row : constant Tui.Geometry.Coordinate :=
                       LR.Y + 1 + Tui.Geometry.Coordinate (Row_Idx);
                     Inner_W : constant Natural :=
                       (if LR.Width > 2 then Natural (LR.Width) - 2
                        else 0);
                     St : constant Tui.Style.Style :=
                       Tui.Style.Patch (Base, D.Style);
                  begin
                     if Row + 1 < Tui.Geometry.Bottom (LR)
                       and then Inner_W > 0
                     then
                        Draw_Text
                          (B, LR, Row, LR.X + 1, Inner_W,
                           To_String (D.Name), Tui.Text.Left, St);
                     end if;
                  end;
                  Row_Idx := Row_Idx + 1;
               end if;
            end loop;
         end;
      end if;
   end Render;

end Tui.Widgets.Chart;
