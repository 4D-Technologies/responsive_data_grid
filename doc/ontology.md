# How the grid behaves

What must stay true, and where the code is. Terms are in
[CONTEXT.md](../CONTEXT.md). Usage is in the
[package README](../responsive_data_grid/README.md).

## Column layout

Columns never stack. `fixed` scrolls horizontally; `responsive` scales
every column to the width available, by the Bootstrap breakpoints. Spec:
[#151](https://github.com/Objective-Holdings-Inc/responsive_data_grid/issues/151).

- Columns are on one line in both modes, at every width.
- Header, filter row, body, group footers and footer use one list of
  column widths, so their edges line up.
- A header title is centred in the room its sort and menu buttons
  leave; `ColumnHeader.alignment` moves it to the start or the end.
- The breakpoint follows the screen width. The widths follow the grid's
  own width.
- `fixed`: the content may be wider than the grid, and then it scrolls,
  as far as the last column. A scrollbar shows while it does, in room
  of its own under the table.
  Rows build only the cells in view, and redraw when the view changes
  size.
- `responsive`: the widths add up to the grid's width, so nothing
  scrolls. A pixel width is kept while there is room, and the other
  columns share the rest. The segment columns get at least half their
  share; past that, every column scales down. Filling the width wins over
  `minWidth` and `maxWidth`.
- The row detail and drag handle gutters come off the width first, in
  both modes.
- A column with 0 segments at the breakpoint is not shown, even when it
  has a pixel width.

| What | Where |
| --- | --- |
| The modes | `GridLayoutMode` in `lib/responsive_data_grid.dart` |
| Which columns show, in order | `layoutColumns` in `lib/src/grid_state.dart` |
| Segments at a screen width | `gridColumnSegments` in `lib/src/grid_layout.dart` |
| Widths | `gridColumnPixelWidths` in `lib/src/grid_layout.dart` |
| Drawing one line of cells | `GridTableRow` in `lib/src/grid_layout.dart` |
| Tests | `test/responsive_layout_test.dart`, `test/table_layout_test.dart`, `test/column_resize_window_test.dart`, `test/fixed_scrollbar_test.dart` |

Paths are in `responsive_data_grid/`.

## Loading

- A load that ends after the grid is gone does nothing.
- Retry repeats the load that failed.

| What | Where |
| --- | --- |
| Page, refresh and restore loads | `lib/src/grid_state.dart` |
| Infinite scroll loads | `lib/src/widgets/infinite_scroll_body.dart` |
| Tests | `test/load_lifecycle_test.dart` |

## Column choices

- What the user does to a column survives new column objects with the
  same field names. A value the parent changes wins.

| What | Where |
| --- | --- |
| Carrying choices | `_carryColumnChoices` in `lib/src/grid_state.dart` |
| Tests | `test/column_state_test.dart` |

## Pager

- One page or none: no arrows and no page numbers. The range and page size
  stay only while a smaller size would page the rows; otherwise no pager.
- When the arrows, a page number, the range label and the page size do
  not fit, only previous, next, the range and the page size stay.

| What | Where |
| --- | --- |
| The pager | `PagerWidget` in `lib/src/widgets/pager.dart` |
| Tests | `test/pager_test.dart` |

## Menus

- Below `menuSheetBreakpoint`, measured on the screen width, the column,
  group, and row/cell context menus are a bottom sheet that stays above
  the keyboard. Any action that ends the menu closes the sheet.
- A menu sheet ends 8 below its content, or at the system inset: capped at 12
  on iOS for the home indicator, whole elsewhere. Menu icons come from
  `GridMenuTheme.icons`.
- Right-clicking, long-pressing, or pressing `Shift+F10` / the context
  menu key on a header opens the existing column menu, which includes
  **Copy column values** for non-widget/non-command columns. Header
  long-press coexists with `Draggable` reorder (drag slop wins on
  movement) and the resize handle (stacked above with opaque hit-test).

| What | Where |
| --- | --- |
| Anchored menu or sheet | `lib/src/widgets/dropdown_view_widget.dart` |
| Row/cell context menu and TSV sanitizer | `lib/src/widgets/context_menu.dart` |
| Header menu triggers | `lib/src/widgets/column_header.dart` |
| Tests | `test/adaptive_menu_test.dart`, `test/context_menu_copy_test.dart` |

## Selection

- `GridSelectionMode.none` (default) changes nothing.
- In `single`, `multiple` and `cell`, the grid body is one focus stop; header, filter row, toolbar, menus and pager stay outside it so arrow keys typed there never move the cursor. Buttons in cells and group headers keep their own tab stops, and arrows do nothing while one has focus.
- Taking focus makes the first displayed cell current when none is, and scrolls the current cell into view. While loading or after a load error the grid takes its keys and does nothing.
- Selected rows are matched by `==`. They persist across pages, sorts, filters and server loads; client-side rows removed from `items` are dropped from an uncontrolled selection and the cursor, on a new list or a refresh. A mode change keeps at most what the new mode allows. To switch a server grid to other data, call `clearSelection()` or give it a new `key`.
- `multiple` adds the checkbox gutter to `detailGutter` so header, stacked header groups, filter row, body rows, group footers and footer stay aligned.
- In a grid with a selection checkbox, detail rows or reordering, every row, sticky ones included, is at least as tall as those controls (`expandExtent`, `dragHandleHeight`), cells included, also a row `isRowExpandable` rejects. Pinned rows have no drag handle. Other grids follow the theme's padding and visual density. `leadingExtent` in `lib/src/grid_state.dart` is the one source, fill sizing included.
- A sticky row (`isRowSticky`) is pinned in a header of one height, so a row with its detail open or in edit is an ordinary sliver until it closes, and is scrolled back into view if it was stuck. A page with such a row never locks its scroll in fill sizing (`_scrollingRows` in `lib/src/widgets/paged_body.dart`, `test/row_pin_sticky_test.dart`).
- The header checkbox selects or clears all rows loaded on the page (or loaded pages in infinite scroll).
- Shift-click range selection and Up/Down follow `displayedItems`, which skips collapsed groups and respects pinned rows.
- Moving the current cell scrolls it into view in both axes, including unbuilt columns in `fixed` mode and columns that would sit behind frozen columns.
- Rows report `selected` semantics in `single`/`multiple`; cells report `selected` in `cell`.

| What | Where |
| --- | --- |
| Modes | `GridSelectionMode` in `lib/responsive_data_grid.dart` |
| Cell value object and widget props | `GridCell`, `ResponsiveDataGrid` in `lib/src/grid.dart` |
| State, keyboard and scrolling | `lib/src/grid_state.dart` |
| Controller API | `lib/src/grid_controller.dart` |
| Theme tokens | `GridBodyTheme` in `lib/src/theme.dart` |
| Row/cell/header UI | `lib/src/widgets/row.dart`, `field.dart`, `header_row.dart` |
| Tests | `test/selection_test.dart` |

## State reporting

`onStateChanged` gets a `GridStateSnapshot` through `_notifyState` after a refresh, restore or column, row or size change. A page change from the pager or `setPage` reports once, after that page loads (`_reportedPage`); a failed or superseded load does not. `setPage` waits for a running refresh (`_refresh`) before it turns, and gives up if a newer refresh replaces that one. Other reports carry the current `pageNumber`, loaded or not. Internal loads use `_loadPage`, which reports nothing.

## View data

- `ResponsiveDataGridController.viewData` builds a `GridViewData` on each read from `ResponsiveDataGridState.viewData`: `loadedItems` (collapsed groups included), selection, current cell, columns with `visible` in `_columnOrder` with frozen first (breakpoints ignored), the footer's aggregates for those columns and the total. After a load error, and while `_pagesStale`, rows, selection, current cell, aggregates and total are empty.
- The package draws no charts and takes no chart dependency; a host listens to the controller.
- The controller notifies through `_emit` after a load, page change or restore, more infinite-scroll rows, selection, edits, paste saves, row order or pins, and columns hidden by the grid or the parent.

| What | Where |
| --- | --- |
| `GridViewData`, controller getter | `lib/src/grid_controller.dart` |
| Snapshot | `viewData` in `lib/src/grid_state.dart` |
| Tests | `test/view_data_test.dart` |

## Printing

- `responsive_data_grid_print/` is a separate package so the grid takes no printing plugin. It reads only `ResponsiveDataGridController` and `GridViewData`.
- `GridPrintButton` goes in `GridToolbar.actions`. `printGrid` opens the OS print dialog, or the share sheet where the platform cannot print. `buildGridPdf` lays out the view: visible copyable data columns, group headings from `groupColumns`, and the footer totals.

| What | Where |
| --- | --- |
| Button, print and PDF | `responsive_data_grid_print/lib/responsive_data_grid_print.dart` |
| Tests | `responsive_data_grid_print/test/` |

## Editing

- `GridEditMode.none` (default) leaves the grid read-only.
- Editing is opt-in per column via `editable: true` and requires a commit callback for the active mode (`onCellCommit` for `inCell`, `onRowEdit` for `inline`). `WidgetColumn` and `CommandColumn` always return `canEdit == false`.
- The grid never mutates items. Returning a string from `onCellCommit` or `onRowEdit` keeps the editor open with that message; throwing keeps the editor open with localized `editFailed` copy. Parse errors keep the editor open with localized validation copy.
- Unchanged edits close without calling the commit callback. Duplicate commits while saving are ignored. A completion that arrives after a cancel or mode change leaves the editor state alone, though an accepted one still recomputes client side totals and notifies the controller. `_commitEdit` is the one save path for typed edits in both modes; it and paste call the host through `_invokeCommit`. After an accepted save a client side grid computes totals and groups again (`_recomputeClientPages`, once per paste): ungrouped rows keep their places, a grouped page takes the rows of its new groups and steps back a page if it empties. A `loadData` grid waits for the app to refresh.
- Gestures follow Kendo, in any `selectionMode` (including `none`): a plain mouse click on an editable cell starts an `inCell` edit; touch, and `inline` mode, take a double tap or click. A press that edits does not call `itemTapped`; Shift/Ctrl presses only select. Long-press never edits; with `allowContextMenu` it opens the menu, which offers Edit, and otherwise an editable cell ignores it. A semantic activation (no pointer kind) counts as a click; `inline` cells add an Edit semantics action. `handleCellPress` counts the two taps itself, because `onDoubleTap` would delay every tap and lose Shift/Ctrl. Enter or F2 starts editing when selection is enabled. Enter commits, Escape cancels, and Tab/Shift+Tab commit and advance in `inCell` mode. Starting an edit elsewhere commits a changed draft first.
- Both modes render Save/Cancel and errors below the row via `PinToHorizontalViewport`, so touch users can finish any editor at 390px in both `fixed` and `responsive`.
- An edit lasts only while its row and an editor of it are on screen (`_reconcileEdit`, after each build): paging, filtering, reload, group collapse or a hidden column cancel it unsaved; a sort or replaced equal row keeps it, and the commit gets the row on screen. A replaced row is followed by `_followRow`, which refreshes clean drafts and cancels on a conflict. `_commitEdit` refuses while loading or after a load error. Multi-line strings are read-only (`canEditCell`).
- Editing a cell reuses `revealIfPending` / `_scrollHorizontallyToColumn` so off-screen cells scroll into view.

| What | Where |
| --- | --- |
| Modes and callbacks | `GridEditMode`, `GridCellCommit`, `GridRowEdit` in `lib/responsive_data_grid.dart` |
| Column opt-in | `editable`, `canEdit` in `lib/src/definitions/column.dart` and `columns/*.dart` |
| Typed editors, parsing, inline bar | `lib/src/widgets/cell_editor.dart` |
| State, keyboard, lifecycle | `lib/src/grid_state.dart` |
| Controller API | `lib/src/grid_controller.dart` |
| Theme tokens | `GridBodyTheme` in `lib/src/theme.dart` |
| Localized copy | `GridLocalizations` in `lib/src/localizations.dart` |
| Row/cell integration | `lib/src/widgets/row.dart`, `field.dart` |
| Tests | `test/editing_test.dart` |

## Context menu and clipboard copy

- Row/cell context menu is opt-in via `allowContextMenu` (default `false`). When enabled, right-click opens it on desktop, long-press on touch, and `Shift+F10` / context menu key when `selectionMode != GridSelectionMode.none` and the grid body has primary focus.
- `contextMenuBuilder(context, item, column, defaultItems)` receives the built-in items (copy cell, copy row, copy selection, paste, edit) so callers can add, reorder, replace, or suppress them. Delete is implemented through `contextMenuBuilder`.
- Right-click/long-press/menu-key in `single` or `multiple` selects the row when it is not already selected (preserving existing multi-selection when right-clicking a selected row) and moves the current cell.
- `Ctrl/Cmd+C` copies the current cell (`cell` mode) or selected rows (`single`/`multiple` mode, falling back to the current cell) as TSV when `selectionMode != GridSelectionMode.none` and `_bodyFocusNode.hasPrimaryFocus`, so it never steals copy from a focused text editor.
- TSV output uses visible columns in display order (`layoutColumns`) with formatted values, omits `WidgetColumn`, `CommandColumn`, and `copyable: false` columns, flattens `\r\n`/`\r`/`\n`/`\t` to spaces, and prefixes non-numeric values whose trimmed start is `=`, `+`, `-`, `@`, `"`, or a full-width form with `'`. Numbers (`raw is num`) are left untouched.
- While loading or after a load error nothing is copied by any path (`_copyToClipboard`), and `Ctrl/Cmd+C` and `Shift+F10` / menu key are consumed. A copy takes only rows the current source has loaded.
- Paste (`_pasteAt`): `Ctrl/Cmd+V` with the body's primary focus and `hasEditableColumns`, or the menu's Paste item on any copyable or editable cell of an editable grid. `_pasteSeparator` picks tab or the locale CSV separator (`,`, or `;` where `,` marks decimals; never for text that is all numbers or that this grid copied, or onto a `copyable: false` anchor) and `_parseDelimited` reads it; the rectangle starts at the anchor cell over `displayedItems` and the `layoutColumns` that copy writes (widget, command and `copyable: false` columns take no cell, unless one is the anchor); read-only cells are skipped by position. All values go through `_parseEditDraft` (after `_pastedText`) before the first save, so one bad value saves nothing.
- Paste saves through `_invokeCommit`, the same call an edit makes, one at a time, waiting a frame and any load between them. Each save takes the row in `items` or the page cache that `==` the planned one. A rejected or throwing save, a vanished row or edit mode, or a planned cell whose value changed, stops it with `_pasteError` shown above the rows. No edit starts while a paste runs.
- The browser context menu on web is the app's to disable (`BrowserContextMenu`); it is global.

| What | Where |
| --- | --- |
| Public types | `GridContextMenuItem`, `GridContextMenuBuilder` in `lib/responsive_data_grid.dart` |
| Widget props | `allowContextMenu`, `contextMenuBuilder` in `lib/src/grid.dart` |
| Menu widget, route, TSV writer and reader | `lib/src/widgets/context_menu.dart` |
| Header column menu action | `lib/src/widgets/column_menu.dart` |
| State, clipboard copy and paste, shortcuts | `lib/src/grid_state.dart` |
| Theme tokens | `GridMenuTheme` in `lib/src/theme.dart` |
| Localized copy | `GridLocalizations` in `lib/src/localizations.dart` |
| Cell/header triggers | `lib/src/widgets/field.dart`, `column_header.dart` |
| Tests | `test/context_menu_copy_test.dart`, `test/clipboard_paste_test.dart` |

## Filters

- The grid, the .NET library and `toOdata()` must select the same rows
  for the same criteria. Clauses combine left to right.
- A filter restored from JSON works the same as one set by the user.
- `initialLoadCriteria.filterBy` seeds the column filters, and re-seeds them
  when it changes. For column filters `initialState` takes precedence.
- A filter naming no column goes with every `loadData` call, after the column
  filters. `initialLoadCriteria` wins over a saved state for the same field. A
  saved one for another field stays until `clearFilters`.
- The toolbar search takes over the first string column's filter. Clearing the
  search puts that filter back.
- Only Between has an end value. Choosing another operator drops it.
- A Between with only one value is no filter: the grid neither sends nor
  applies it.
- Saved filter state that already holds two values is left as saved until
  the user picks the operator or edits the value in the column menu. A list
  set in code with `equals` or `notEqual` is still sent in full.

| What | Where |
| --- | --- |
| Filtering in Dart | `LoadCriteria.filterItems` in `client_filtering/` |
| Filtering in .NET | `ApplyFilterPredicates` in `dotnet/` |
| OData | `toOdata` in `responsive_data_grid/lib/src/extensions.dart` |
| Filter row editors | `responsive_data_grid/lib/src/widgets/filter_row.dart` |
