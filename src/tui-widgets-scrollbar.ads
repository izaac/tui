--  Scrollbar: stateful scrollbar widget matching ratatui 0.30.2. The
--  scrollbar occupies one edge column or row of the target area
--  (Vertical_Right, Vertical_Left, Horizontal_Bottom, Horizontal_Top) and
--  renders begin arrow, track, thumb, track and end arrow sequentially.
--  State is caller-owned Tui.Widgets.State.Scrollbar_State; a wrong state
--  type raises Constraint_Error before drawing. Content length 0, an empty
--  area or an area too short for both arrows renders nothing (matching
--  ratatui 0.30.2). Thumb length is viewport * track / content clamped to
--  1 .. track, so all content visible fills the track; position maps over
--  the remaining track-minus-thumb travel with 64-bit-safe integer
--  arithmetic.
--
--  Deliberate differences from ratatui (documented in docs/parity.md):
--  thumb length divides by content length rather than ratatui 0.30.2's
--  content - 1 + viewport denominator, so near-full viewports differ; no
--  block (ratatui Scrollbar has none); begin/end arrows count one cell
--  each and all symbols are written into one display cell clipped to the
--  scrollbar line, so multi-cell or single wide custom glyphs do not spill
--  (a single wide glyph leaves its cell blank); track and arrow symbols
--  may be disabled explicitly with Clear_* builders (or through
--  Optional_Symbol).

with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Symbols;

