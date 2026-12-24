part of '../responsive_data_grid.dart';

typedef GridDetailBuilder<TItem extends Object> =
    Widget Function(BuildContext context, TItem item);

enum GridDetailExpandMode { single, multiple }

enum GridRowPin { none, top, bottom }

/// Identifies one cell in a [ResponsiveDataGrid] by its row item and column field name.
class GridCell<TItem extends Object> {
  final TItem item;
  final String fieldName;

  const GridCell(this.item, this.fieldName);

  @override
  bool operator ==(Object other) =>
      other is GridCell<TItem> &&
      other.item == item &&
      other.fieldName == fieldName;

  @override
  int get hashCode => Object.hash(item, fieldName);

  @override
  String toString() => 'GridCell($item, $fieldName)';
}

class ResponsiveDataGrid<TItem extends Object> extends StatefulWidget {
  final Future<ListResponse<TItem>?> Function(LoadCriteria criteria)? loadData;
  final List<TItem>? items;

  final void Function(TItem)? itemTapped;

  final List<GridColumn<TItem, dynamic>> columns;
  final LoadCriteria? initialLoadCriteria;
  final GridStateSnapshot? initialState;
  final void Function(GridStateSnapshot state)? onStateChanged;
  final ResponsiveDataGridController<TItem>? controller;
  final int pageSize;
  final List<int> pageSizeOptions;
  final double? height;
  final bool resizable;

  /// Floor for [GridSizing.fill] and infinite-scroll height. When null, fill
  /// uses one page of rows plus header, groups, footers, and pager.
  final double? minHeight;

  /// Ceiling for infinite-scroll and resizable height.
  final double? maxHeight;

  /// How the grid chooses its vertical size. See [GridSizing].
  final GridSizing sizing;
  final double? separatorThickness;

  final SortableOptions sortable;

  final Widget? noResults;

  final CrossAxisAlignment rowCrossAxisAlignment;
  final CrossAxisAlignment headerCrossAxisAlignment;

  /// Segments in a full row, as Bootstrap's 12. In [GridLayoutMode.fixed],
  /// columns that add up to more scroll.
  final int reactiveSegments;
  final GridLayoutMode layoutMode;

  /// Screens narrower than this open the column and group menus as a bottom
  /// sheet across the screen. 576 is Bootstrap's `sm`. 0 always anchors the
  /// menu to its button.
  final double menuSheetBreakpoint;
  final FilterableMode filterable;
  final TitleDefinition? title;
  final GridToolbar? toolbar;
  final GridRowDecoration<TItem>? rowDecoration;
  final GridCellDecoration<TItem>? cellDecoration;
  final GridDetailBuilder<TItem>? detailBuilder;
  final bool Function(TItem item)? isRowExpandable;
  final GridDetailExpandMode detailExpandMode;
  final Set<TItem>? expandedItems;
  final void Function(Set<TItem> items)? onExpandedChanged;
  /// How rows or cells are selected. Anything but
  /// [GridSelectionMode.none] also gives the body a keyboard cursor.
  final GridSelectionMode selectionMode;

  /// The selected rows when the host controls them; null lets the grid keep
  /// them. Rows are matched by `==`, so override it to keep a selection
  /// across server loads.
  final Set<TItem>? selectedItems;

  /// Called with the whole selection when it changes.
  final void Function(Set<TItem> items)? onSelectionChanged;

  /// Called when the current cell moves, with null when it is cleared.
  final void Function(GridCell<TItem>? cell)? onCurrentCellChanged;

  /// How rows or cells are edited.
  final GridEditMode editMode;

  /// Commits a single cell change in [GridEditMode.inCell].
  /// Return null to accept, or an error message to keep the editor open.
  final GridCellCommit<TItem>? onCellCommit;

  /// Commits changed editable fields of a row in [GridEditMode.inline].
  /// Return null to accept, or an error message to keep the row open.
  final GridRowEdit<TItem>? onRowEdit;

  /// Enables the row/cell context menu (right-click on desktop, long-press
  /// on touch, Shift+F10 / menu key when selection is enabled). Off by default.
  /// A long press never starts an edit, with the menu or without it; a mouse
  /// click (in [GridEditMode.inCell]) or a double tap does.
  final bool allowContextMenu;

  /// Adds to, reorders, or replaces the row/cell context menu items when
  /// [allowContextMenu] is true.
  final GridContextMenuBuilder<TItem>? contextMenuBuilder;

  /// When true, a drag handle reorders rows on the current page. Disabled
  /// while sorted, grouped, in infinite scroll, or in reflow layout.
  final bool allowRowReorder;

  /// Called after a reorder. [from] and [to] are indices on the current page
  /// (not the full dataset). Client-side already updated page order.
  final void Function(int from, int to, TItem item)? onRowReorder;

  /// Declarative pin. Distinct from [isRowSticky]: pinned rows leave the
  /// scroll flow and park at the top or bottom of the ungrouped pager body.
  /// Ignored in infinite scroll and when grouping is active.
  final GridRowPin Function(TItem item)? rowPin;

  /// When true, the row stays in sort order but sticks to the top of the
  /// scrolling viewport as you scroll past it. Ungrouped pager only.
  final bool Function(TItem item)? isRowSticky;
  final List<GridHeaderGroup>? headerGroups;

  /// When true, visible columns size to their widest header or cell on first
  /// load. Per-column [GridColumn.autoSize] still applies when this is false.
  final bool autoSize;
  final EdgeInsets? padding;
  final EdgeInsets? contentPadding;
  final double? columnSpacing;
  final double? rowSpacing;
  final double? elevation;
  final PagingMode pagingMode;
  final int maximumRows;

