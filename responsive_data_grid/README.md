# responsive_data_grid

[![CI](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml/badge.svg)](https://github.com/Objective-Holdings-Inc/responsive_data_grid/actions/workflows/ci.yml)
[![pub package](https://img.shields.io/pub/v/responsive_data_grid.svg)](https://pub.dev/packages/responsive_data_grid)

A Flutter data grid inspired by Kendo UI Grid: paging, sorting, filtering, grouping, and a bootstrap-style 12-column layout.

Companion backends: `client_filtering` (Dart), the `dotnet/` folder (NuGet), and `javascript/` (TypeScript). All three speak the same `LoadCriteria` JSON.

## Features

- Client-side (`items`) and server-side (`loadData`) constructors
- Paging: `pager`, `infiniteScroll`, `none`, and `auto`
- Single- and multi-column sort, menu and row filters, grouping with group footers
- Aggregates, column visibility, freeze, sticky columns, resize, reorder
- `GridSizing.fill` / `shrinkWrap` / `auto` for tabbed pages and infinite min/max height
- `ResponsiveDataGridTheme` under `MaterialApp` and `CupertinoApp`
- Context menu, clipboard copy and paste
- English and Spanish `GridLocalizations`

## Install

```yaml
dependencies:
  responsive_data_grid: ^4.0.0
  client_filtering: ^0.1.0
```

Add `GridLocalizations.delegate` next to the Flutter delegates.

```dart
MaterialApp(
  localizationsDelegates: [
    GridLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: GridLocalizations.supportedLocales,
  home: const MyGridPage(),
);
```

## Getting started

Always specify the row generic: `ResponsiveDataGrid<Order>`.

### Client-side

```dart
ResponsiveDataGrid<Order>.clientSide(
  items: orders,
  pageSize: 20,
  pagingMode: PagingMode.pager,
  columns: [
    IntColumn(
      fieldName: 'id',
      header: const ColumnHeader(text: 'Id', showFilter: true, showOrderBy: true),
      value: (row) => row.id,
      xsCols: 2,
    ),
    StringColumn(
      fieldName: 'name',
      header: const ColumnHeader(text: 'Name', showFilter: true, showOrderBy: true),
      value: (row) => row.name,
      xsCols: 10,
    ),
  ],
);
```

### Server-side `LoadCriteria` contract

`loadData` receives a `LoadCriteria` and must return a `ListResponse<T>` (or `null`). Honor `skip` / `take` for paging. Filters, sorts, groups, and aggregates arrive as lists you can send to your API as JSON or OData (`criteria.filterBy.toOdata()`). `toOdata()` returns an unencoded expression, so pass it through `Uri` `queryParameters` or percent-encode it. Do not insert it into a URL string as is.

```dart
ResponsiveDataGrid<Order>.serverSide(
  pagingMode: PagingMode.pager,
  pageSize: 25,
  loadData: (criteria) async {
    final page = await api.fetchOrders(
      skip: criteria.skip ?? 0,
      take: criteria.take ?? 25,
      filter: criteria.filterBy,
      orderBy: criteria.orderBy,
      groupBy: criteria.groupBy,
      aggregates: criteria.aggregates,
    );
    return ListResponse<Order>(
      totalCount: page.totalCount,
      items: page.items,
      groups: page.groups,
      aggregates: page.aggregates,
    );
  },
  columns: [ /* same column list */ ],
);
```

`PagingMode.none` sends `take: maximumRows` (default 99999) and omits the pager. On failure, the grid keeps its height, shows a retry overlay, and calls `onLoadError`. Retry repeats the load that failed.

## Column layout

`layoutMode` decides how columns share the width. Columns stay on one line in both modes; they never stack.

| Mode | Behavior |
| --- | --- |
| `GridLayoutMode.fixed` (default) | Like Kendo. Columns that need more than the width scroll horizontally, with a scrollbar |
| `GridLayoutMode.responsive` | Like a Bootstrap row. Columns always fill exactly the width available and never scroll |

`xsCols`, `smallCols` (576), `mediumCols` (768), `largeCols` (992) and `xlCols` (1200) set a column's size from each screen width up. A size you leave out comes from the next smaller one. In `responsive` mode the sizes are relative, so they do not have to add up to 12. Use 0 to leave a column out at a breakpoint:

```dart
ResponsiveDataGrid<Order>.clientSide(
  layoutMode: GridLayoutMode.responsive,
  items: orders,
  columns: [
    StringColumn(fieldName: 'customer', xsCols: 8, mediumCols: 5, /* ... */),
    StringColumn(fieldName: 'notes', xsCols: 0, mediumCols: 5, /* ... */),
    IntColumn(fieldName: 'total', xsCols: 4, mediumCols: 2, /* ... */),
  ],
);
```

A pixel `width` is kept when there is room for it, and the other columns share the rest. Dragging a column edge gives it a pixel width. Columns sized by segments never shrink below half their share; past that, every column scales down. Filling the width wins over `minWidth` and `maxWidth`.

What the user does to a column (hide, pin, resize, sort, filter,
aggregates) stays when your widget rebuilds with new column objects that
have the same field names. A value you change on a column wins.

## Paging

| Mode | Behavior |
| --- | --- |
| `pager` | One page of `pageSize` rows plus a pager |
| `infiniteScroll` | Loads the next page as the user scrolls. Needs a bounded height, or set `minHeight` / `maxHeight` |
| `none` | Loads up to `maximumRows` in one request |
| `auto` | Infinite scroll when the host height is bounded (including an explicit `height`); pager when the parent is a scroll view. `GridSizing.fill` and `shrinkWrap` force pager |

With one page or none the pager has no arrows or page numbers. It keeps the
range and the page-size picker while there are more rows than the smallest
option in `pageSizeOptions`, and is otherwise not shown.

When the full pager does not fit, as on a phone, it keeps previous, next, the range label and the page size.

`onStateChanged` reports a new page once it has loaded. A page change that fails is reported when a retry succeeds, and one overtaken by another is not reported. A later sort, filter or column change reports the page the grid is on, loaded or not.

## Height and scrolling

- `GridSizing.auto` (default): `height` if set, otherwise fill a bounded parent or shrink-wrap in a scroll view
- `GridSizing.fill`: never shorter than one page of rows plus header, filter row, groups, footers, and pager. A taller parent is filled. Leftover space below real rows is empty body background, not fake row chrome. A short tight parent keeps an inner body scrollbar. An unbounded parent (tab `ListView`) uses that minimum so the **host** scrolls
- `GridSizing.shrinkWrap`: size to the current page; the host scrolls
- Infinite scroll clamps the **entire** grid between `minHeight` and `maxHeight`, including inside an unbounded parent

`ResponsiveDataGridState.minimumHeight` is the computed floor.

## Grouping and infinite scroll

Grouped pager bodies pin the current group header while its rows scroll. Infinite scroll keeps group headers, nested groups, and group footers. Client-side grouped infinite scroll pages **groups**, not raw rows. A server `loadData` should return the same shape: `ListResponse.groups` for the requested `skip`/`take` of groups.

Row pin, sticky rows, and row reorder apply to the ungrouped pager only. A sticky row is not pinned while its detail is open or it is being edited.

## Selection

Set `selectionMode` (default `GridSelectionMode.none`) to enable selection and keyboard navigation:

| Mode | Behavior |
| --- | --- |
| `GridSelectionMode.none` | Default. No selection, checkboxes, or grid cursor |
| `GridSelectionMode.single` | Clicking selects one row and makes the clicked cell current |
| `GridSelectionMode.multiple` | Adds a checkbox gutter and header select-all checkbox for loaded rows. Click replaces, ctrl/cmd-click toggles, shift-click selects a range in displayed order, ctrl/cmd+A selects all loaded rows |
| `GridSelectionMode.cell` | The current cell is the selection |

Pass `selectedItems` and `onSelectionChanged` to control row selection, or leave `selectedItems` null for uncontrolled state. `onCurrentCellChanged` receives `GridCell<TItem>(item, fieldName)`, or null when the cell is cleared. `ResponsiveDataGridController` exposes `selectedItems`, `currentCell`, `selectItems`, and `clearSelection`.

Rows are matched by `==`. The selection persists across pages, sorts, filters and server loads, so give `TItem` an `==` and `hashCode` based on its id. Rows removed from client-side `items` leave an uncontrolled selection and the current cell, on a new list or on `controller.refresh()`; a controlled `selectedItems` is yours to trim. When a server grid switches to other data, such as another account, call `clearSelection()` or give the grid a new `key`. A ctrl/cmd or shift click selects without calling `itemTapped`.

When selection is enabled, the grid body is one focus stop (buttons in cells and group headers keep their own): Up/Down move the row, Left/Right move the cell (RTL-aware), Space selects (or toggles in `multiple`), and Enter calls `itemTapped` or toggles row detail expansion. Moving to an off-screen cell scrolls it into view horizontally (including unbuilt columns and past frozen columns) and vertically.

Theme colors live on `GridBodyTheme`: `selectedColor`, `currentCellBorderColor`, and `currentCellBorderWidth`. In a grid with selection checkboxes, detail rows or reordering, every row is at least as tall as those controls (`expandExtent`, `dragHandleHeight`, both 32 by default).

## Editing

Set `editMode` (default `GridEditMode.none`) and opt in per column with `editable: true` on `StringColumn`, `IntColumn`, `DoubleColumn`, `NumColumn`, `BoolColumn`, `DateTimeColumn`, `TimeOfDayColumn`, `DurationColumn`, or `EnumColumn`. `WidgetColumn` and `CommandColumn` are never editable.

| Mode | Callback | Behavior |
| --- | --- | --- |
| `GridEditMode.none` | — | Default. Read-only |
| `GridEditMode.inCell` | `onCellCommit(item, fieldName, value)` | One cell at a time, with Save/Cancel below the row. Enter commits, Escape cancels, Tab/Shift+Tab commit and move to the next/previous editable cell |
| `GridEditMode.inline` | `onRowEdit(item, values)` | All editable cells of one row with viewport-pinned Save/Cancel controls that fit phone width; `values` holds only changed fields |

The grid never mutates `TItem`. Return `null` from `onCellCommit` or `onRowEdit` to accept, or an error string to keep the editor open; thrown errors keep the editor open with localized `editFailed` copy. Both callbacks may be async. Invalid typed input keeps the editor open with a localized error message from `GridLocalizations`. Starting an edit elsewhere commits the changed draft first, and stays put if that is rejected. A string value with a newline in it is read-only, because the editors are single line. After an accepted save a `clientSide` grid computes its totals and groups again, without sorting or filtering the rows again until the next sort, filter or page; the totals cover the rows that match the filters after the save. A `loadData` app calls `controller.refresh()` to fetch new ones.

Start editing the way Kendo does: in `inCell` mode one mouse click on an editable cell, or a double tap on touch; in `inline` mode a double click or double tap. A click or tap that starts an edit does not call `itemTapped`, and Shift or Ctrl clicks only select. A long press never edits: with `allowContextMenu` it opens the context menu, which offers Edit, and without it it does nothing on an editable cell. A screen reader's activation counts as a click, and editable cells of an `inline` grid offer an Edit action. You can also press Enter or F2 on the current cell when selection is enabled, or call `controller.startEdit(item, fieldName: ...)`. A click, double click, double tap or screen reader activation that edits selects only its row. The menu's **Edit** item and the screen reader Edit action select the row, keeping a multiple selection that already holds it. Enter, F2 and `controller.startEdit` leave the selection as it is. `ResponsiveDataGridController` also exposes `isEditing`, `hasUncommittedChanges`, `editingItem`, `editingFieldName`, `commitEdit`, and `cancelEdit`.

Typed values: numbers use a dot as the decimal separator. Dates are shown as `yyyy-MM-dd` with any time of day after it, and the locale's short date is accepted too; a UTC value stays UTC.

An edit lasts while its row and editor are on screen. Scrolling and a sort that keeps the row keep the draft. Paging, filtering, a reload or items change that drops the row, collapsing its group, hiding the edited column, changing `editMode`, or losing the commit callback cancel it without saving. Rows are matched with `==`, so give server models `==` if a draft should survive a reload. When an equal row replaces the edited one, untouched editors take its values, and a changed value that also moved underneath cancels the edit. Nothing is saved while a load is pending or has failed.

Theme tokens live on `GridBodyTheme`: `editBorderColor`, `editErrorColor`, `editBackground`, `editPadding`, and `editActionExtent`.

## Context menu and clipboard copy

Right-clicking or long-pressing a column header (or pressing `Shift+F10` / the context menu key while a header has focus) opens the existing column menu, which includes **Copy column values** for non-widget/non-command columns. It copies the rows the grid is showing (the current page, or the loaded rows when scrolling), not the whole data set.

On Flutter web the browser shows its own context menu on a right-click too. Turn it off once, before `runApp`, with `if (kIsWeb) BrowserContextMenu.disableContextMenu();`. It applies to the whole app, so the grid does not do it for you.

Set `allowContextMenu: true` (default `false`) to enable the row/cell context menu:

- Desktop: right-click opens the menu at the pointer; `Shift+F10` or the context menu key opens it when selection is enabled and the grid body has focus.
- Touch: long-press opens the menu. It never starts an edit; a double tap does, and the menu offers **Edit** for editable cells.
- Below `menuSheetBreakpoint` the menu opens as a bottom sheet. At or above it, it opens anchored at the pointer/cell.
- Arrow keys move focus between menu items, `Enter` activates the focused item, and `Escape` closes the menu and restores focus.
- Default items: **Copy cell**, **Copy row**, **Copy selection** (when selection is enabled and non-empty), **Paste** and **Edit** (when editable). Use `contextMenuBuilder(context, item, column, defaultItems)` with `GridContextMenuItem` to add to (for example, a destructive Delete action), reorder, or replace them. Returning an empty list suppresses the menu.

When `selectionMode` is not `GridSelectionMode.none`, `Ctrl+C` / `Cmd+C` copies the current cell (`cell` mode) or the selected rows (`single`/`multiple` mode; the current cell when no row is selected) as TSV when the grid body has focus (never stealing copy from a focused text editor). Only rows the grid has loaded from its current source are copied. Copied TSV uses visible columns in display order with formatted values, skips `WidgetColumn` and `CommandColumn`, replaces tabs and newlines inside values with spaces, and prefixes text values starting with `=`, `+`, `-`, `@`, `"`, or a full-width `＝＋－＠` with `'` so spreadsheets do not treat them as formulas. Numbers are left alone. Nothing is copied while loading or after a load error.

A copy takes the column's value, not what `customFieldWidget` draws. Set `copyable: false` on a column whose value is masked or secret to keep it off the clipboard.

## Clipboard paste

With an `editMode` and its commit callback set, `Ctrl+V` / `Cmd+V` pastes into the grid when `selectionMode` is not `GridSelectionMode.none` and the grid body has focus (a focused text editor keeps its own paste). The context menu's **Paste** item does the same from the cell it was opened on; it is offered on any data cell, so a copied row can be pasted back from its first column. A read-only grid ignores paste.

- Text with a tab in it is read as spreadsheet TSV: tabs between cells, one line per row, and quotes around a cell that holds a tab or newline. Newlines and tabs inside a cell become spaces.
- Text without a tab is read as CSV: cells split on `,`, or on `;` in locales that write decimals with a comma, and a quoted cell keeps its separator (`"Doe, John"`). Unquoted `Doe, John` becomes two cells. Text whose lines are each one number is not split, neither is text this grid copied itself, and neither is anything pasted onto a `copyable: false` cell, whose masked value may hold a comma.
- Values fill a rectangle from the current cell over the displayed rows and the columns that copy writes, so widget, command and `copyable: false` columns take no value, except the cell you paste from. A value that lands on a read-only column, or past the last row or column, is skipped; the others do not shift.
- Each value is read like typed editor input. Numbers may also be grouped as the grid copies them for the locale (`1,234.5` in `en`, `1.234,5` in `es`), so in `es` a pasted `1.234` is one thousand two hundred thirty-four. Booleans take `true`, `false` or the column's `trueText` / `falseText`; enums take the value's name or label. The `'` that copy puts before formula-like text is removed. A cell pasted back onto its own displayed text is left as it is. A custom `format` that the editor cannot read, such as a currency, is rejected.
- Every value is read first. If one does not parse, an error naming the column is shown and nothing is saved.
- Changes are saved with `onCellCommit` (one call per changed cell) or `onRowEdit` (one call per changed row), one after another, each with the row the source holds at that time, matched with `==`. A returned error or a throw stops the paste and shows the message; earlier saves stay. The paste also stops if a row it still has to save is gone, or a cell it has yet to write no longer holds the value it held when you pasted (a host that recalculates that column, or another source). A replaced source is caught only where its values differ: if rows from different sources can be `==`, wrap the grid in `KeyedSubtree(key: ValueKey(parentId), child: ...)`, so switching sources ends the paste. If the clipboard cannot be read, for example when a browser denies access, a message says so.

## Charts and summaries

The package draws no charts. `controller.viewData` hands what the grid is showing to yours. The controller notifies when it changes, so listen to it around the chart only:

```dart
final controller = ResponsiveDataGridController<Sale>();

Column(
  children: [
    Expanded(
      child: ResponsiveDataGrid<Sale>.clientSide(
        controller: controller,
        items: sales,
        columns: columns,
      ),
    ),
    ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final view = controller.viewData;
        if (view == null) return const SizedBox.shrink();
        return SalesChart(view.items); // your chart widget
      },
    ),
  ],
)
```

| `GridViewData` | Holds |
| --- | --- |
| `items` | The rows loaded for the view, in grid order: the current page, or every page loaded so far with infinite scroll, including rows in collapsed groups |
| `selectedItems`, `currentCell` | The selection. In `cell` mode it is `currentCell` |
| `columns` | The columns not hidden, in display order, whatever the breakpoint. `column.value(item)` reads a cell |
| `groupColumns` | The columns the rows are grouped by, outermost first, hidden ones too |
| `aggregates` | The totals over the filtered rows that the footer shows, for the listed `columns` |
| `totalCount` | The rows that match the filters, on every page |

After a failed load, and until one succeeds, `items`, `selectedItems` and `aggregates` are empty, `currentCell` is null and `totalCount` is 0. The lists are copies you cannot change; the rows and columns in them are the grid's own. Columns marked `copyable: false` are included, so leave masked values out of what you draw. Keep the controller in a `State` and dispose it.

## Printing

[`responsive_data_grid_print`](https://pub.dev/packages/responsive_data_grid_print) adds a print button and PDF of the current view. It is a separate package, so apps that never print take no printing plugin.

## Theming

Package defaults look like Kendo Grid. Set the look once on `ThemeData.extensions`; widget constructor values still override, same as `AppBar` vs `AppBarTheme`.

```dart
final base = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
);
final grid = ResponsiveDataGridTheme.fromTheme(base);
ThemeData(
  useMaterial3: true,
  colorScheme: base.colorScheme,
  extensions: [
    grid.copyWith(
      header: grid.header.copyWith(dividerWidth: 0),
      body: grid.body.copyWith(
        separatorThickness: 0,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        oddBackground: base.colorScheme.surfaceContainerLow,
      ),
    ),
  ],
);
```

Nested types: `chrome`, `header`, `body`, `filterRow`, `toolbar`, `title`, `pager`, `groupHeader`, `groupFooter`, `groupPanel`, `menu`. `fromCupertino` does the same under `CupertinoApp`. Empty grids show themed "No records available." chrome; `noResults` replaces that template.

`FilterableMode.menu` (default) keeps typed editors in the column menu. `row` / `menuAndRow` add a compact filter row for string, num, bool, date range (`Logic.between`), time, duration, and value-map columns. DateTime row filters use `showDateRangePicker` and a dedicated clear control so they stay usable on narrow columns.

A Between with only one value filled in applies no filter: it is not sent to `loadData` and hides no rows.

`initialLoadCriteria.filterBy` starts the grid filtered. Each filter is set on the column with its `fieldName`, so the user can change or clear it. A column holds one filter, so of two with the same `fieldName` only the last is used; use Between for a range. A filter naming no column is sent to every `loadData` call, the user cannot remove it, and a saved state does not replace it. One that only a saved state names is sent until `clearFilters`. A `clientSide` grid ignores it.

Header titles are centred in the space beside the sort and menu buttons. `ColumnHeader(alignment: AlignmentDirectional.centerStart)` puts a title at the start and `centerEnd` at the end, just before the buttons. This is separate from the column's `alignment`, which places the cell values.

## Small screens

On screens narrower than 576 (Bootstrap's `sm`) the column menu and group menu open as a bottom sheet across the screen, with the filter above the keyboard. Wider screens open them beside their button. `menuSheetBreakpoint` changes the width, and 0 always anchors the menu. The menu icons are `GridMenuTheme.icons`: Material by default, Cupertino in `ResponsiveDataGridTheme.fromCupertino`. A narrow pager keeps previous, next, the range and the page size.

`ColumnHeader(showMenu: false)` hides the column menu button, which leaves more room for the title on narrow columns. Menu filters go with it, so pair it with `FilterableMode.row` when the column still needs filtering.

The example app switches Light / Dark / Branded palettes from the kitchen-sink app bar. See the `theme` and `filter-row` catalog screens.

## Screenshots

![Kitchen sink with grouping, filters, multi-sort, search, and pager](doc/kitchen-sink.png)

Kitchen sink: grouping, filters, multi-column sort, toolbar, and pager.

![Example catalog grouped by Overview, Data, Paging, Height, and Columns](doc/catalog.png)

Example catalog. Jump to a screen with `--dart-define=DEMO_SCREEN=<id>`.

## Example app

```
cd responsive_data_grid/example
flutter run
```

The home catalog is grouped into Overview, Data, Paging, Height, and Columns. Jump to a screen with `--dart-define=DEMO_SCREEN=<id>` (see `example/README.md`).

## Additional packages

For a C# WebAPI that turns `LoadCriteria` into a LINQ / Entity Framework expression tree, see the `dotnet/` folder. TypeScript lives in `javascript/`.

## License

This software is **source-available** under the
[Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) (`LicenseRef-Objective-Holdings-SAL-1.0`). It is not open
source.

- **Free to use** as a dependency of your own product or service, for individuals and for organizations whose group
  (the organization plus every company it controls, is controlled by, or shares control with), in its last completed
  fiscal year, had gross revenue of US$30 million or less **and** raised US$30 million or less in equity or debt
  financing.
- **Commercial license required** if either figure is above US$30 million. You have 90 days after the end of the fiscal
  year in which you crossed it. Contact `licensing@git.objective.holdings`.
- **No forks, ports or competing libraries**, for anyone, except a temporary fork used only to send us a pull request.
- **Contributions welcome** under our [Contributor License Agreement](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CLA.md). See [CONTRIBUTING.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CONTRIBUTING.md).

This summary is not the license. [LICENSE.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) is the binding text.

Versions published before 2026-12-29 (up to commit
`0b9def16efaa8eac03c9495c75c875f730a53771`) were released under the Apache License 2.0 and remain under it, for those versions
only.