package Tui.Widgets.Scrollbar is

   --  Placement and scrolling axis of the scrollbar. Matches ratatui
   --  ScrollbarOrientation; Vertical and Horizontal are convenience
   --  constants for the most common right and bottom placements.
   --  @enum Vertical_Right Rightmost column, vertical scrolling (default).
   --  @enum Vertical_Left Leftmost column, vertical scrolling.
   --  @enum Horizontal_Bottom Bottom row, horizontal scrolling.
   --  @enum Horizontal_Top Top row, horizontal scrolling.
   type Scrollbar_Orientation is
     (Vertical_Right, Vertical_Left, Horizontal_Bottom, Horizontal_Top);

   --  Vertical scrollbar on the right edge (default placement).
   Vertical : constant Scrollbar_Orientation := Vertical_Right;
   --  Horizontal scrollbar on the bottom edge.
   Horizontal : constant Scrollbar_Orientation := Horizontal_Bottom;

   --  Optional glyph string for track or arrows. Present False disables
   --  that part like ratatui None. Present True with an empty string keeps
   --  a present but empty symbol.
   --  @field Present True when the symbol is enabled.
   --  @field Text Glyph text when Present is True.
   type Optional_Symbol is record
      Present : Boolean := False;
      Text    : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.Null_Unbounded_String;
   end record;

   --  Present symbol holding S.
   --  @param S Glyph text.
   --  @return Optional symbol with Present True.
   function Symbol (S : String) return Optional_Symbol;

   --  Disabled symbol value (Present False).
   No_Symbol : constant Optional_Symbol :=
     (Present => False,
      Text    => Ada.Strings.Unbounded.Null_Unbounded_String);

   --  Stateful scrollbar widget. Render requires a
   --  Tui.Widgets.State.Scrollbar_State.
   type Scrollbar is new StatefulWidget with private;

   --  Creates a scrollbar with Orientation and ratatui default symbols:
   --  double vertical for vertical orientations, double horizontal for
   --  horizontal orientations, with default (unstyled) part styles.
   --  @param Orientation Placement and axis.
   --  @return Configured scrollbar.
   function Make
     (Orientation : Scrollbar_Orientation := Vertical_Right)
      return Scrollbar;

   --  Orientation currently configured.
   --  @param Self Scrollbar to inspect.
   --  @return Current orientation.
   function Orientation_Of (Self : Scrollbar)
      return Scrollbar_Orientation;

   --  Sets orientation and resets symbols to the default double symbol set
   --  for that orientation, matching ratatui Scrollbar.orientation.
   --  @param Self Scrollbar to update.
   --  @param Orientation New placement and axis.
   --  @return Updated copy.
   function Set_Orientation
     (Self        : Scrollbar;
      Orientation : Scrollbar_Orientation) return Scrollbar;

   --  Sets orientation and symbols from Symbols in one step, matching
   --  ratatui orientation_and_symbol.
   --  @param Self Scrollbar to update.
   --  @param Orientation New placement and axis.
   --  @param Symbols Scrollbar symbol set.
   --  @return Updated copy.
   function Set_Orientation_And_Symbols
     (Self        : Scrollbar;
      Orientation : Scrollbar_Orientation;
      Symbols     : Tui.Symbols.Scrollbar_Set) return Scrollbar;

   --  Applies a symbol set. The thumb always takes the set's thumb; track,
   --  begin and end symbols are updated only when already present, matching
   --  ratatui Scrollbar.symbols.
   --  @param Self Scrollbar to update.
   --  @param Symbols Scrollbar symbol set.
   --  @return Updated copy.
   function Set_Symbols
     (Self    : Scrollbar;
      Symbols : Tui.Symbols.Scrollbar_Set) return Scrollbar;

   --  Sets the thumb glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Thumb glyph text.
   --  @return Updated copy.
   function Set_Thumb_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar;

   --  Sets the track glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Track glyph text.
   --  @return Updated copy.
   function Set_Track_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar;

   --  Sets or disables the track glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Optional track glyph.
   --  @return Updated copy.
   function Set_Track_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar;

   --  Disables the track glyph (leaves cells unchanged), matching
   --  ratatui track_symbol(None).
   --  @param Self Scrollbar to update.
   --  @return Updated copy.
   function Clear_Track_Symbol (Self : Scrollbar) return Scrollbar;

   --  Sets the beginning arrow glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Begin arrow text.
   --  @return Updated copy.
   function Set_Begin_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar;

   --  Sets or disables the beginning arrow glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Optional begin arrow.
   --  @return Updated copy.
   function Set_Begin_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar;

   --  Disables the beginning arrow glyph.
   --  @param Self Scrollbar to update.
   --  @return Updated copy.
   function Clear_Begin_Symbol (Self : Scrollbar) return Scrollbar;

   --  Sets the ending arrow glyph.
   --  @param Self Scrollbar to update.
   --  @param Value End arrow text.
   --  @return Updated copy.
   function Set_End_Symbol
     (Self : Scrollbar; Value : String) return Scrollbar;

   --  Sets or disables the ending arrow glyph.
   --  @param Self Scrollbar to update.
   --  @param Value Optional end arrow.
   --  @return Updated copy.
   function Set_End_Symbol
     (Self : Scrollbar; Value : Optional_Symbol) return Scrollbar;

   --  Disables the ending arrow glyph.
   --  @param Self Scrollbar to update.
   --  @return Updated copy.
   function Clear_End_Symbol (Self : Scrollbar) return Scrollbar;

   --  Sets the style of the thumb cells.
   --  @param Self Scrollbar to update.
   --  @param Value New thumb style.
   --  @return Updated copy.
   function Set_Thumb_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar;

   --  Sets the style of the track cells.
   --  @param Self Scrollbar to update.
   --  @param Value New track style.
   --  @return Updated copy.
   function Set_Track_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar;

   --  Sets the style of the beginning arrow cell.
   --  @param Self Scrollbar to update.
   --  @param Value New begin style.
   --  @return Updated copy.
   function Set_Begin_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar;

   --  Sets the style of the ending arrow cell.
   --  @param Self Scrollbar to update.
   --  @param Value New end style.
   --  @return Updated copy.
   function Set_End_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar;

   --  Sets the style of every scrollbar part, matching ratatui style.
   --  @param Self Scrollbar to update.
   --  @param Value Style applied to track, thumb and arrows.
   --  @return Updated copy.
   function Set_Style
     (Self : Scrollbar; Value : Tui.Style.Style) return Scrollbar;

   --  Renders the scrollbar into B using State. State must be a
   --  Tui.Widgets.State.Scrollbar_State; any other Widget_State raises
   --  Constraint_Error with a clear message before drawing. The scrollbar
   --  draws along one edge column or row of Area, clipped to B.
   --  @param Self Scrollbar to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   --  @param State Caller-owned Scrollbar_State as class-wide Widget_State.
   --  @exception Constraint_Error State is not a Scrollbar_State.
   overriding procedure Render
     (Self  : Scrollbar;
      Area  : Tui.Geometry.Rect;
      B     : in out Tui.Buffer.Buffer;
      State : in out Widget_State'Class);

private

   type Scrollbar is new StatefulWidget with record
      Orientation  : Scrollbar_Orientation := Vertical_Right;
      Thumb_Symbol : Ada.Strings.Unbounded.Unbounded_String;
      Thumb_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Has_Track    : Boolean := True;
      Track_Symbol : Ada.Strings.Unbounded.Unbounded_String;
      Track_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Has_Begin    : Boolean := True;
      Begin_Symbol : Ada.Strings.Unbounded.Unbounded_String;
      Begin_Style  : Tui.Style.Style := Tui.Style.Default_Style;
      Has_End      : Boolean := True;
      End_Symbol   : Ada.Strings.Unbounded.Unbounded_String;
      End_Style    : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

end Tui.Widgets.Scrollbar;