  final int groupIndent;
  final bool allowGrouping;
  final GroupPanelDisplay groupPanel;
  final String? groupPanelHint;
  final bool allowAggregations;
  final void Function(Object error, StackTrace stackTrace)? onLoadError;

  const ResponsiveDataGrid.serverSide({
    GlobalKey<ResponsiveDataGridState<TItem>>? key,
    required Future<ListResponse<TItem>?> Function(LoadCriteria criteria)
    this.loadData,
    required this.columns,
    this.initialLoadCriteria,
    this.initialState,
    this.onStateChanged,
    this.controller,
    this.columnSpacing,
    this.rowSpacing,
    this.itemTapped,
    this.separatorThickness,
    this.pageSize = 50,
    this.pageSizeOptions = const [10, 25, 50, 100],
    this.height,
    this.resizable = false,
    this.minHeight,
    this.maxHeight,
    this.sizing = GridSizing.auto,
    this.sortable = SortableOptions.single,
    this.noResults,
    this.groupIndent = 15,
    this.allowGrouping = false,
    this.groupPanel = GroupPanelDisplay.collapsed,
    this.groupPanelHint,
    this.rowCrossAxisAlignment = CrossAxisAlignment.center,
    this.headerCrossAxisAlignment = CrossAxisAlignment.center,
    this.reactiveSegments = 12,
    this.layoutMode = GridLayoutMode.fixed,
    this.menuSheetBreakpoint = 576,
    this.filterable = FilterableMode.menu,
    this.title,
    this.toolbar,
    this.rowDecoration,
    this.cellDecoration,
    this.detailBuilder,
    this.isRowExpandable,
    this.detailExpandMode = GridDetailExpandMode.multiple,
    this.expandedItems,
    this.onExpandedChanged,
    this.selectionMode = GridSelectionMode.none,
    this.selectedItems,
    this.onSelectionChanged,
    this.onCurrentCellChanged,
    this.editMode = GridEditMode.none,
    this.onCellCommit,
    this.onRowEdit,
    this.allowContextMenu = false,
    this.contextMenuBuilder,
    this.allowRowReorder = false,
    this.onRowReorder,
    this.rowPin,
    this.isRowSticky,
    this.headerGroups,
    this.autoSize = false,
    this.padding,
    this.contentPadding,
    this.elevation,
    this.pagingMode = PagingMode.auto,
    this.allowAggregations = false,
    this.maximumRows = 99999,
    this.onLoadError,
  }) : items = null,
       super(key: key);

  const ResponsiveDataGrid.clientSide({
    GlobalKey<ResponsiveDataGridState<TItem>>? key,
    required List<TItem> this.items,
    required this.columns,
    this.initialLoadCriteria,
    this.initialState,
    this.onStateChanged,
    this.controller,
    this.groupIndent = 15,
    this.allowGrouping = false,
    this.groupPanel = GroupPanelDisplay.collapsed,
    this.groupPanelHint,
    this.itemTapped,
    this.separatorThickness,
    this.pageSize = 50,
    this.pageSizeOptions = const [10, 25, 50, 100],
    this.height,
    this.resizable = false,
    this.minHeight,
    this.maxHeight,
    this.sizing = GridSizing.auto,
    this.sortable = SortableOptions.single,
    this.noResults,
    this.rowCrossAxisAlignment = CrossAxisAlignment.center,
    this.headerCrossAxisAlignment = CrossAxisAlignment.center,
    this.reactiveSegments = 12,
    this.layoutMode = GridLayoutMode.fixed,
    this.menuSheetBreakpoint = 576,
    this.filterable = FilterableMode.menu,
    this.title,
    this.toolbar,
    this.rowDecoration,
    this.cellDecoration,
    this.detailBuilder,
    this.isRowExpandable,
    this.detailExpandMode = GridDetailExpandMode.multiple,
    this.expandedItems,
    this.onExpandedChanged,
    this.selectionMode = GridSelectionMode.none,
    this.selectedItems,
    this.onSelectionChanged,
    this.onCurrentCellChanged,
    this.editMode = GridEditMode.none,
    this.onCellCommit,
    this.onRowEdit,
    this.allowContextMenu = false,
    this.contextMenuBuilder,
    this.allowRowReorder = false,
    this.onRowReorder,
    this.rowPin,
    this.isRowSticky,
    this.headerGroups,
    this.autoSize = false,
    this.padding,
    this.contentPadding,
    this.columnSpacing,
    this.rowSpacing,
    this.elevation,
    this.pagingMode = PagingMode.auto,
    this.allowAggregations = false,
    this.maximumRows = 99999,
    this.onLoadError,
  }) : loadData = null,
       super(key: key);

  @override
  State<StatefulWidget> createState() => ResponsiveDataGridState<TItem>();

  EdgeInsets paddingOf(ResponsiveDataGridTheme theme) =>
      padding ?? theme.chrome.padding;

  EdgeInsets contentPaddingOf(ResponsiveDataGridTheme theme) =>
      contentPadding ?? theme.body.contentPadding;

  double columnSpacingOf(ResponsiveDataGridTheme theme) =>
      columnSpacing ?? theme.chrome.columnSpacing;

  double rowSpacingOf(ResponsiveDataGridTheme theme) =>
      rowSpacing ?? theme.chrome.rowSpacing;

  double elevationOf(ResponsiveDataGridTheme theme) =>
      elevation ?? theme.chrome.elevation;

  double separatorThicknessOf(ResponsiveDataGridTheme theme) =>
      separatorThickness ?? theme.body.separatorThickness;
}
