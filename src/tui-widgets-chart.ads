--  Chart: plots one or more Dataset values in a cartesian coordinate system
--  with optional X and Y axes, labels, titles, legend, block and base
--  style. Rendering follows ratatui 0.30.2 layout closely: labels reserve
--  the bottom row and left columns, axis lines and corner are drawn inside
--  the graph area, x and y titles sit above/right of the graph area, and
--  the legend is drawn inside the graph area above the plot. Data is
--  rasterized through Tui.Canvas markers and clipped to the graph area.
--
--  Deliberate differences from ratatui (documented in docs/parity.md):
--  axis bounds are auto-computed from finite data when Has_Bounds is False
--  (ratatui defaults to [0.0, 0.0]); non-finite points are ignored; a
--  degenerate range expands around the value instead of dividing by zero;
--  labels and titles are plain strings styled with Axis.Style rather than
--  styled Lines; legend hidden constraints are replaced by automatic hiding
--  when the legend does not fit; Legend_Position supports all eight ratatui
--  positions; the inner chart area is cleared to blank cells with the base
--  style before drawing (matching other widgets in this crate).

with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with Tui.Buffer;
with Tui.Geometry;
with Tui.Style;
with Tui.Text;
with Tui.Widgets.Block;

package Tui.Widgets.Chart is

   use type Ada.Strings.Unbounded.Unbounded_String;

   --  One data point in chart coordinates (Y grows upward as in math).
   --  @field X Horizontal coordinate.
   --  @field Y Vertical coordinate.
   type Data_Point is record
      X : Float := 0.0;
      Y : Float := 0.0;
   end record;

   --  Growable vector of data points.
   package Data_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Data_Point);

   --  Graph style used to draw each dataset. Scatter draws points only,
   --  Line connects consecutive finite points, Bar draws a vertical segment
   --  from y = 0 to the point, and Area fills between consecutive points and
   --  Fill_To_Y. Matches ratatui GraphType.
   --  @enum Scatter Draw each point only.
   --  @enum Line Connect consecutive points with line segments.
   --  @enum Bar Draw a vertical bar from y = 0 to each point.
   --  @enum Area Fill between consecutive line segments and Fill_To_Y.
   type Graph_Type is (Scatter, Line, Bar, Area);

   --  Marker glyph grid used for dataset points. Supported subset of
   --  ratatui Marker; Custom, Sextant and Octant are not implemented.
   --  @enum Braille 2x4 braille dots per cell.
   --  @enum Dot One bullet glyph per cell.
   --  @enum Block One full block glyph per cell.
   --  @enum Bar One lower half block glyph per cell.
   --  @enum HalfBlock 1x2 half-block pixels per cell.
   --  @enum Quadrant 2x2 quadrant blocks per cell.
   type Marker is (Braille, Dot, Block, Bar, HalfBlock, Quadrant);

   --  One plotted dataset: optional name for the legend, data points,
   --  graph type, marker, style and area fill baseline. Empty Name means
   --  the dataset is not shown in the legend.
   --  @field Name Legend name (empty hides it from the legend).
   --  @field Data Data points in order.
   --  @field Kind Graph style used for the dataset.
   --  @field Plot_Marker Marker grid used to rasterize the dataset.
   --  @field Style Style patched over the chart base style for glyphs
   --    and legend text.
   --  @field Fill_To_Y Baseline for Graph_Type Area.
   type Dataset is record
      Name      : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.Null_Unbounded_String;
      Data      : Data_Vectors.Vector := Data_Vectors.Empty_Vector;
      Kind      : Graph_Type := Scatter;
      Plot_Marker : Marker := Dot;
      Style     : Tui.Style.Style := Tui.Style.Default_Style;
      Fill_To_Y : Float := 0.0;
   end record;

   --  Growable vector of datasets.
   package Dataset_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Dataset);

   --  Builds a dataset from explicit fields.
   --  @param Name Legend name, empty for unnamed.
   --  @param Data Data points in order.
   --  @param Kind Graph style.
   --  @param Mark Marker grid.
   --  @param Style Dataset style.
   --  @param Fill_To_Y Area fill baseline.
   --  @return Configured dataset.
   function Make_Dataset
     (Name      : String := "";
      Data      : Data_Vectors.Vector := Data_Vectors.Empty_Vector;
      Kind      : Graph_Type := Scatter;
      Mark      : Marker := Dot;
      Style     : Tui.Style.Style := Tui.Style.Default_Style;
      Fill_To_Y : Float := 0.0) return Dataset;

   --  Replaces the dataset name.
   --  @param Self Dataset to update.
   --  @param Name New legend name.
   --  @return Updated copy.
   function Set_Name (Self : Dataset; Name : String) return Dataset;

   --  Replaces the dataset data points.
   --  @param Self Dataset to update.
   --  @param Data New points.
   --  @return Updated copy.
   function Set_Data
     (Self : Dataset; Data : Data_Vectors.Vector) return Dataset;

   --  Appends one data point.
   --  @param Self Dataset to update.
   --  @param X Point X coordinate.
   --  @param Y Point Y coordinate.
   --  @return Updated copy.
   function Add_Point
     (Self : Dataset; X, Y : Float) return Dataset;

   --  Sets the graph style.
   --  @param Self Dataset to update.
   --  @param Kind New graph style.
   --  @return Updated copy.
   function Set_Graph_Type
     (Self : Dataset; Kind : Graph_Type) return Dataset;

   --  Sets the marker grid.
   --  @param Self Dataset to update.
   --  @param Mark New marker.
   --  @return Updated copy.
   function Set_Marker (Self : Dataset; Mark : Marker) return Dataset;

   --  Sets the dataset style.
   --  @param Self Dataset to update.
   --  @param Style New dataset style.
   --  @return Updated copy.
   function Set_Style
     (Self : Dataset; Style : Tui.Style.Style) return Dataset;

   --  Sets the area fill baseline for Graph_Type Area.
   --  @param Self Dataset to update.
   --  @param Y Baseline coordinate.
   --  @return Updated copy.
   function Set_Fill_To_Y (Self : Dataset; Y : Float) return Dataset;

   --  Growable vector of axis label strings.
   package Label_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Ada.Strings.Unbounded.Unbounded_String);

   --  One chart axis: optional title, optional explicit bounds, labels,
   --  label alignment and axis style. When Has_Bounds is False the bounds
   --  are derived from the finite dataset values in both axes together.
   --  @field Title Axis title displayed at the right or top of the graph.
   --  @field Has_Bounds True to use Min and Max instead of auto bounds.
   --  @field Min Explicit lower bound when Has_Bounds is True.
   --  @field Max Explicit upper bound when Has_Bounds is True.
   --  @field Labels Tick labels; at least two are rendered.
   --  @field Label_Alignment Alignment of labels within their slots.
   --  @field Style Style for the axis line, labels and title.
   type Axis is record
      Title           : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.Null_Unbounded_String;
      Has_Bounds      : Boolean := False;
      Min             : Float := 0.0;
      Max             : Float := 1.0;
      Labels          : Label_Vectors.Vector :=
        Label_Vectors.Empty_Vector;
      Label_Alignment : Tui.Text.Alignment := Tui.Text.Left;
      Style           : Tui.Style.Style := Tui.Style.Default_Style;
   end record;

   --  Default empty axis: no title, no labels, auto bounds, left aligned.
   Default_Axis : constant Axis :=
     (Title           =>
        Ada.Strings.Unbounded.Null_Unbounded_String,
      Has_Bounds      => False,
      Min             => 0.0,
      Max             => 1.0,
      Labels          => Label_Vectors.Empty_Vector,
      Label_Alignment => Tui.Text.Left,
      Style           => Tui.Style.Default_Style);

   --  Builds an axis from explicit fields.
   --  @param Title Axis title, empty for none.
   --  @param Has_Bounds True to use Min and Max as explicit bounds.
   --  @param Min Lower bound when Has_Bounds is True.
   --  @param Max Upper bound when Has_Bounds is True.
   --  @param Labels Tick labels.
   --  @param Label_Alignment Alignment of labels in their slots.
   --  @param Style Axis style.
   --  @return Configured axis.
   function Make_Axis
     (Title           : String := "";
      Has_Bounds      : Boolean := False;
      Min             : Float := 0.0;
      Max             : Float := 1.0;
      Labels          : Label_Vectors.Vector :=
        Label_Vectors.Empty_Vector;
      Label_Alignment : Tui.Text.Alignment := Tui.Text.Left;
      Style           : Tui.Style.Style := Tui.Style.Default_Style)
      return Axis;

   --  Sets the axis title.
   --  @param Self Axis to update.
   --  @param Title New title.
   --  @return Updated copy.
   function Set_Title (Self : Axis; Title : String) return Axis;

   --  Sets explicit bounds and enables them.
   --  @param Self Axis to update.
   --  @param Min Lower bound.
   --  @param Max Upper bound.
   --  @return Updated copy.
   function Set_Bounds
     (Self : Axis; Min, Max : Float) return Axis;

   --  Clears explicit bounds so auto bounds are used.
   --  @param Self Axis to update.
   --  @return Updated copy.
   function Clear_Bounds (Self : Axis) return Axis;

   --  Replaces all labels.
   --  @param Self Axis to update.
   --  @param Labels New labels.
   --  @return Updated copy.
   function Set_Labels
     (Self : Axis; Labels : Label_Vectors.Vector) return Axis;

   --  Appends one label.
   --  @param Self Axis to update.
   --  @param Label New label text.
   --  @return Updated copy.
   function Add_Label (Self : Axis; Label : String) return Axis;

   --  Sets label alignment.
   --  @param Self Axis to update.
   --  @param Align New alignment.
   --  @return Updated copy.
   function Set_Label_Alignment
     (Self : Axis; Align : Tui.Text.Alignment) return Axis;

   --  Sets the axis style.
   --  @param Self Axis to update.
   --  @param Style New axis style.
   --  @return Updated copy.
   function Set_Style (Self : Axis; Style : Tui.Style.Style) return Axis;

   --  Legend placement inside the graph area. All ratatui positions are
   --  supported; Top_Right is the default.
   --  @enum Top Centered on the top edge.
   --  @enum Top_Right Top-right corner (default).
   --  @enum Top_Left Top-left corner.
   --  @enum Left Centered on the left edge.
   --  @enum Right Centered on the right edge.
   --  @enum Bottom Centered on the bottom edge.
   --  @enum Bottom_Right Bottom-right corner.
   --  @enum Bottom_Left Bottom-left corner.
   type Legend_Position is
     (Top, Top_Right, Top_Left, Left, Right, Bottom,
      Bottom_Right, Bottom_Left);

   --  Chart widget; renders statelessly into a Buffer.
   type Chart is new Widget with private;

   --  Builds a chart from explicit fields.
   --  @param Datasets Datasets to plot in order.
   --  @param X_Axis Horizontal axis.
   --  @param Y_Axis Vertical axis.
   --  @param Block Optional surrounding block.
   --  @param Style Base chart style.
   --  @param Legend Legend placement when shown.
   --  @param Hidden_Legend True to hide the legend.
   --  @return Configured chart.
   function Make
     (Datasets      : Dataset_Vectors.Vector :=
        Dataset_Vectors.Empty_Vector;
      X_Axis        : Axis := Default_Axis;
      Y_Axis        : Axis := Default_Axis;
      Block         : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style         : Tui.Style.Style := Tui.Style.Default_Style;
      Legend        : Legend_Position := Top_Right;
      Hidden_Legend : Boolean := False) return Chart;

   --  Replaces all datasets.
   --  @param Self Chart to update.
   --  @param Datasets New datasets.
   --  @return Updated copy.
   function Set_Datasets
     (Self     : Chart;
      Datasets : Dataset_Vectors.Vector) return Chart;

   --  Appends one dataset.
   --  @param Self Chart to update.
   --  @param Item Dataset to append.
   --  @return Updated copy.
   function Add_Dataset (Self : Chart; Item : Dataset) return Chart;

   --  Sets the X axis.
   --  @param Self Chart to update.
   --  @param Value New X axis.
   --  @return Updated copy.
   function Set_X_Axis (Self : Chart; Value : Axis) return Chart;

   --  Sets the Y axis.
   --  @param Self Chart to update.
   --  @param Value New Y axis.
   --  @return Updated copy.
   function Set_Y_Axis (Self : Chart; Value : Axis) return Chart;

   --  Sets explicit X bounds, preserving other X axis fields.
   --  @param Self Chart to update.
   --  @param Min Lower bound.
   --  @param Max Upper bound.
   --  @return Updated copy.
   function Set_X_Bounds
     (Self : Chart; Min, Max : Float) return Chart;

   --  Sets explicit Y bounds, preserving other Y axis fields.
   --  @param Self Chart to update.
   --  @param Min Lower bound.
   --  @param Max Upper bound.
   --  @return Updated copy.
   function Set_Y_Bounds
     (Self : Chart; Min, Max : Float) return Chart;

   --  Sets the legend placement.
   --  @param Self Chart to update.
   --  @param Pos New legend placement.
   --  @return Updated copy.
   function Set_Legend_Position
     (Self : Chart; Pos : Legend_Position) return Chart;

   --  Shows or hides the legend. True hides it.
   --  @param Self Chart to update.
   --  @param Hidden True to hide the legend.
   --  @return Updated copy.
   function Set_Hidden_Legend
     (Self : Chart; Hidden : Boolean := True) return Chart;

   --  Sets the surrounding block.
   --  @param Self Chart to update.
   --  @param Block New block.
   --  @return Updated copy.
   function Set_Block
     (Self : Chart; Block : Tui.Widgets.Block.Block) return Chart;

   --  Sets the base chart style.
   --  @param Self Chart to update.
   --  @param Style New base style.
   --  @return Updated copy.
   function Set_Style
     (Self : Chart; Style : Tui.Style.Style) return Chart;

   --  Renders the chart into B. The block is drawn first when it has a
   --  border, the inner area is cleared to blank cells with the base style,
   --  then labels, axes, plotted datasets, titles and legend are drawn with
   --  display-width clipping. Empty areas, tiny areas, empty datasets and
   --  non-finite points are safe and leave out-of-area cells untouched.
   --  @param Self Chart to render.
   --  @param Area Target rectangle.
   --  @param B Buffer to render into.
   overriding procedure Render
     (Self : Chart;
      Area : Tui.Geometry.Rect;
      B    : in out Tui.Buffer.Buffer);

private

   type Chart is new Widget with record
      Datasets      : Dataset_Vectors.Vector :=
        Dataset_Vectors.Empty_Vector;
      X_Axis        : Axis := Default_Axis;
      Y_Axis        : Axis := Default_Axis;
      Block         : Tui.Widgets.Block.Block :=
        Tui.Widgets.Block.Make (Kind => Tui.Widgets.Block.None);
      Style         : Tui.Style.Style := Tui.Style.Default_Style;
      Legend        : Legend_Position := Top_Right;
      Hidden_Legend : Boolean := False;
   end record;

end Tui.Widgets.Chart;
