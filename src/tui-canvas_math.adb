package body Tui.Canvas_Math is

   pragma SPARK_Mode (On);

   function Resolution_X (M : Marker_Kind) return Positive is
   begin
      if M = Braille or else M = Quadrant then
         return 2;
      else
         return 1;
      end if;
   end Resolution_X;

   function Resolution_Y (M : Marker_Kind) return Positive is
   begin
      case M is
         when Braille =>
            return 4;
         when Quadrant | HalfBlock =>
            return 2;
         when others =>
            return 1;
      end case;
   end Resolution_Y;

   function Max_Grid_X (Cols : Natural; M : Marker_Kind) return Integer is
   begin
      return Cols * Resolution_X (M) - 1;
   end Max_Grid_X;

   function Max_Grid_Y (Rows : Natural; M : Marker_Kind) return Integer is
   begin
      return Rows * Resolution_Y (M) - 1;
   end Max_Grid_Y;

   procedure Cell_Bits
     (X, Y         : Natural;
      Rx, Ry       : Positive;
      Row, Col     : out Natural;
      Dx, Dy       : out Natural)
   is
   begin
      Row := Y / Ry + 1;
      Col := X / Rx + 1;
      Dx := X mod Rx;
      Dy := Y mod Ry;
   end Cell_Bits;

   function Bit_Index
     (Dx, Dy, Rx : Natural) return Natural
   is
   begin
      return Dy * Rx + Dx;
   end Bit_Index;

   procedure Clip_Point
     (X, Y           : Integer;
      Max_X, Max_Y   : Integer;
      PX, PY         : out Natural;
      Ok             : out Boolean)
   is
   begin
      if Max_X < 0 or else Max_Y < 0
        or else X < 0 or else Y < 0
        or else X > Max_X or else Y > Max_Y
      then
         PX := 0;
         PY := 0;
         Ok := False;
         return;
      end if;
      PX := Natural (X);
      PY := Natural (Y);
      Ok := True;
   end Clip_Point;

   procedure Clip_Rectangle
     (X0, Y0, X1, Y1 : Integer;
      Max_X, Max_Y    : Integer;
      LX, RX, TY, BY  : out Natural;
      Ok              : out Boolean)
   is
      LX_I : Integer;
      RX_I : Integer;
      TY_I : Integer;
      BY_I : Integer;
   begin
      LX := 0;
      RX := 0;
      TY := 0;
      BY := 0;
      Ok := False;
      if Max_X < 0 or else Max_Y < 0 then
         return;
      end if;
      LX_I := Integer'Max (0, Integer'Min (X0, X1));
      RX_I := Integer'Min (Max_X, Integer'Max (X0, X1));
      TY_I := Integer'Max (0, Integer'Min (Y0, Y1));
      BY_I := Integer'Min (Max_Y, Integer'Max (Y0, Y1));
      if LX_I > RX_I or else TY_I > BY_I then
         return;
      end if;
      LX := Natural (LX_I);
      RX := Natural (RX_I);
      TY := Natural (TY_I);
      BY := Natural (BY_I);
      Ok := True;
   end Clip_Rectangle;

   procedure Line_State
     (X0, Y0, X1, Y1 : Integer;
      DX, DY, SX, SY : out Long_Long_Integer;
      Err            : out Long_Long_Integer)
   is
      X0_I : constant Long_Long_Integer := Long_Long_Integer (X0);
      Y0_I : constant Long_Long_Integer := Long_Long_Integer (Y0);
      X1_I : constant Long_Long_Integer := Long_Long_Integer (X1);
      Y1_I : constant Long_Long_Integer := Long_Long_Integer (Y1);
   begin
      DX := abs (X1_I - X0_I);
      DY := -abs (Y1_I - Y0_I);
      SX := (if X0 < X1 then 1 else -1);
      SY := (if Y0 < Y1 then 1 else -1);
      Err := DX + DY;
   end Line_State;

   function Advance
     (X, Y, Err     : Long_Long_Integer;
      DX, DY        : Long_Long_Integer;
      SX, SY        : Long_Long_Integer) return Line_Step
   is
      E2 : constant Long_Long_Integer := 2 * Err;
      NX : Long_Long_Integer := X;
      NY : Long_Long_Integer := Y;
      NE : Long_Long_Integer := Err;
   begin
      if E2 >= DY then
         NE := NE + DY;
         NX := NX + SX;
      end if;
      if E2 <= DX then
         NE := NE + DX;
         NY := NY + SY;
      end if;
      return (X => NX, Y => NY, Err => NE);
   end Advance;

end Tui.Canvas_Math;
