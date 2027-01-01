--  Input: key events and an incremental, allocation-free decoder for
--  terminal byte streams. This is an addition beyond ratatui, which leaves
--  input to the backend library. Decoder emits Press events; call Flush
--  when input is idle so a lone Esc is reported. Malformed, unknown and
--  incomplete sequences are dropped without emitting garbage.

package Tui.Input is

   --  Keyboard modifier keys.
   --  @enum Ctrl Control modifier.
   --  @enum Alt Alternate modifier.
   --  @enum Shift Shift modifier.
   type Modifier_Kind is (Ctrl, Alt, Shift);
   --  Set of pressed keyboard modifiers.
   type Modifier_Set is array (Modifier_Kind) of Boolean with Pack;
   --  No keyboard modifiers pressed.
   No_Modifiers : constant Modifier_Set := [others => False];

   --  True when modifier M is enabled in Set.
   --  @param Set Modifier set.
   --  @param M Modifier to query.
   --  @return True when M is enabled.
   function Has
     (Set : Modifier_Set;
      M   : Modifier_Kind) return Boolean;

   --  Set with modifier M enabled.
   --  @param Set Source modifier set.
   --  @param M Modifier to add.
   --  @return Modifier set including M.
   function With_Modifier
     (Set : Modifier_Set;
      M   : Modifier_Kind) return Modifier_Set;

   --  End_Key and All_Screen avoid Ada reserved words end/all; they map
   --  to ratatui KeyCode::End and ClearType::All.
   --  @enum Char Character key with code point in Character.
   --  @enum Enter Enter key.
   --  @enum Tab Tab key.
   --  @enum Back_Tab Shift-Tab key.
   --  @enum Backspace Backspace key.
   --  @enum Esc Escape key.
   --  @enum Up Up arrow.
   --  @enum Down Down arrow.
   --  @enum Left Left arrow.
   --  @enum Right Right arrow.
   --  @enum Home Home key.
   --  @enum End_Key End key.
   --  @enum Page_Up Page up key.
   --  @enum Page_Down Page down key.
   --  @enum Delete Delete key.
   --  @enum Insert Insert key.
   --  @enum F1 Function key F1.
   --  @enum F2 Function key F2.
   --  @enum F3 Function key F3.
   --  @enum F4 Function key F4.
   --  @enum F5 Function key F5.
   --  @enum F6 Function key F6.
   --  @enum F7 Function key F7.
   --  @enum F8 Function key F8.
   --  @enum F9 Function key F9.
   --  @enum F10 Function key F10.
   --  @enum F11 Function key F11.
   --  @enum F12 Function key F12.
   type Key_Code is
     (Char, Enter, Tab, Back_Tab, Backspace, Esc,
      Up, Down, Left, Right, Home, End_Key, Page_Up, Page_Down,
      Delete, Insert,
      F1, F2, F3, F4, F5, F6, F7, F8, F9, F10, F11, F12);

   --  Repeated maps to ratatui KeyEventKind::Repeat.
   --  @enum Press Key pressed.
   --  @enum Repeated Key auto-repeated.
   --  @enum Release Key released.
   type Key_Kind is (Press, Repeated, Release);

   --  Character holds the Unicode code point when Code = Char and is NUL
   --  otherwise. The decoder emits Press only; Repeated and Release are
   --  reserved for future protocols.
   --  @field Code Logical key code.
   --  @field Character Unicode code point for Char keys.
   --  @field Modifiers Pressed modifiers.
   --  @field Kind Press, repeat, or release kind.
   type Key_Event is record
      Code      : Key_Code := Char;
      Character : Wide_Wide_Character := Wide_Wide_Character'Val (0);
      Modifiers : Modifier_Set := No_Modifiers;
      Kind      : Key_Kind := Press;
   end record;

   --  Incremental terminal input decoder state.
   type Decoder is private;

   --  Consumes one byte. Emitted is True when Event holds a key. The
   --  decoder keeps at most one incomplete sequence across calls.
   --  @param D Decoder state.
   --  @param Byte Input byte.
   --  @param Event Decoded key when Emitted is True.
   --  @param Emitted True when a key event was produced.
   procedure Feed
     (D       : in out Decoder;
      Byte    : Character;
      Event   : out Key_Event;
      Emitted : out Boolean);

   --  Reports a pending lone Esc as the Esc key, then discards any partial
   --  UTF-8, CSI or SS3 sequence. Caller invokes this when no byte is ready.
   --  @param D Decoder state.
   --  @param Event Decoded key when Emitted is True.
   --  @param Emitted True when a key event was produced.
   procedure Flush
     (D       : in out Decoder;
      Event   : out Key_Event;
      Emitted : out Boolean);

   --  Resets the decoder to its ground state.
   --  @param D Decoder state.
   procedure Reset (D : in out Decoder);

   --  True when no partial sequence is buffered.
   --  @param D Decoder state.
   --  @return True when the decoder is idle.
   function Is_Idle (D : Decoder) return Boolean;

private

   Max_Sequence : constant := 32;
   type Byte_Buffer is array (1 .. Max_Sequence) of Character;
   type Decoder_State is
     (Ground, Utf8, Escape, Csi, Ss3, Discard_Csi, X10_Mouse);

   type Decoder is record
      State      : Decoder_State := Ground;
      Buffer     : Byte_Buffer := [others => ASCII.NUL];
      Length     : Natural := 0;
      Utf8_Need  : Natural := 0;
      Utf8_Code  : Natural := 0;
      Utf8_Min   : Natural := 0;
      With_Alt   : Boolean := False;
      Mouse_Left : Natural := 0;
   end record;

end Tui.Input;
