# responsive_data_grid

A Flutter data grid that behaves like Kendo UI Grid and sizes its columns
like a Bootstrap row, with matching filter libraries for the server.

## Column layout

**Layout mode**:
How columns share the grid's width (`GridLayoutMode`). Columns stay on one
line in both modes.

**Fixed mode**:
Columns that need more than the width scroll horizontally.
_Avoid_: table mode

**Responsive mode**:
Columns are scaled to exactly the width available and never scroll.
_Avoid_: reflow, wrap, stack

**Breakpoint**:
The Bootstrap size class of the screen: xs (`xsCols`), sm from 576
(`smallCols`), md from 768 (`mediumCols`), lg from 992 (`largeCols`), xl
from 1200 (`xlCols`).

**Segments**:
A column's relative size at a breakpoint (`xsCols` to `xlCols`). A size
left out comes from the next smaller breakpoint. 0 means not shown.
_Avoid_: span, which means merged cells

**Pixel width**:
An explicit `width`, set by the app or by dragging a column edge.

**Frozen column**:
A column pinned to the start while the others scroll.

**Sticky column**:
A column that stays in view at the edge it would scroll past.

## Data

**Load criteria**:
One request for rows: paging, filters, sorting, grouping and aggregates
(`LoadCriteria`). The same JSON in Dart, .NET and TypeScript.

**Filter clause**:
One column's filter (`FilterCriteria`). Clauses combine left to right.

**Filter row**:
Filter editors under the header (`FilterableMode.row`).
_Avoid_: filter bar

**Column menu**:
The menu behind a header's button: filter, sort, group, pin, hide.

**Snapshot**:
The saved state of a grid (`GridStateSnapshot`), restorable from JSON.
