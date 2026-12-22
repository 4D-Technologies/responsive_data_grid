part of '../responsive_data_grid.dart';

/// What a [ResponsiveDataGrid] is showing, for a host to feed a chart or a
/// summary. Read it from [ResponsiveDataGridController.viewData].
class GridViewData<TItem extends Object> {
  /// The rows loaded for the current view, in grid order: the current page, or
  /// every page loaded so far with infinite scroll. Rows in collapsed groups
  /// are included.
  ///
  /// After a failed load, and until one succeeds, the rows, selection and
  /// totals are empty, [currentCell] is null and [totalCount] is 0.
  final List<TItem> items;

  final Set<TItem> selectedItems;

  /// The current cell, which is the selection in [GridSelectionMode.cell].
  final GridCell<TItem>? currentCell;

  /// The columns not hidden, in display order. A breakpoint that leaves a
  /// column out of the layout does not remove it here.
  final List<GridColumn<TItem, dynamic>> columns;

  /// The columns the rows are grouped by, outermost first. A hidden column is
  /// listed here too.
  final List<GridColumn<TItem, dynamic>> groupColumns;

  /// The totals over the filtered rows that the grid's footer shows, for the
  /// [columns] listed.
  final List<AggregateResult> aggregates;

  /// The number of rows that match the filters, on every page.
  final int totalCount;

  const GridViewData({
    required this.items,
    required this.selectedItems,
    required this.currentCell,
    required this.columns,
    required this.groupColumns,
    required this.aggregates,
    required this.totalCount,
  });
}

/// Imperative API for a [ResponsiveDataGrid]. Optional; the grid still works
/// without one. Do not use after [dispose].
class ResponsiveDataGridController<TItem extends Object>
    extends ChangeNotifier {
  ResponsiveDataGridState<TItem>? _client;
  var _disposed = false;

  bool get isAttached => _client != null;

  bool get isLoading => _client?.isLoading ?? false;

  int get pageNumber => _client?.pageNumber ?? 1;

  LoadCriteria? get criteria => _client?.criteria;

  void _attach(ResponsiveDataGridState<TItem> state) {
    _client = state;
  }

  void _detach(ResponsiveDataGridState<TItem> state) {
    if (identical(_client, state)) {
      _client = null;
    }
  }

  void _emit() {
    if (_disposed) return;
    notifyListeners();
  }

  Future<void> refresh() async {
    await _client?.refreshData();
    _emit();
  }

  Future<void> setPage(int pageNumber) async {
    await _client?.setPage(pageNumber);
    _emit();
  }

  Future<void> clearFilters() async {
    await _client?.clearFilters();
    _emit();
  }

  void setColumnVisible(String fieldName, bool visible) {
    _client?.setColumnVisible(fieldName, visible);
    _emit();
  }

  void autoFitColumns() {
    _client?.autoFitColumns();
    _emit();
  }

  void autoFitColumnsToGrid() {
    _client?.autoFitColumnsToGrid();
    _emit();
  }

  Set<TItem> get selectedItems =>
      Set<TItem>.unmodifiable(_client?.currentSelectedItems ?? const {});

  GridCell<TItem>? get currentCell => _client?.currentCell;

  /// The current view, or null while no grid is attached. The controller
  /// notifies its listeners when it changes, so read it in a listener.
  GridViewData<TItem>? get viewData => _client?.viewData;

  void selectItems(Set<TItem> items) {
    _client?.selectItems(items);
  }

  void clearSelection() {
    _client?.clearSelection();
  }

  bool get isEditing => _client?.isEditing ?? false;

  bool get hasUncommittedChanges => _client?.hasUncommittedChanges ?? false;

  TItem? get editingItem => _client?.editingItem;

  String? get editingFieldName => _client?.editingFieldName;

  void startEdit(TItem item, {String? fieldName}) {
    _client?.startEdit(item, fieldName: fieldName);
  }

  Future<bool> commitEdit() async => await _client?.commitEdit() ?? false;

  void cancelEdit() {
    _client?.cancelEdit();
  }

  void toggleRowExpanded(TItem item) {
    _client?.toggleRowExpanded(item);
    _emit();
  }

  bool isRowExpanded(TItem item) => _client?.isRowExpanded(item) ?? false;

  void reorderRow(int from, int to) {
    _client?.reorderRow(from, to);
    _emit();
  }

  void pinRow(TItem item, {GridRowPin position = GridRowPin.top}) {
    _client?.pinRow(item, position: position);
    _emit();
  }

  void unpinRow(TItem item) {
    _client?.unpinRow(item);
    _emit();
  }

  GridStateSnapshot? captureState() => _client?.captureState();

  void restoreState(GridStateSnapshot snapshot) {
    _client?.restoreState(snapshot);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _client = null;
    super.dispose();
  }
}
