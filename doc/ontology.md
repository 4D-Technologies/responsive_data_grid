# How the grid behaves

What must stay true, and where the code is. Terms are in
[CONTEXT.md](../CONTEXT.md). Usage is in the
[package README](../responsive_data_grid/README.md).

## Column layout

James, 2026-12-20: "It shouldn't be stacking columns vertically ever. It
either scrolls horizontally because it's in fixed mode, or scaling using
the bootstrap system to scale all columns to the width available."

- Columns are on one line in both modes, at every width.
- Header, filter row, body, group footers and footer use one list of
  column widths, so their edges line up.
- The breakpoint follows the screen width. The widths follow the grid's
  own width.
- `fixed`: the content may be wider than the grid, and then it scrolls.
- `responsive`: the widths add up to the grid's width, so nothing
  scrolls. A pixel width is kept while there is room, and the other
  columns share the rest. When nothing fits, all columns scale down,
  `minWidth` included.
- A column with 0 segments at the breakpoint is not shown, even when it
  has a pixel width.

| What | Where |
| --- | --- |
| The modes | `GridLayoutMode` in `lib/responsive_data_grid.dart` |
| Which columns show, in order | `layoutColumns` in `lib/src/grid_state.dart` |
| Segments at a screen width | `gridColumnSegments` in `lib/src/grid_layout.dart` |
| Widths | `gridColumnPixelWidths` in `lib/src/grid_layout.dart` |
| Drawing one line of cells | `GridTableRow` in `lib/src/grid_layout.dart` |
| Tests | `test/responsive_layout_test.dart`, `test/table_layout_test.dart` |

Paths are in `responsive_data_grid/`.

## Filters

- The grid, the .NET library and `toOdata()` must select the same rows
  for the same criteria. Clauses combine left to right.
- A filter restored from JSON works the same as one set by the user.

| What | Where |
| --- | --- |
| Filtering in Dart | `LoadCriteria.filterItems` in `client_filtering/` |
| Filtering in .NET | `ApplyFilterPredicates` in `dotnet/` |
| OData | `toOdata` in `responsive_data_grid/lib/src/extensions.dart` |
| Filter row editors | `responsive_data_grid/lib/src/widgets/filter_row.dart` |
