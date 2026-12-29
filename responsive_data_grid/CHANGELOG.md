# Change Log

## [4.0.0] - December 29th, 2026

- **License changed** from Apache-2.0 to the source-available [Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md). Organizations with more than US$30 million in yearly revenue or financing need a commercial license. Earlier versions stay under Apache-2.0.
- The repository moved to [Objective-Holdings-Inc](https://github.com/Objective-Holdings-Inc/responsive_data_grid). No code changes.
- Requires `client_filtering` ^0.1.0. No other code changes since 3.7.5.

## [3.7.5] - December 27th, 2026

- Fixed: `filterBy` in `initialLoadCriteria` was ignored, so a grid showed unfiltered rows. It is now set on its column, where the user can change or clear it, and follows a changed `initialLoadCriteria`. A filter naming no column is sent to every `loadData` call. For column filters `initialState` still takes precedence; for a filter naming no column, `initialLoadCriteria` wins over the saved state (#204).
- Fixed: a saved filter naming no column was sent with the first load only. It is now sent until `clearFilters`.
- Fixed: clearing the toolbar search removed the filter on the first string column. That filter now comes back.
- Check any `initialLoadCriteria.filterBy` you already pass: it now takes effect.

## [3.7.4] - December 27th, 2026

- Fixed: in the column menu, changing a date, time, duration or number filter away from Between kept the end value, so Equals sent two values. The end value is now dropped. Saved filter state that already holds two values is left as saved, and is sent that way until the user picks the operator or edits the value in the column menu. A list set in code with `equals` or `notEqual` is still sent in full (#202).
- Changed: a Between filter with only one value filled in now applies no filter, in server requests and in `clientSide` grids, including filters that are restored or set in code. Before, it was sent with one value, and a `clientSide` grid showed no rows. Passing one to `updateFilterCriteria` clears that column's filter (#203).

## [3.7.3] - December 24th, 2026

- Fixed: on a phone, the context menu and column menu sheets left a deep gap under their last item. They now keep just enough room for the iOS home indicator, and Android keeps its whole navigation inset (#199).
- The menus have one consistent, larger set of icons, and Cupertino icons under a Cupertino theme. `GridMenuTheme.icons` holds them; `GridMenuIcons.copyWith` replaces any of them.
- The group menu lines its rows and heading up with the other menus.
- Fixed: on a tablet, opening the group menu threw a `PrimaryScrollController` error.

## [3.7.2] - December 24th, 2026

- Fixed: in a `clientSide` grid, footer totals and groups kept their old values after an accepted edit or paste, and a row edited into a new group disappeared. They are now computed again. Rows are not sorted or filtered again until the next sort, filter or page (#193).
- Requires `client_filtering` ^0.0.31, so clearing the last value of an averaged column no longer throws.

## [3.7.1] - December 24th, 2026

- Fixed: a sticky row (`isRowSticky`) was clipped when its detail was expanded or it was being edited. A sticky row is now not pinned while its detail is open or it is being edited, and `GridSizing.fill` no longer locks scrolling on a page with such a row (#190).

## [3.7.0] - December 24th, 2026

- **Changed:** editing gestures now match Kendo. In `inCell` mode one mouse click on an editable cell starts editing (touch still takes a double tap), and a click that edits does not call `itemTapped`. A long press no longer starts an edit; it only opens the context menu when `allowContextMenu` is on. A screen reader's activation starts an in-cell edit, and `inline` cells offer it an Edit action (#188).

## [3.6.1] - December 22nd, 2026

- Fixed: the selection checkbox, row expander and reorder handle were squeezed when the cells were shorter than they are, as with text-only columns on web and desktop. Rows of a grid with these controls are now at least as tall as them, 32px by default (#186).

## [3.6.0] - December 22nd, 2026

- `GridViewData.groupColumns` lists the columns the rows are grouped by, and `GridLocalizations` adds `print` (`en`, `es`), for the new `responsive_data_grid_print` package (#54).

## [3.5.1] - December 22nd, 2026

- Fixed: `onStateChanged` is now called when the pager or `controller.setPage` changes page (#182).
- Fixed: a page change made while a refresh was running left an empty page. It now happens after the refresh.
- Fixed: an older page load that failed could show its error over a newer page.

## [3.5.0] - December 22nd, 2026

- `ResponsiveDataGridController.viewData` returns a `GridViewData` with the rows, selection, visible columns, aggregates and total of the current view, for a host's own chart or summary (#56). No chart dependency.
- The controller now also notifies when the pager changes page, infinite scroll loads more rows, a paste saves, a saved page is restored, or the parent changes `selectedItems` or a column's visibility.

## [3.4.0] - December 22nd, 2026

- Paste from the clipboard into editable cells (#55): `Ctrl+V` / `Cmd+V` when selection and editing are enabled and the grid body has focus, and a localized **Paste** context menu item. Spreadsheet TSV, or CSV, fills a rectangle from the current cell over the displayed rows and columns, and is saved through `onCellCommit` or `onRowEdit`. One value that does not parse saves nothing.
- `GridLocalizations` adds `paste`, `close`, `invalidValue` and `clipboardUnavailable` (`en`, `es`).

## [3.3.0] - December 22nd, 2026

- Opt-in row/cell context menu via `allowContextMenu` (default `false`), `contextMenuBuilder`, `GridContextMenuBuilder`, and `GridContextMenuItem` (#39). Right-click opens it on desktop, long-press on touch, and `Shift+F10` / context menu key when selection is enabled and the body has focus. When `allowContextMenu` is `true`, long-press opens the menu instead of starting an edit (the menu offers **Edit** for editable cells and double-tap still edits).
- Default context menu items: **Copy cell**, **Copy row**, **Copy selection**, and **Edit** (when applicable). `contextMenuBuilder` receives `defaultItems` so callers can add to (e.g. a destructive Delete item), reorder, or replace them, or return an empty list to suppress the menu.
- Fixed: after a reload failed, going back to page 1 showed the old rows with no error. The page is now loaded again.
- Fixed: on phones the column and group menu sheets now keep their last row above the home indicator.
- Menus use `GridMenuTheme`, open as a bottom sheet below `menuSheetBreakpoint`, support keyboard navigation (`ArrowUp`, `ArrowDown`, `Enter`, `Escape`), localize in `en` and `es` via `GridLocalizations`, and run in both Material and Cupertino hosts.
- Right-click, long-press, or `Shift+F10` / context menu key on a column header opens the existing `ColumnMenu`, which now includes **Copy column values** for data columns.
- `Ctrl+C` / `Cmd+C`, when `selectionMode` is not `GridSelectionMode.none` and the grid body has primary focus, copies the current cell (`cell` mode, or when no row is selected) or the selected rows as TSV without stealing copy from focused text editors.
- `GridColumn.copyable` (default `true`) keeps a column off the clipboard. Set it on masked or secret values: a copy takes the column's value, not what `customFieldWidget` draws.
- On Flutter web, call `BrowserContextMenu.disableContextMenu()` so the browser menu does not open over the grid's.
- TSV copy includes visible columns in display order with formatted values, skips `WidgetColumn` and `CommandColumn`, flattens embedded tabs and newlines to spaces, and prefixes formula-leading text values (`=`, `+`, `-`, `@`, `"`, and their full-width forms) with `'`; numeric values are left untouched.

## [3.2.0] - December 21st, 2026

- Row and cell selection via `selectionMode` (`GridSelectionMode.none`, `single`, `multiple`, `cell`), `selectedItems`, `onSelectionChanged`, `GridCell`, and `onCurrentCellChanged` (#12).
- `ResponsiveDataGridController` adds `selectedItems`, `currentCell`, `selectItems`, and `clearSelection`.
- `multiple` mode adds a checkbox gutter aligned across header, filter row, rows, and footers, with a header select-all checkbox for rows loaded on the page, ctrl/cmd-click toggle, and shift-click range selection in displayed order.
- Keyboard navigation follows the ARIA grid pattern with a single focus stop on the grid body: Up/Down/Left/Right (RTL-aware), Space to select/toggle, Enter to tap/expand, and ctrl/cmd+A in `multiple` mode. The current cell scrolls into view in both axes, including unbuilt columns in `GridLayoutMode.fixed` and past frozen columns.
- `GridBodyTheme` adds `selectedColor`, `currentCellBorderColor`, and `currentCellBorderWidth` with Material and Cupertino defaults, `copyWith`, and `lerp`.
- Rows report `selected` semantics in `single`/`multiple` mode; cells report `selected` in `cell` mode.
- Fixed: the header and filter row keep their bottom border under the pinned gutter and pinned columns.
- In-cell and inline row editing via `editMode` (`GridEditMode.none`, `inCell`, `inline`), `onCellCommit`, `onRowEdit`, and opt-in `GridColumn.editable` (`WidgetColumn` and `CommandColumn` stay read-only) (#12).
- Typed editors for `StringColumn`, `IntColumn`, `DoubleColumn`, `NumColumn`, `BoolColumn`, `DateTimeColumn`, `TimeOfDayColumn`, `DurationColumn`, and `EnumColumn`, with localized parse errors, async callback rejection/error handling, and `GridLocalizations` editing strings (`en`/`es`).
- `ResponsiveDataGridController` adds `isEditing`, `hasUncommittedChanges`, `editingItem`, `editingFieldName`, `startEdit`, `commitEdit`, and `cancelEdit`.
- Keyboard and touch triggers: double-tap or long-press starts editing in any selection mode; Enter/F2 start editing when selection is enabled; Enter commits, Escape cancels, and Tab/Shift+Tab commit and advance across editable cells in `inCell` mode. Both modes show Save/Cancel below the row, pinned so it fits a 390px phone in `fixed` and `responsive`.
- An edit lasts while its row and editor are on screen: paging, filtering, reload, item removal, a hidden column, `editMode` change or a lost callback cancel it unsaved. Multi-line strings are read-only.
- Fixed: `IntColumn`, `DoubleColumn` and `NumColumn` show a `null` value as blank instead of throwing.
- Fixed: in infinite scroll, `refresh()` calls `loadData` once per page instead of twice for page 1.
- `GridBodyTheme` adds `editBorderColor`, `editErrorColor`, `editBackground`, `editPadding`, and `editActionExtent` with Material and Cupertino defaults, `copyWith`, and `lerp`.

## [3.1.0] - December 21st, 2026

- On screens narrower than 576 the column menu and group menu open as a bottom sheet across the screen, clear of the keyboard. Change the width with `menuSheetBreakpoint`; 0 always anchors the menu to its button (#52).

## [3.0.4] - December 21st, 2026

- Column header titles are centred by default. Set `ColumnHeader.alignment` to `AlignmentDirectional.centerStart` for the old left alignment, or `centerEnd` to put a title at the right, before the sort and menu buttons (#171).
- A narrow pager keeps previous, next, the whole range label and the page size, and drops the first and last buttons and the page numbers. The range shrinks to fit rather than being cut off (#172).
- Page numbers are no longer shrunk on a wide pager.

## [3.0.3] - December 21st, 2026

- `GridLayoutMode.fixed` no longer scrolls into empty space past columns that end up narrower than their segments, from a pixel width or `maxWidth` (#165).
- `GridLayoutMode.fixed` shows a horizontal scrollbar while the columns overflow; on desktop it can be dragged (#167).
- The page-size picker shows a dropdown arrow (#169).

## [3.0.2] - December 21st, 2026

- A grid that gets wider (window resize, rotation, a side panel closing) no longer leaves columns blank in `GridLayoutMode.fixed`, and frozen columns, sticky columns and pinned group titles follow the new width (#163).

## [3.0.1] - December 20th, 2026

- Leaving a grid while it is loading no longer throws, and a load that finishes or fails afterwards is ignored; `onLoadError` is not called for it (#157).
- Retry repeats the load that failed: a failed page stays on that page, a failed filter or sort loads page 1 again, and infinite scroll loads the missing page (#157).
- A failed `initialState` / `restoreState` load shows the error with Retry instead of loading forever (#157).
- Hidden, pinned, sticky, resized, sorted and filtered columns and chosen aggregations survive a parent rebuild that passes new column objects with the same field names (#158). A value the parent changes on a column still wins. A column menu left open across a rebuild applies to the new column, including the number filter.
- With one page or none, the pager has no arrows or page numbers. It keeps the range and the page-size picker only while there are more rows than the smallest page size option, and is otherwise not shown (#159).

## [3.0.0] - December 20th, 2026

- `GridLayoutMode.responsive` scales columns to exactly the width available, using the Bootstrap breakpoints (`xsCols` to `xlCols`) for their relative sizes (#151). Columns stay on one line and the grid never scrolls horizontally.
- `GridLayoutMode.fixed` is the new name for `table`, and is still the default. `table` and `reflow` are deprecated names for `fixed` and `responsive`. `reflow` no longer wraps columns onto extra lines.
- A column sized 0 at the current breakpoint is not shown, so `xsCols: 0, mediumCols: 3` hides it on phones. A pixel width does not bring it back.
- Header cells keep the same height when narrow columns shrink their buttons.
- Breaking: removed the `bootstrap_grid` dependency, the `getColumns` / `getColumnHeaders` methods on the row, header and footer widgets, and the `totalSegments` / `layoutMode` parameters of `GridTableLayout`.
- In both modes, a grid with row detail or row reorder no longer scrolls sideways by the gutter width when its columns fit, and `autoFitColumnsToGrid` leaves room for the gutter. The gutters take their width from `body.expandExtent` and `body.dragHandleWidth`, so the row controls no longer overflow in either mode. The expand button keeps its `expandExtent` width beside the drag handle.
- A client-side grid keeps its page when `items` is a new list holding the same row objects in the same order (#155). A new or replaced row object still reloads from page 1, even if it compares equal.
- The pager range groups numbers as `Intl.defaultLocale` writes them, like number columns: `1–200 of 98,186` (#155).

## [2.1.0] - December 20th, 2026

- `ColumnHeader(showMenu: false)` hides a column's menu button, so the title gets that width on narrow columns (#149). Everything that is only in the menu is unavailable for that column; use `FilterableMode.row` to keep filtering. The default is unchanged.

## [2.0.6] - December 20th, 2026

- `filterBy.toOdata()` combines filters the same way as the grid's own filtering (#146). Equals and not-equals filters send every value instead of only the first, and clauses combine left to right with lowercase `and` / `or`. Is-not-empty filters exclude nulls.
- `toOdata()` on filters and sorts throws a `FormatException` when a field name is not an OData property path, so an edited snapshot cannot add to the query (#146). Paths such as `Customer/Name` still work. `escapeFieldName` is deprecated.
- The filter row keeps the typed text when an earlier load finishes while the user is still typing (#147). If code clears or replaces an applied filter in that moment, the change wins over the typed text.

## [2.0.5] - December 20th, 2026

- `filterBy.toOdata()` writes values as OData literals (#143). Quotes inside text are escaped, so a filter value can no longer break or extend the expression. The result is still not URL-encoded: pass it through `Uri` `queryParameters` or percent-encode it. Comparison operators quote strings and enum names, `DateTime` is sent in UTC, and `TimeOfDay` and `Duration` use OData formats. Remove any quoting you add yourself before calling it.
- Typing in a `DoubleColumn` filter row applies the filter instead of throwing (#144).

## [2.0.4] - December 20th, 2026

- `restoreState`, `initialState`, and `updateFilterCriteria` accept filters parsed from JSON instead of throwing a type error (#141). A saved enum value that no longer exists is dropped from its filter.
- The Duration column menu shows the minutes of the current filter instead of a blank field (#141).
- The int, double, num, and time column menus show the current value for less-than filters, and editing it replaces the old value (#141).

## [2.0.3] - December 20th, 2026

- Require `client_filtering` ^0.0.30. Releases 1.1.0 through 2.0.2 declared ^0.0.29 but use APIs that version does not have, so they do not compile from pub.dev (#120).

## [2.0.2] - November 4th, 2026

- Filter/sort refresh keeps the previous page painted under the loading scrim until the new page arrives, then drops other cached pages and resets infinite-scroll controllers (#135).
- DateTime filter-row opens a compact From/To dialog (not fullscreen `showDateRangePicker`), formats the cell with the column/local date style, and supports from-only, to-only, and both bounds (#136). Same-day ranges with distinct times show both endpoints.
- Bool filter-row clear is a sibling IconButton beside the dropdown so taps are not swallowed (#137).
- User column resize may grow past the declared `maxWidth` (soft preference); the raised max survives snapshot restore; resize handle hit target widened (#138).

## [2.0.1] - November 3rd, 2026

- DateTime filter-row editors pick a from/to range (`Logic.between`) with a compact in-field clear control (#128). The column-menu date filter uses From/To fields that stay inside the menu.
- Bool filter-row dropdowns show “Filter” as hint text, not as a selectable item (#129).
- `GridSizing.fill` + pager leftover space below real rows is empty body background, not fake empty rows that scroll (#130).

## [2.0.0] - November 3rd, 2026

- Nested `ResponsiveDataGridTheme` (`chrome`, `header`, `body`, `filterRow`, `toolbar`, `title`, `pager`, `groupHeader`, `groupFooter`, `groupPanel`, `menu`) with Flutter-style `copyWith` / `lerp`. Defaults are Kendo-like and seed from `ColorScheme` / `TextTheme` / `DividerTheme` / `visualDensity` only.
- Theme tokens for row separators, body cell padding, and odd/even rows (#126). `separatorThickness`, `contentPadding`, `padding`, `columnSpacing`, `rowSpacing`, and `elevation` are nullable widget overrides.
- `FilterableMode.menu` keeps typed filters in the column menu with no filter row. `row` / `menuAndRow` add compact typed row editors for string, num, bool, date, time, duration, and value-map columns; column-menu filters stay available in `row` too (#121).
- Column menu Aggregates appears only when `ColumnHeader.showAggregations` is true.
- Breaking: `copyWith(headerBackground: …)` becomes `copyWith(header: theme.header.copyWith(background: …))`.

## [1.1.2] - October 30th, 2026

- Header labels, sort/menu chrome, and the filter row stay in view with `FilterableMode.row` + `GridSizing.fill` when columns use explicit `width`s.

## [1.1.1] - October 30th, 2026

- `GridSizing.fill` paints empty row chrome from the last data row down to the pager when the current page has fewer rows than the filled body.

## [1.1.0] - October 30th, 2026

- README and example catalog cover V2: server-side `LoadCriteria`, paging modes, typed columns, empty/error, freeze/visibility, fill/shrink-wrap, theming, and grouping+infinite policy.
- `GridSizing.fill` sizes a paged grid to at least one full page of rows plus header, groups, footers, and pager, then fills a taller parent. The host page or tab scrolls; the grid body does not. Infinite scroll clamps the entire grid between `minHeight` and `maxHeight`, including in unbounded parents. `ResponsiveDataGridState.minimumHeight` exposes the computed floor.
- Per-column `rowspan` / `rowspanFor` hide consecutive equal formatted body cells on the ungrouped pager (not a stretched HTML rowspan). `colspan` occupies adjacent body columns in table layout (headers stay 1:1).
- Stacked headers via `headerGroups` (table layout; reflow shows leaf headers only) and `CommandColumn` for row actions that do not sort, filter, group, or aggregate.
- Row pinning (`pinRow` / `unpinRow` / `rowPin`) parks rows at the top or bottom of the ungrouped pager body. Sticky rows (`isRowSticky`) stay in order and stick to the top of the scrolling viewport after you scroll past them. Infinite scroll and grouped pages do not pin or stick. `unpinRow` overrides a `rowPin` selector.
- Optional `allowRowReorder` with a drag handle. Client-side updates page order and `onRowReorder` fires; disabled while sorted, grouped, or in infinite scroll.
- Optional `detailBuilder` for per-row master-detail expansion (`detailExpandMode` single or multiple, `isRowExpandable`, keyboard Enter).
- Optional `resizable` grid with a bottom drag handle, `minHeight` / `maxHeight`, and height in `GridStateSnapshot`.
- `autoSize` (grid or per-column) sizes to the widest header or cell on first load. `autoFitColumns()` repeats that at runtime; `autoFitColumnsToGrid()` then distributes leftover or overflow width to the viewport (honoring min/max).
- Columns can be `sticky`: they keep their place in the order and stay visible while the table scrolls horizontally, stacking at the start or end of the viewport only as they would otherwise leave view (not pulled on-screen from fully off-screen). Frozen columns still lock to the leading edge. `GridStateSnapshot` persists `sticky`.
- Optional `rowDecoration` and `cellDecoration` callbacks for per-row and per-cell `BoxDecoration`.
- RTL: `Directionality.rtl` places columns from the start and pins frozen columns to the visual start. Numeric/date cells default to end alignment.
- Table mode virtualizes off-screen columns (120px overscan). Frozen columns stay mounted.
- Body loading/error overlay the grid instead of replacing it, so height stays stable. Infinite scroll no longer uses `MaterialUiCompatibilityBridge`. Large paged lists virtualize rows (`ListView.builder`).
- Optional `GridToolbar` for search, column chooser, refresh, density, and export. Built-ins appear only when enabled.
- `ResponsiveDataGridController` refreshes, pages, clears filters, and captures state without a `GlobalKey`.
- `GridStateSnapshot` captures and restores page, page size, criteria, and column visibility/order/width/frozen/sticky via `captureState` / `restoreState` / `initialState` / `onStateChanged`.
- Headers, cells, pager buttons, and rows expose Semantics. Enter/Space activate a focused row; Enter on a sortable header toggles sort.
- Grouped pager bodies pin the current group header while its rows scroll; the next group header replaces it.
- Infinite scroll keeps group headers, nested groups, and group footers. Grouped pages load incrementally (client-side groups are paged as groups; servers should return the same).
- Groups expand/collapse, nested headers indent with `groupIndent`, and group membership matches DateTime/enum/num values without relying only on `toString()`.
- `FilterableMode` adds an always-visible filter row (`row` / `menuAndRow`) that shares `FilterCriteria` with the column menu.
- Filter menus show type-appropriate operators including null/empty. Multiple column filters combine with AND unless a clause sets `Operators.or`.
- Column menu adds sort, pin left, hide, and autosize alongside filter/aggregates, and scrolls on small screens.
- Grid chrome uses `GridLocalizations` (English and Spanish). Hosts add `GridLocalizations.delegate` and can switch locale; dates/numbers follow `Intl.defaultLocale`.
- Columns can be hidden (`visible`), frozen (`frozen`), resized (`width` / `setColumnWidth`), and reordered (`reorderColumn`). Frozen columns stay in view while the rest of the table scrolls.
- Pager shows compact page numbers that collapse with width, `1–50 of N` range text, and an optional page-size selector (`pageSizeOptions`). First/last stay disabled on empty data and never navigate to page 0.
- Table layout is the default (`GridLayoutMode.table`): one shared column geometry, sticky header while the body scrolls, and horizontal scroll that moves header, body, and footers together. `GridLayoutMode.reflow` restores bootstrap wrapping for card/form layouts.
- Empty grids show themed "No records available." chrome (`GridNoRecords`); `noResults` remains the full template override. Empty-state text uses the body color, not header foreground.
- Replacing or clearing `initialLoadCriteria.orderBy` no longer keeps stale column sorts; filter-only criteria updates keep extra clicked sorts.
- `SortableOptions.multiColumn` keeps click order in `orderBy`, uses `thenBy` for later columns, and shows 1-based sort indexes when two or more columns are sorted.
- Header cells use Kendo-like padding, compact sort/menu actions, and a column divider so the next label does not collide with the menu.
- `ResponsiveDataGridTheme` adds per-element tokens (header actions, dividers, title, pager, footer padding) and `ColumnHeader` can override padding, icon size, and action colors.
- The grid resolves chrome under both `MaterialApp` (`fromTheme`) and `CupertinoApp` (`fromCupertino`) via `material_ui` / `cupertino_ui`.
- Grouping UI is a labeled Kendo-style "Group by" panel (`GroupPanelDisplay.always`, `.collapsed`, or `.hidden`) with contrasting chips; grouping is also available from the column menu.

## [1.0.3] - September 3rd, 2026

- Fix date/time filters after `date_field` 7.
- Use `material_ui` for Material types (`TimeOfDay`, `InputDecoration`, icons) without taking a `cupertino_ui` dependency.
- Keep shared Flutter widgets (`Column`, `Text`, layout) from `flutter/widgets` via `material_ui`.
- Bridge `infinite_scroll_pagination` (still on SDK Material) with `MaterialUiCompatibilityBridge`.

## [1.0.2] - March 24th, 2025

- Update to infinite scroll 5.0.0

## [1.0.1] - February 14th, 2025

- Significant updates and improvements with breaking changes to formatting and a few other areas.
- Enables infinite scrolling on non-grouped grids.

## [0.0.25] - May 18th, 2022

- Update to Dart 2.17
- Update to Flutter 3.0.0

## [0.0.24] - April 19th, 2022

- Update to Dart 2.16
- Update to Flutter 2.10
- Update Github repro address
- Fix issue with latest Bootstrap_grid.

## [0.0.21] - September 10th, 2021

1. Added Pager control with paging functionality instead of just infinite scroll. Does not have the page numbers, just forward and back for now. Next step will be adding them.
2. Added pagerMode property that defaults to automatic which prefers infinite scroll, but in cases where there is unbounded height it will automatically use the pager and size the grid according to the contents.
3. Added pagerMode = none which will pull all of the data from the source up to the maxItems property.
4. Added serverSide and clientSide constructors that allow you to define how you're going to use the grid. Server mode pulls data as before using the loadData() method, whereas clientSide provides a list of items to be used.
5. Enabled client side full filtering and ordering when using a in memory list for the contents of the grid.
6. Improved filter types to include clear options.
7. Fixed a number of stubtle issues with generics.
8. Added InfiniteScollingList and updated the infinite scrolling functionality to use it with all of it's abilities which makes hte scrolling much smoother when getting from the data source, and handles errors better.
9. Refactored Columns to be explicit types to fix a series of issues with Dart not being able to infer column typing properly from what was put in. Added EnumColumn which allows you to quickly create a column that can filter on the values of an enum.
10. Depends on Dart 2.14 for better enum functionality (Enum can now be a constraint on generics!)
11. Updated to Flutter 2.5 implicitly, but still only depends on Flutter 2.2.
12. Updated linting to the new flutter 2.5 linting functionality.
13. Add Widget column type to pass in a hard coded widget quickly.

## [0.0.13] - September 7th, 2021

1. Added the remaining filter types and ensured that custom filters are possible. Cleaned up the entire filter process.
2. Fixed an issue with order by
3. Fixed multiple filter issue.
4. Made FieldName required.

## [0.0.12] - August 11th, 2021

1. Improved scrolling functionality so that the grid will scale automatically to whatever content there is, unless the height parameter is specified or it reaches the totality of the parent's height. If the grid is in a scrollable it will not itself scroll as this would cause an infinite height. Instead it will allow the parent scrollable to scroll and be the full size unless the height property is specified in which case there is a defined total height and it will then allow internal scrolling inside the parent scrollable.
2. Enabled scroll physics as an option on the grid that defaults to Bouncing.
3. Enable row divider option by setting separatorThickness. (Null = none)
4. Add Title support with themeing based on the appbar by default but you can override it.
5. Add elevation support - Give the grid a drop shadow
6. Add padding support - Add the grid in it's parent.
7. Added support for the DataTableTheme within theming so that all elements follow the same rules for styling by default as the DataTableTheme that you have assigned on your MaterialApp.
8. Added textStyle properties to both the header and the fields so that you can override the values on a case by case basis.

## [0.0.7]

- Updated to use client_filtering shared library

## [0.0.2]

- Changed LoadResult.items to List<TItem>

## [0.0.1]

- Initial commit of Responsive Data Grid
