part of '../responsive_data_grid.dart';

class ResponsiveDataGridState<TItem extends Object>
    extends State<ResponsiveDataGrid<TItem>> {
  late LoadCriteria criteria;
  int pageNumber = 1;

  /// The page [ResponsiveDataGrid.onStateChanged] last reported.
  int _reportedPage = 1;

  /// Completes when the newest running refresh ends.
  Future<void>? _refresh;
  late int _pageSize;

  var isLoading = false;
  Object? loadError;
  int _loadId = 0;

  final _dataCache = ResponseCache<TItem>();

  int get _takeCount =>
      widget.pagingMode == PagingMode.none ? widget.maximumRows : _pageSize;

  int _skipForPage(int page) =>
      widget.pagingMode == PagingMode.none ? 0 : (page - 1) * _pageSize;

  late List<String> _columnOrder;
  double? _height;
  double? _tableViewportWidth;
  List<double> _tableColumnWidths = const [];
  double _tableGutter = 0;

  /// Bumped after layout when the horizontal viewport changes size.
  final _viewportChanges = ValueNotifier(0);

  final _horizontalScroll = ScrollController();

  /// Room under the table so the horizontal scrollbar covers no row.
  static const _scrollbarGutter = 12.0;

  /// [_scrollbarGutter] while the columns overflow, and part of the height
  /// floor.
  var _scrollbarRoom = 0.0;
  var _didInitialAutoSize = false;
  var _restoredColumnLayout = false;
  PagingMode _activePagingMode = PagingMode.pager;
  final Set<TItem> _expandedItems = <TItem>{};
  final Set<TItem> _selectedItems = <TItem>{};
  GridCell<TItem>? _currentCell;
  TItem? _selectionAnchor;
  var _revealPending = false;
  var _focusFromPointer = false;
  late final FocusNode _bodyFocusNode;
  TItem? _editingItem;
  String? _editingFieldName;
  String? _editFocusFieldName;
  final Map<String, _EditDraft> _editDrafts = {};
  String? _editError;
  var _editSaving = false;
  var _editGeneration = 0;
  String? _pasteError;
  var _pasteInProgress = false;

  /// What this grid last put on the clipboard. It is TSV, so pasting it is
  /// never read as CSV.
  String? _copiedText;
  GridCell<TItem>? _tappedCell;
  Timer? _doubleTapTimer;
  ModalRoute<void>? _contextMenuRoute;
  var _lastDirtyEmitted = false;
  final Set<TItem> _pinnedTop = <TItem>{};
  final Set<TItem> _pinnedBottom = <TItem>{};
  final Set<TItem> _unpinned = <TItem>{};
  GridDensity density = GridDensity.standard;
  String _searchQuery = '';

  /// The saved state's filters that no column holds.
  List<FilterCriteria<dynamic>> _savedFilters = const [];

  /// The column filter the search took the place of.
  FilterCriteria<dynamic>? _filterUnderSearch;
  Timer? _searchDebounce;
  final Set<String> _collapsedGroups = <String>{};

  String groupCollapseKey(GroupResult group, {String path = ''}) =>
      '$path\u0001${group.fieldName}\u0001${group.value ?? ''}';

  bool isGroupCollapsed(GroupResult group, {String path = ''}) =>
      _collapsedGroups.contains(groupCollapseKey(group, path: path));

  void toggleGroupCollapsed(GroupResult group, {String path = ''}) {
    final key = groupCollapseKey(group, path: path);
    setState(() {
      if (!_collapsedGroups.add(key)) {
        _collapsedGroups.remove(key);
      }
    });
  }

  /// What the parent declared on each column object, read before the grid
  /// writes to it.
  final _declaredBy = Expando<_ColumnChoices<TItem>>();

  /// The column object in use for each field.
  final _inUse = <String, _ColumnChoices<TItem>>{};

  /// The column menu, resizing and filtering write to the column objects. A
  /// parent that passes other ones keeps those choices, except for a value the
  /// parent itself changed.
  void _carryColumnChoices() {
    var parentSorted = false;
    for (final column in widget.columns) {
      final previous = _inUse[column.fieldName];
      if (identical(previous?.column, column)) continue;
      final declared = _declaredBy[column] ??= _ColumnChoices<TItem>(column);
      _inUse[column.fieldName] = declared;
      if (previous == null ||
          previous.column.runtimeType != column.runtimeType) {
        continue;
      }
      previous.carryTo(declared);
      parentSorted |=
          declared.sortDirection != previous.sortDirection &&
          declared.sortDirection != OrderDirections.notSet;
    }
    // One sort at a time: a sort the parent sets replaces the user's.
    if (parentSorted && widget.sortable == SortableOptions.single) {
      for (final column in widget.columns) {
        column.sortDirection = _inUse[column.fieldName]!.sortDirection;
      }
    }
  }

  /// Columns shown at the current breakpoint, in display order.
  List<GridColumn<TItem, dynamic>> get layoutColumns {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return [
      for (final column in _visibleColumns(widget.columns))
        if (gridColumnSegments(column, screenWidth) > 0) column,
    ];
  }

  /// The [columns] not hidden, in display order: frozen ones first.
  List<GridColumn<TItem, dynamic>> _visibleColumns(
    List<GridColumn<TItem, dynamic>> columns,
  ) {
    final byName = {for (final c in columns) c.fieldName: c};
    final ordered = <GridColumn<TItem, dynamic>>[
      for (final name in _columnOrder)
        if (byName[name] case final column? when column.visible) column,
    ];
    return [
      ...ordered.where((c) => c.frozen),
      ...ordered.where((c) => !c.frozen),
    ];
  }

  void setColumnFrozen(String fieldName, bool frozen) {
    for (final column in widget.columns) {
      if (column.fieldName == fieldName) {
        column.frozen = frozen;
        break;
      }
    }
    setState(() {});
    _notifyState();
  }

  void setColumnSort<TValue>(
    GridColumn<TItem, TValue> column,
    OrderDirections direction,
  ) {
    if (widget.sortable == SortableOptions.none) return;
    // The caller can hold a column from before the parent rebuilt.
    final current =
        widget.columns
            .where((c) => c.fieldName == column.fieldName)
            .firstOrDefault() ??
        column;
    current.sortDirection = direction;
    _updateOrderByCriteria(current);
  }

  void autosizeColumn(String fieldName, {TextStyle? style}) {
    GridColumn<TItem, dynamic>? column;
    for (final candidate in widget.columns) {
      if (candidate.fieldName == fieldName) {
        column = candidate;
        break;
      }
    }
    if (column == null) return;
    _applyContentWidth(column, ResponsiveDataGridTheme.of(context));
    setState(() {});
    _notifyState();
  }

  void autoFitColumns() {
    _autoFitColumns(onlyFlagged: false);
  }

  void _autoFitColumns({required bool onlyFlagged}) {
    final theme = ResponsiveDataGridTheme.of(context);
    for (final column in layoutColumns) {
      if (onlyFlagged && !widget.autoSize && !column.autoSize) continue;
      _applyContentWidth(column, theme);
    }
    setState(() {});
    _notifyState();
  }

  void autoFitColumnsToGrid() {
    final viewport = _tableViewportWidth;
    final columns = layoutColumns;
    if (viewport == null || viewport <= 0 || columns.isEmpty) return;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final metrics = gridTableMetrics<TItem>(
      columns: columns,
      viewportWidth: viewport,
      reactiveSegments: widget.reactiveSegments,
      screenWidth: screenWidth,
      layoutMode: widget.layoutMode,
    );
    final current = gridColumnPixelWidths<TItem>(
      columns: columns,
      contentWidth: metrics.contentWidth,
      totalSegments: metrics.totalSegments,
      screenWidth: screenWidth,
      layoutMode: widget.layoutMode,
    );
    final fitted = fitWidthsToViewport(
      widths: current,
      minWidths: [for (final column in columns) column.minWidth],
      maxWidths: [for (final column in columns) column.maxWidth],
      viewport: viewport,
    );
    for (var i = 0; i < columns.length; i++) {
      columns[i].width = fitted[i];
    }
    setState(() {});
    _notifyState();
  }

  void _applyContentWidth(
    GridColumn<TItem, dynamic> column,
    ResponsiveDataGridTheme theme,
  ) {
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      textDirection: direction,
      maxLines: 1,
      textScaler: scaler,
    );
    var textWidth = 0.0;
    void measure(String text, TextStyle style) {
      painter.text = TextSpan(text: text, style: style);
      painter.layout();
      if (painter.width > textWidth) textWidth = painter.width;
    }

    final headerStyle = column.header.textStyle ?? theme.header.textStyle;
    measure(column.header.text ?? column.fieldName, headerStyle);
    for (final page in _dataCache.pageMap.values) {
      for (final item in page.items) {
        measure(
          column.getFormattedValue(item) ?? '',
          column.textStyle ?? theme.body.textStyle,
        );
      }
    }
    painter.dispose();
    final padding = theme.resolvePadding(
      column.header.padding ?? theme.header.cellPadding,
    );
    var chrome = padding.horizontal;
    if (!column.header.empty && column.header.showMenu) {
      chrome += theme.header.actionExtent;
    }
    if (column.header.showOrderBy && widget.sortable != SortableOptions.none) {
      chrome += theme.header.actionExtent;
    }
    column.width = clampColumnWidth(
      textWidth + chrome,
      column.minWidth,
      column.maxWidth,
    );
  }

  double? get _effectiveHeight {
    if (!widget.resizable) return widget.height;
    return clampGridHeight(
      _height ?? widget.height ?? 400,
      minHeight: widget.minHeight,
      maxHeight: widget.maxHeight,
    );
  }

  /// Minimum height of one page of rows plus header, groups, footers, pager,
  /// and padding. [ResponsiveDataGrid.minHeight] overrides the computed value.
  double get minimumHeight =>
      widget.minHeight ??
      _minContentHeight(context) +
          widget.paddingOf(ResponsiveDataGridTheme.of(context)).vertical;

  PagingMode _resolvePagingMode(BoxConstraints outer) {
    if (widget.pagingMode != PagingMode.auto) return widget.pagingMode;
    if (widget.sizing == GridSizing.fill ||
        widget.sizing == GridSizing.shrinkWrap) {
      return PagingMode.pager;
    }
    // Match BASE: auto keyed off the inner box after SizedBox(height).
    // An explicit or resizable host height is bounded even in a ListView.
    final hostHeight = widget.resizable
        ? (_height ?? widget.height ?? 400)
        : widget.height;
    final boundedParent = outer.hasBoundedHeight && outer.maxHeight.isFinite;
    return boundedParent || hostHeight != null
        ? PagingMode.infiniteScroll
        : PagingMode.pager;
  }

  ({
    double detailGutter,
    double viewportWidth,
    List<double> columnWidths,
    double contentWidth,
  })
  _tableWidths(double maxWidth) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final columns = layoutColumns;
    final body = ResponsiveDataGridTheme.of(context).body;
    final detailGutter =
        (widget.selectionMode == GridSelectionMode.multiple
            ? body.expandExtent
            : 0.0) +
        (widget.detailBuilder != null ? body.expandExtent : 0.0) +
        (canReorderRows ? body.dragHandleWidth : 0.0);
    final viewportWidth = math.max(0.0, maxWidth - detailGutter);
    final metrics = gridTableMetrics<TItem>(
      columns: columns,
      viewportWidth: viewportWidth,
      reactiveSegments: widget.reactiveSegments,
      screenWidth: screenWidth,
      layoutMode: widget.layoutMode,
    );
    final columnWidths = gridColumnPixelWidths<TItem>(
      columns: columns,
      contentWidth: metrics.contentWidth,
      totalSegments: metrics.totalSegments,
      screenWidth: screenWidth,
      layoutMode: widget.layoutMode,
    );
    final widthSum = columnWidths.fold<double>(0, (sum, width) => sum + width);
    return (
      detailGutter: detailGutter,
      viewportWidth: viewportWidth,
      columnWidths: columnWidths,
      // Fixed scrolls to the last column, not to what the segments would
      // have taken.
      contentWidth: widget.layoutMode == GridLayoutMode.responsive
          ? maxWidth
          : math.max(viewportWidth, widthSum) + detailGutter,
    );
  }

  /// Segment widths can add up to a hair more than the grid.
  bool _overflows(double contentWidth, double maxWidth) =>
      contentWidth > maxWidth + precisionErrorTolerance;

  /// Height of the tallest row-leading control, which a row with them cannot
  /// be shorter than; 0 when rows have none. Pinned rows have no drag handle.
  double leadingExtent(
    ResponsiveDataGridTheme theme, {
    bool draggable = true,
  }) => math.max(
    widget.selectionMode == GridSelectionMode.multiple ||
            widget.detailBuilder != null
        ? theme.body.expandExtent
        : 0,
    draggable && canReorderRows ? theme.body.dragHandleHeight : 0,
  );

  double _minContentHeight(BuildContext context) {
    final theme = ResponsiveDataGridTheme.of(context);
    final page = _dataCache.pageMap[pageNumber];
    final groupCount = page == null ? 0 : countGroupNodes(page.groups);
    final pagingMode = _activePagingMode;
    final rowCount = pagingMode == PagingMode.none
        ? (page?.items.length ?? _pageSize)
        : _pageSize;
    return gridMinHeightFromTheme(
          theme: theme,
          pageSize: rowCount,
          contentPadding: widget.contentPaddingOf(theme),
          rowSpacing: widget.rowSpacingOf(theme),
          leadingExtent: leadingExtent(theme),
          padding: EdgeInsets.zero,
          hasTitle: widget.title != null,
          hasToolbar: widget.toolbar != null && !widget.toolbar!.isEmpty,
          hasGroupChooser:
              widget.allowGrouping &&
              widget.groupPanel != GroupPanelDisplay.hidden,
          hasFilterRow: widget.filterable.usesRow,
          hasPager: pagingMode == PagingMode.pager,
          hasAggregatesFooter: _dataCache.aggregates.isNotEmpty,
          hasStackedHeaders:
              widget.headerGroups != null && widget.headerGroups!.isNotEmpty,
          resizable: widget.resizable,
          groupHeaderCount: groupCount,
          groupFooterCount: groupCount,
          separatorExtent: widget.separatorThicknessOf(theme),
        ) +
        _scrollbarRoom;
  }

  void setGridHeight(double height) {
    final next = clampGridHeight(
      height,
      minHeight: widget.minHeight,
      maxHeight: widget.maxHeight,
    );
    if (next == _height) return;
    setState(() => _height = next);
    _notifyState();
  }

  Widget _heightHost(Widget child) {
    return Align(alignment: Alignment.topCenter, heightFactor: 1, child: child);
  }

  Widget _maybeResizable(BuildContext context, Widget child) {
    if (!widget.resizable) return child;
    final gridTheme = ResponsiveDataGridTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(child: child),
        GestureDetector(
          key: const ValueKey('rdg-resize-handle'),
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: (details) {
            final current = _effectiveHeight ?? 400;
            final floor =
                widget.minHeight ??
                (widget.sizing == GridSizing.fill
                    ? _minContentHeight(context)
                    : null);
            final next = clampGridHeight(
              current + details.delta.dy,
              minHeight: floor,
              maxHeight: widget.maxHeight,
            );
            if (next == _height) return;
            setState(() => _height = next);
          },
          onVerticalDragEnd: (_) => _notifyState(),
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpDown,
            child: Semantics(
              label: GridLocalizations.of(context).resizeGrid,
              child: SizedBox(
                height: gridTheme.chrome.resizeHandleHeight,
                width: double.infinity,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: gridTheme.chrome.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: SizedBox(
                      width: gridTheme.chrome.resizeHandleBarWidth,
                      height: gridTheme.chrome.resizeHandleBarHeight,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Set<TItem> get currentExpandedItems => widget.expandedItems ?? _expandedItems;

  bool isRowExpanded(TItem item) => currentExpandedItems.contains(item);

  Set<TItem> get currentSelectedItems {
    final mode = widget.selectionMode;
    final items = widget.selectedItems ?? _selectedItems;
    if (mode == GridSelectionMode.multiple) return items;
    if (mode != GridSelectionMode.single) return <TItem>{};
    return items.length > 1 ? <TItem>{items.last} : items;
  }

  /// Trims the selection to what a new selection mode allows.
  void _applyModeChange(GridSelectionMode previous) {
    final mode = widget.selectionMode;
    if (previous == mode) return;
    if (mode == GridSelectionMode.none) _selectionAnchor = null;
    final next = Set<TItem>.of(_selectedItems);
    if (mode == GridSelectionMode.none || mode == GridSelectionMode.cell) {
      next.clear();
    } else if (mode == GridSelectionMode.single && next.length > 1) {
      final keep = next.last;
      next.retainWhere((item) => item == keep);
    }
    _keepOnly(next, mode == GridSelectionMode.none ? null : _currentCell);
  }

  /// Client-side rows removed from the items leave the selection and the
  /// cursor. A controlled selection is the host's to trim.
  void _dropRemovedRows(List<TItem> items) {
    if (_selectedItems.isEmpty &&
        _currentCell == null &&
        _selectionAnchor == null) {
      return;
    }
    final present = items.toSet();
    if (!present.contains(_selectionAnchor)) _selectionAnchor = null;
    final cell = _currentCell;
    _keepOnly(
      _selectedItems.where(present.contains).toSet(),
      cell != null && present.contains(cell.item) ? cell : null,
    );
  }

  /// The host hears after the build that this runs in or before.
  void _keepOnly(Set<TItem> selected, GridCell<TItem>? cell) {
    final selectionChanged =
        widget.selectedItems == null &&
        selected.length != _selectedItems.length;
    final cellCleared = cell == null && _currentCell != null;
    _currentCell = cell;
    if (selectionChanged) {
      _selectedItems
        ..clear()
        ..addAll(selected);
    }
    if (!selectionChanged && !cellCleared) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        if (selectionChanged) {
          widget.onSelectionChanged?.call(Set<TItem>.of(_selectedItems));
        }
        if (cellCleared) widget.onCurrentCellChanged?.call(null);
        widget.controller?._emit();
      })
      ..ensureVisualUpdate();
  }

  GridCell<TItem>? get currentCell =>
      widget.selectionMode == GridSelectionMode.none ? null : _currentCell;

  bool isRowSelected(TItem item) =>
      (widget.selectionMode == GridSelectionMode.single ||
          widget.selectionMode == GridSelectionMode.multiple) &&
      currentSelectedItems.contains(item);

  bool isCurrentCell(TItem item, String fieldName) =>
      widget.selectionMode != GridSelectionMode.none &&
      _currentCell != null &&
      _currentCell!.item == item &&
      _currentCell!.fieldName == fieldName;

  bool get _isPrimaryModifierPressed =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed;

  bool _isCopyableColumn(GridColumn<TItem, dynamic> column) =>
      column.copyable &&
      column is! WidgetColumn<TItem> &&
      column is! CommandColumn<TItem>;

  /// The row on screen that equals [item], so a copy never takes a row the
  /// grid no longer shows.
  TItem? _displayedRow(TItem item) =>
      displayedItems.where((row) => row == item).firstOrNull;

  String _formatCopyCell(GridColumn<TItem, dynamic> column, TItem item) {
    final raw = column.value(item);
    final formatted = column.getFormattedValue(item) ?? '';
    return _sanitizeTsvCell(formatted, isNumber: raw is num);
  }

  String? _copyCellText(GridColumn<TItem, dynamic> column, TItem item) {
    final row = _displayedRow(item);
    return row == null ? null : _formatCopyCell(column, row);
  }

  String? _copyRowText(TItem item) {
    final row = _displayedRow(item);
    final cols = layoutColumns.where(_isCopyableColumn).toList();
    if (row == null || cols.isEmpty) return null;
    return cols.map((col) => _formatCopyCell(col, row)).join('\t');
  }

  String? _copySelectionText() {
    final selected = currentSelectedItems;
    if (selected.isEmpty) return null;
    final cols = layoutColumns.where(_isCopyableColumn).toList();
    if (cols.isEmpty) return null;
    // Rows on screen first, then selected rows on other loaded pages. A
    // selected row the current source never loaded is not copied.
    final seen = <TItem>{};
    final rows = [
      for (final item in [...displayedItems, ..._dataCache.items])
        if (selected.contains(item) && seen.add(item)) item,
    ];
    if (rows.isEmpty) return null;
    return rows
        .map((row) => cols.map((col) => _formatCopyCell(col, row)).join('\t'))
        .join('\n');
  }

  String? _copyColumnText(GridColumn<TItem, dynamic> column) {
    if (!_isCopyableColumn(column)) return null;
    return displayedItems
        .map((item) => _formatCopyCell(column, item))
        .join('\n');
  }

  void _copyToClipboard(String? text) {
    // The rows under the loading scrim or the error are stale.
    if (text == null || isLoading || loadError != null) return;
    _copiedText = text;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
  }

  void _copyColumnValues(GridColumn<TItem, dynamic> column) {
    _copyToClipboard(_copyColumnText(column));
  }

  String? _copyCurrentCellText() {
    final cell = currentCell;
    if (cell == null) return null;
    final column = layoutColumns
        .where((c) => c.fieldName == cell.fieldName && _isCopyableColumn(c))
        .firstOrNull;
    return column == null ? null : _copyCellText(column, cell.item);
  }

  KeyEventResult _handleCopyShortcut() {
    final text =
        (widget.selectionMode == GridSelectionMode.cell
            ? null
            : _copySelectionText()) ??
        _copyCurrentCellText();
    if (text == null) return KeyEventResult.ignored;
    _copyToClipboard(text);
    return KeyEventResult.handled;
  }

  void _setPasteError(String? error) {
    if (_pasteError != error) setState(() => _pasteError = error);
  }

  KeyEventResult _handlePasteShortcut() {
    final cell = currentCell;
    if (isEditing || cell == null) return KeyEventResult.ignored;
    unawaited(_pasteAt(cell.item, cell.fieldName));
    return KeyEventResult.handled;
  }

  /// Pastes the clipboard's TSV over the displayed cells that start at
  /// [anchorItem] and [anchorFieldName].
  Future<void> _pasteAt(TItem anchorItem, String anchorFieldName) async {
    if (!hasEditableColumns ||
        isLoading ||
        loadError != null ||
        isEditing ||
        _pasteInProgress) {
      return;
    }
    _setPasteError(null);

    final loadId = _loadId;
    final editMode = widget.editMode;
    final rows = List<TItem>.of(displayedItems);
    final startRow = rows.indexOf(anchorItem);
    if (startRow < 0) return;

    var saved = false;
    _pasteInProgress = true;
    try {
      final ClipboardData? data;
      try {
        data = await Clipboard.getData(Clipboard.kTextPlain);
      } catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'responsive_data_grid',
            context: ErrorDescription('while reading the clipboard'),
          ),
        );
        // A browser that denies clipboard access ends up here.
        if (mounted) {
          _setPasteError(GridLocalizations.of(context).clipboardUnavailable);
        }
        return;
      }
      // The rows the user pasted over must still be the ones on screen.
      if (!mounted ||
          loadId != _loadId ||
          isLoading ||
          loadError != null ||
          isEditing ||
          widget.editMode != editMode ||
          !listEquals(rows, displayedItems)) {
        return;
      }
      // The columns a copy writes, so a copied row lands where it came from.
      final columns = [
        for (final column in layoutColumns)
          if (column.fieldName == anchorFieldName || _isCopyableColumn(column))
            column,
      ];
      final startCol = columns.indexWhere(
        (column) => column.fieldName == anchorFieldName,
      );
      if (startCol < 0) return;

      // Every value is read before any is saved, so a bad one saves nothing.
      final l10n = GridLocalizations.of(context);
      final text = data?.text ?? '';
      // Some platforms rewrite the line ends of what was copied. A masked
      // value may hold the CSV separator, so it is never split on one.
      final isTsv =
          text.replaceAll('\r\n', '\n') == _copiedText ||
          !_isCopyableColumn(columns[startCol]);
      final matrix = _parseDelimited(
        text,
        isTsv ? '\t' : _pasteSeparator(text),
      );
      // Each write carries the values it replaces, to spot a row that changed
      // under it.
      final writes = <(TItem, Map<String, dynamic>, Map<String, dynamic>)>[];
      for (var r = 0; r < matrix.length && startRow + r < rows.length; r++) {
        final row = rows[startRow + r];
        final changes = <String, dynamic>{};
        final originals = <String, dynamic>{};
        final cells = matrix[r];
        for (
          var c = 0;
          c < cells.length && startCol + c < columns.length;
          c++
        ) {
          final column = columns[startCol + c];
          // A cell pasted back onto itself keeps what its text does not show.
          if (!canEditCell(column, row) ||
              cells[c] == _formatCopyCell(column, row)) {
            continue;
          }
          final original = column.value(row);
          final parsed = _parseEditDraft(
            column,
            _EditDraft.text(original, _pastedText(column, cells[c])),
            l10n,
          );
          if (!parsed.ok) {
            // The paste spans columns, so the message names the one at fault.
            final name = column.header.text ?? column.fieldName;
            _setPasteError('$name: ${parsed.error}');
            return;
          }
          if (parsed.value != original) {
            changes[column.fieldName] = parsed.value;
            originals[column.fieldName] = original;
          }
        }
        if (changes.isEmpty) continue;
        if (editMode == GridEditMode.inline) {
          writes.add((row, changes, originals));
        } else {
          for (final change in changes.entries) {
            writes.add((row, {change.key: change.value}, originals));
          }
        }
      }

      for (var i = 0; i < writes.length; i++) {
        if (i > 0) {
          // The host's answer to the last save arrives with the next frame,
          // and may reload the grid.
          do {
            await WidgetsBinding.instance.endOfFrame;
          } while (mounted && isLoading);
          if (!mounted) return;
        }
        final (target, changes, originals) = writes[i];
        // The row as the source holds it now, which an earlier save may have
        // replaced.
        final row = (widget.items ?? _dataCache.items)
            .where((item) => item == target)
            .firstOrNull;
        if (row == null ||
            loadError != null ||
            widget.editMode != editMode ||
            !changes.keys.every((field) {
              final column = _findColumn(field);
              // Another source may hold an equal row with other values.
              return column != null &&
                  canEditCell(column, row) &&
                  column.value(row) == originals[field];
            })) {
          _setPasteError(l10n.editFailed);
          return;
        }
        final error = await _invokeCommit(row, changes, l10n);
        if (!mounted) return;
        if (error != null) {
          _setPasteError(error);
          return;
        }
        saved = true;
        // The host changed a row. The last save is reported below, with the
        // new totals.
        if (i < writes.length - 1) widget.controller?._emit();
      }
    } finally {
      _pasteInProgress = false;
      // Once for the whole paste, including one that a later cell stopped.
      if (saved && mounted) {
        _recomputeClientPages();
        widget.controller?._emit();
      }
    }
  }

  Offset? _cellAnchorPosition(GridCell<TItem> cell) {
    final body = _bodyFocusNode.context;
    if (body == null || !body.mounted) return null;
    Offset? found;
    void visit(Element element) {
      if (found != null) return;
      final nodeWidget = element.widget;
      if (nodeWidget is DataGridFieldWidget<TItem, dynamic> &&
          nodeWidget.item == cell.item &&
          nodeWidget.definition.fieldName == cell.fieldName) {
        final box = element.renderObject as RenderBox?;
        if (box != null && box.hasSize && box.attached) {
          found = box.localToGlobal(Offset(0, box.size.height));
        }
        return;
      }
      element.visitChildren(visit);
    }

    body.visitChildElements(visit);
    if (found != null) return found;
    final box = body.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.attached) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return null;
  }

  KeyEventResult _openCurrentCellContextMenu() {
    if (!widget.allowContextMenu) return KeyEventResult.ignored;
    final items = displayedItems;
    final columns = layoutColumns;
    if (items.isEmpty || columns.isEmpty) return KeyEventResult.ignored;
    var cell = _currentCell;
    if (cell == null ||
        !items.contains(cell.item) ||
        !columns.any((c) => c.fieldName == cell!.fieldName)) {
      cell = GridCell<TItem>(items.first, columns.first.fieldName);
      _setCurrentCell(cell);
    }
    final column = columns.firstWhere((c) => c.fieldName == cell!.fieldName);
    _showCellContextMenu(
      _bodyFocusNode.context ?? context,
      cell.item,
      column,
      globalPosition: _cellAnchorPosition(cell),
    );
    return KeyEventResult.handled;
  }

  void _showCellContextMenu(
    BuildContext cellContext,
    TItem item,
    GridColumn<TItem, dynamic> column, {
    Offset? globalPosition,
  }) {
    if (!widget.allowContextMenu || isLoading || loadError != null) return;
    final mode = widget.selectionMode;
    if (mode == GridSelectionMode.single ||
        (mode == GridSelectionMode.multiple &&
            !currentSelectedItems.contains(item))) {
      _selectionAnchor = item;
      _applySelection(<TItem>{item});
    }
    if (mode != GridSelectionMode.none) {
      _setCurrentCell(GridCell<TItem>(item, column.fieldName));
    }

    final l10n = GridLocalizations.of(cellContext);
    final icons = ResponsiveDataGridTheme.of(cellContext).menu.icons;
    final hasCopyableColumn = layoutColumns.any(_isCopyableColumn);
    final keepsFocus = <GridContextMenuItem>{};
    final defaultItems = <GridContextMenuItem>[];

    if (_isCopyableColumn(column)) {
      final copyCell = GridContextMenuItem(
        label: l10n.copyCell,
        icon: icons.copy,
        onPressed: () => _copyToClipboard(_copyCellText(column, item)),
      );
      keepsFocus.add(copyCell);
      defaultItems.add(copyCell);
    }
    if (hasCopyableColumn) {
      final copyRow = GridContextMenuItem(
        label: l10n.copyRow,
        icon: icons.copyRow,
        onPressed: () => _copyToClipboard(_copyRowText(item)),
      );
      keepsFocus.add(copyRow);
      defaultItems.add(copyRow);
    }
    if (mode != GridSelectionMode.none &&
        currentSelectedItems.isNotEmpty &&
        hasCopyableColumn) {
      final copySelection = GridContextMenuItem(
        label: l10n.copySelection,
        icon: icons.copySelection,
        onPressed: () => _copyToClipboard(_copySelectionText()),
      );
      keepsFocus.add(copySelection);
      defaultItems.add(copySelection);
    }
    // A copied row starts at its first column, which may be read-only.
    if (hasEditableColumns &&
        (_isCopyableColumn(column) || canEditCell(column, item)) &&
        !isEditing) {
      final pasteItem = GridContextMenuItem(
        label: l10n.paste,
        icon: icons.paste,
        onPressed: () => unawaited(_pasteAt(item, column.fieldName)),
      );
      keepsFocus.add(pasteItem);
      defaultItems.add(pasteItem);
    }
    final canEdit =
        widget.editMode != GridEditMode.none &&
        column is! WidgetColumn<TItem> &&
        column is! CommandColumn<TItem> &&
        (widget.editMode == GridEditMode.inline
            ? hasEditableColumns
            : canEditCell(column, item)) &&
        !isEditingField(item, column.fieldName);
    if (canEdit) {
      defaultItems.add(
        GridContextMenuItem(
          label: l10n.edit,
          icon: icons.edit,
          onPressed: () => handleCellEditTrigger(item, column.fieldName),
        ),
      );
    }

    final menuItems =
        widget.contextMenuBuilder?.call(
          cellContext,
          item,
          column,
          defaultItems,
        ) ??
        defaultItems;
    if (menuItems.isEmpty) return;

    final previousRoute = _contextMenuRoute;
    if (previousRoute != null && previousRoute.isActive) {
      previousRoute.navigator?.removeRoute(previousRoute);
    }

    final theme = Theme.of(cellContext);
    final gridMenuTheme = ResponsiveDataGridTheme.of(cellContext).menu;
    final direction = Directionality.of(cellContext);
    final barrierLabel = MaterialLocalizations.of(
      cellContext,
    ).modalBarrierDismissLabel;
    final screen = MediaQuery.sizeOf(cellContext);
    // The menu was opened on a cell, so dismissing it, copying or pasting
    // leaves the keyboard on that cell. Other actions take focus where they
    // need it.
    var shouldRestoreFocus = true;
    final navigator = Navigator.of(cellContext, rootNavigator: true);

    void selectItem(BuildContext menuContext, GridContextMenuItem selected) {
      shouldRestoreFocus = shouldRestoreFocus && keepsFocus.contains(selected);
      Navigator.of(menuContext).pop();
      selected.onPressed?.call();
    }

    void finish() {
      _contextMenuRoute = null;
      if (mounted &&
          shouldRestoreFocus &&
          !isEditing &&
          widget.selectionMode != GridSelectionMode.none) {
        _bodyFocusNode.requestFocus();
      }
    }

    if (screen.width < widget.menuSheetBreakpoint) {
      _showGridBottomSheet(
        context: cellContext,
        theme: theme,
        direction: direction,
        onRoute: (route) => _contextMenuRoute = route,
        builder: (sheetContext, maxHeight) {
          if (!mounted) return const SizedBox.shrink();
          return _GridContextMenu(
            items: menuItems,
            semanticLabel: l10n.contextMenu,
            maxHeight: maxHeight,
            onClose: () => Navigator.of(sheetContext).pop(),
            onSelect: (selected) => selectItem(sheetContext, selected),
          );
        },
      ).whenComplete(finish);
      return;
    }

    // A screen reader's long-press has no pointer: it reports the origin.
    var anchor = globalPosition;
    if (anchor == null || anchor == Offset.zero) {
      final box = cellContext.findRenderObject()! as RenderBox;
      anchor = box.localToGlobal(Offset(0, box.size.height));
    }
    final route = _GridContextMenuRoute(
      anchor: anchor,
      theme: theme,
      direction: direction,
      barrierLabel: barrierLabel,
      menuBuilder: (menuContext) => _GridContextMenu(
        items: menuItems,
        semanticLabel: l10n.contextMenu,
        width: math.min(gridMenuTheme.width, math.max(0.0, screen.width - 16)),
        onClose: () => Navigator.of(menuContext).pop(),
        onSelect: (selected) => selectItem(menuContext, selected),
      ),
    );
    _contextMenuRoute = route;
    navigator.push(route).whenComplete(finish);
  }

  ({List<TItem> top, List<TItem> rest, List<TItem> bottom}) partitionPageRows(
    List<TItem> items,
  ) {
    final top = <TItem>[];
    final bottom = <TItem>[];
    final rest = <TItem>[];
    final seen = <TItem>{};
    void take(List<TItem> bucket, TItem item) {
      if (seen.add(item)) bucket.add(item);
    }

    final pinEnabled = _activePagingMode != PagingMode.infiniteScroll;
    if (pinEnabled) {
      for (final item in _pinnedTop) {
        take(top, item);
      }
      for (final item in items) {
        switch (pinOf(item)) {
          case GridRowPin.top:
            take(top, item);
          case GridRowPin.bottom:
            take(bottom, item);
          case GridRowPin.none:
            take(rest, item);
        }
      }
      for (final item in _pinnedBottom) {
        take(bottom, item);
      }
    } else {
      rest.addAll(items);
    }
    return (top: top, rest: rest, bottom: bottom);
  }

  void _collectVisibleGroupItems(
    List<GroupResult> groups,
    List<TItem> items,
    List<TItem> out, {
    String path = '',
  }) {
    for (final group in groups) {
      if (isGroupCollapsed(group, path: path)) continue;
      final col = widget.columns.firstWhere(
        (c) => c.fieldName == group.fieldName,
      );
      final groupItems = items
          .where((e) => gridMatchesGroupValue(col.value(e), group.value))
          .toList();
      final nextPath = groupCollapseKey(group, path: path);
      if (group.subGroups.isEmpty) {
        out.addAll(groupItems);
      } else {
        _collectVisibleGroupItems(
          group.subGroups,
          groupItems,
          out,
          path: nextPath,
        );
      }
    }
  }

  List<TItem> get displayedItems {
    if (_activePagingMode == PagingMode.infiniteScroll) {
      final result = <TItem>[];
      final keys = _dataCache.pageMap.keys.toList()..sort();
      for (final key in keys) {
        final page = _dataCache.pageMap[key]!;
        if (page.groups.isNotEmpty) {
          _collectVisibleGroupItems(page.groups, page.items, result);
        } else {
          result.addAll(page.items);
        }
      }
      return result;
    }
    final page = _dataCache.pageMap[pageNumber];
    if (page == null) return const [];
    if (page.groups.isNotEmpty) {
      final result = <TItem>[];
      _collectVisibleGroupItems(page.groups, page.items, result);
      return result;
    }
    final parts = partitionPageRows(page.items);
    return [...parts.top, ...parts.rest, ...parts.bottom];
  }

  List<TItem> get loadedItems {
    if (_activePagingMode == PagingMode.infiniteScroll) {
      final result = <TItem>[];
      final keys = _dataCache.pageMap.keys.toList()..sort();
      for (final key in keys) {
        result.addAll(_dataCache.pageMap[key]!.items);
      }
      return result;
    }
    final page = _dataCache.pageMap[pageNumber];
    if (page == null) return const [];
    if (page.groups.isNotEmpty) return page.items;
    final parts = partitionPageRows(page.items);
    return [...parts.top, ...parts.rest, ...parts.bottom];
  }

  GridViewData<TItem> get viewData {
    // Cached pages left by a failed load stay hidden while it is retried.
    final failed = loadError != null || _pagesStale;
    final columns = _visibleColumns(widget.columns);
    final shown = {for (final column in columns) column.fieldName};
    return GridViewData<TItem>(
      items: List.unmodifiable(failed ? const [] : loadedItems),
      selectedItems: Set.unmodifiable(failed ? const {} : currentSelectedItems),
      currentCell: failed ? null : currentCell,
      columns: List.unmodifiable(columns),
      groupColumns: List.unmodifiable([
        for (final group in criteria.groupBy ?? const <GroupCriteria>[])
          ?_findColumn(group.fieldName),
      ]),
      aggregates: List.unmodifiable([
        if (!failed)
          for (final total in _dataCache.aggregates)
            if (shown.contains(total.fieldName)) total,
      ]),
      totalCount: failed ? 0 : _dataCache.totalCount,
    );
  }

  bool? get headerCheckboxValue {
    final loaded = loadedItems;
    if (loaded.isEmpty) return false;
    final selected = currentSelectedItems;
    var count = 0;
    for (final item in loaded) {
      if (selected.contains(item)) count++;
    }
    if (count == 0) return false;
    if (count == loaded.length) return true;
    return null;
  }

  void _applySelection(Set<TItem> next) {
    final mode = widget.selectionMode;
    if (mode != GridSelectionMode.single &&
        mode != GridSelectionMode.multiple) {
      return;
    }
    final normalized = mode == GridSelectionMode.single && next.length > 1
        ? <TItem>{next.last}
        : Set<TItem>.of(next);
    if (setEquals(currentSelectedItems, normalized)) return;
    if (widget.selectedItems == null) {
      setState(() {
        _selectedItems
          ..clear()
          ..addAll(normalized);
      });
    }
    widget.onSelectionChanged?.call(normalized);
    widget.controller?._emit();
  }

  void _setCurrentCell(GridCell<TItem> cell) {
    if (widget.selectionMode == GridSelectionMode.none) return;
    if (_currentCell == cell) return;
    setState(() {
      _currentCell = cell;
    });
    widget.onCurrentCellChanged?.call(cell);
    widget.controller?._emit();
  }

  void selectItems(Set<TItem> items) {
    final mode = widget.selectionMode;
    if (mode != GridSelectionMode.single &&
        mode != GridSelectionMode.multiple) {
      return;
    }
    final normalized = mode == GridSelectionMode.single && items.length > 1
        ? <TItem>{items.last}
        : Set<TItem>.of(items);
    _selectionAnchor = normalized.isEmpty ? null : normalized.last;
    _applySelection(normalized);
  }

  void clearSelection() {
    final mode = widget.selectionMode;
    if (mode == GridSelectionMode.none) return;
    _selectionAnchor = null;
    if (mode == GridSelectionMode.cell) {
      if (_currentCell == null) return;
      setState(() {
        _currentCell = null;
      });
      widget.onCurrentCellChanged?.call(null);
      widget.controller?._emit();
      return;
    }
    _applySelection(<TItem>{});
  }

  void toggleSelectAllLoaded() {
    if (widget.selectionMode != GridSelectionMode.multiple) return;
    final loaded = loadedItems;
    if (loaded.isEmpty) return;
    final next = Set<TItem>.of(currentSelectedItems);
    final allSelected = loaded.every(next.contains);
    if (allSelected) {
      next.removeAll(loaded);
      _selectionAnchor = null;
    } else {
      next.addAll(loaded);
      _selectionAnchor = loaded.last;
    }
    _applySelection(next);
  }

  void _toggleItemSelection(TItem item) {
    final next = Set<TItem>.of(currentSelectedItems);
    if (!next.add(item)) {
      next.remove(item);
    }
    _selectionAnchor = item;
    _applySelection(next);
  }

  void _selectRangeTo(TItem item) {
    final items = displayedItems;
    final anchor = _selectionAnchor;
    final anchorIndex = anchor == null ? -1 : items.indexOf(anchor);
    final targetIndex = items.indexOf(item);
    if (anchorIndex < 0 || targetIndex < 0) {
      _selectionAnchor = item;
      _applySelection(<TItem>{item});
      return;
    }
    final start = math.min(anchorIndex, targetIndex);
    final end = math.max(anchorIndex, targetIndex);
    _applySelection({for (var i = start; i <= end; i++) items[i]});
  }

  /// A click focuses the body without moving it under the pointer.
  void _focusBodyFromPointer() {
    if (_bodyFocusNode.hasPrimaryFocus) return;
    _focusFromPointer = true;
    _bodyFocusNode.requestFocus();
    // The tap handler may focus something else, and the body never hears.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _focusFromPointer = false)
      ..ensureVisualUpdate();
  }

  void handleRowCheckboxToggle(TItem item) {
    if (widget.selectionMode != GridSelectionMode.multiple) return;
    _focusBodyFromPointer();
    if (HardwareKeyboard.instance.isShiftPressed) {
      _selectRangeTo(item);
    } else {
      _toggleItemSelection(item);
    }
    final columns = layoutColumns;
    if (columns.isNotEmpty) {
      final field =
          _currentCell != null &&
              columns.any((c) => c.fieldName == _currentCell!.fieldName)
          ? _currentCell!.fieldName
          : columns.first.fieldName;
      _setCurrentCell(GridCell<TItem>(item, field));
    }
  }

  void handleCellTap(TItem item, String fieldName) {
    final mode = widget.selectionMode;
    if (mode == GridSelectionMode.none) {
      if (!isEditingRow(item)) widget.itemTapped?.call(item);
      return;
    }
    _focusBodyFromPointer();
    if (mode == GridSelectionMode.single) {
      _selectionAnchor = item;
      _applySelection(<TItem>{item});
    } else if (mode == GridSelectionMode.multiple) {
      if (HardwareKeyboard.instance.isShiftPressed) {
        _selectRangeTo(item);
      } else if (_isPrimaryModifierPressed) {
        _toggleItemSelection(item);
      } else {
        _selectionAnchor = item;
        _applySelection(<TItem>{item});
      }
    }
    _setCurrentCell(GridCell<TItem>(item, fieldName));
    // A ctrl or shift click selects; it does not open the row.
    if (mode == GridSelectionMode.multiple &&
        (_isPrimaryModifierPressed ||
            HardwareKeyboard.instance.isShiftPressed)) {
      return;
    }
    // A row being edited does not open.
    if (!isEditingRow(item)) widget.itemTapped?.call(item);
  }

  /// A press on a cell. A mouse click starts an in-cell edit at once, as in
  /// Kendo. Otherwise the first press acts at once, so that Shift and Ctrl
  /// are read while they are held; a second one in time starts an edit.
  void handleCellPress(
    TItem item,
    String fieldName, {
    required bool canEdit,
    required bool click,
  }) {
    final cell = GridCell<TItem>(item, fieldName);
    final plain =
        !_isPrimaryModifierPressed && !HardwareKeyboard.instance.isShiftPressed;
    final clickEdits =
        click && canEdit && plain && widget.editMode == GridEditMode.inCell;
    final second = _tappedCell == cell && plain;
    _doubleTapTimer?.cancel();
    _tappedCell = null;
    // A click selects as any plain click does.
    if (clickEdits &&
        (widget.selectionMode == GridSelectionMode.single ||
            widget.selectionMode == GridSelectionMode.multiple)) {
      _selectionAnchor = item;
      _applySelection(<TItem>{item});
    }
    if (clickEdits || second) {
      handleCellEditTrigger(item, fieldName);
      return;
    }
    if (canEdit) {
      _tappedCell = cell;
      _doubleTapTimer = Timer(kDoubleTapTimeout, () => _tappedCell = null);
    }
    handleCellTap(item, fieldName);
  }

  static final _gridKeys = {
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.f2,
  };

  /// Shows where the keyboard is when the body takes focus.
  void _onBodyFocusChange(bool focused) {
    if (!focused || !_bodyFocusNode.hasPrimaryFocus) return;
    if (_focusFromPointer) {
      _focusFromPointer = false;
      return;
    }
    final items = displayedItems;
    final columns = layoutColumns;
    if (items.isEmpty || columns.isEmpty) return;
    var cell = _currentCell;
    if (cell == null || !items.contains(cell.item)) {
      cell = GridCell<TItem>(items.first, columns.first.fieldName);
      _setCurrentCell(cell);
    }
    final fieldName = cell.fieldName;
    _scrollHorizontallyToColumn(
      columns.indexWhere((c) => c.fieldName == fieldName),
    );
    _revealCurrentRow(items.indexOf(cell.item), items.length);
  }

  /// The outermost scrollable vertical list inside the body. Pinned rows and
  /// the lists inside groups are never it.
  ScrollPosition? _bodyPosition() {
    ScrollPosition? found;
    void visit(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is ScrollableState) {
        final position = (element.state as ScrollableState).position;
        if (position.axis == Axis.vertical &&
            position.hasContentDimensions &&
            position.maxScrollExtent > 0) {
          found = position;
          return;
        }
      }
      element.visitChildren(visit);
    }

    final body = _bodyFocusNode.context;
    // A refresh can take the body down before the reveal runs.
    if (body != null && body.mounted) body.visitChildElements(visit);
    return found;
  }

  KeyEventResult _handleBodyKeyEvent(FocusNode node, KeyEvent event) {
    if (widget.selectionMode == GridSelectionMode.none) {
      return KeyEventResult.ignored;
    }
    if (!node.hasPrimaryFocus) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    // Modified arrows belong to the platform, such as back in a browser.
    final modified =
        _isPrimaryModifierPressed ||
        HardwareKeyboard.instance.isAltPressed ||
        HardwareKeyboard.instance.isShiftPressed;
    if (modified &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight)) {
      return KeyEventResult.ignored;
    }
    // The rows under the loading scrim or the error are stale. The grid's
    // keys are still taken, or they would move focus off the body.
    final isCopy =
        key == LogicalKeyboardKey.keyC &&
        _isPrimaryModifierPressed &&
        !HardwareKeyboard.instance.isAltPressed &&
        !HardwareKeyboard.instance.isShiftPressed;
    final isPaste =
        hasEditableColumns &&
        key == LogicalKeyboardKey.keyV &&
        _isPrimaryModifierPressed &&
        !HardwareKeyboard.instance.isAltPressed &&
        !HardwareKeyboard.instance.isShiftPressed;
    final isContextMenuKey =
        widget.allowContextMenu &&
        (key == LogicalKeyboardKey.contextMenu ||
            (key == LogicalKeyboardKey.f10 &&
                HardwareKeyboard.instance.isShiftPressed));
    if (isLoading || loadError != null) {
      final selectsAll =
          key == LogicalKeyboardKey.keyA &&
          _isPrimaryModifierPressed &&
          widget.selectionMode == GridSelectionMode.multiple;
      return selectsAll ||
              isCopy ||
              isPaste ||
              isContextMenuKey ||
              _gridKeys.contains(key)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }

    if (isCopy) {
      return _handleCopyShortcut();
    }

    if (isPaste) {
      if (event is KeyRepeatEvent) return KeyEventResult.handled;
      return _handlePasteShortcut();
    }

    if (key == LogicalKeyboardKey.escape && _pasteError != null) {
      _setPasteError(null);
      return KeyEventResult.handled;
    }

    if (isContextMenuKey) {
      return _openCurrentCellContextMenu();
    }

    if (key == LogicalKeyboardKey.keyA && _isPrimaryModifierPressed) {
      if (widget.selectionMode != GridSelectionMode.multiple) {
        return KeyEventResult.ignored;
      }
      final loaded = loadedItems;
      if (loaded.isNotEmpty) {
        _selectionAnchor = loaded.last;
        _applySelection({...currentSelectedItems, ...loaded});
      }
      return KeyEventResult.handled;
    }

    final items = displayedItems;
    final columns = layoutColumns;
    if (items.isEmpty || columns.isEmpty) return KeyEventResult.ignored;

    final current = _currentCell;
    var rowIndex = current == null ? -1 : items.indexOf(current.item);
    var colIndex = current == null
        ? -1
        : columns.indexWhere((c) => c.fieldName == current.fieldName);

    void moveTo(int nextRow, int nextCol) {
      final clampedRow = nextRow.clamp(0, items.length - 1);
      final clampedCol = nextCol.clamp(0, columns.length - 1);
      final item = items[clampedRow];
      final fieldName = columns[clampedCol].fieldName;
      _setCurrentCell(GridCell<TItem>(item, fieldName));
      _scrollHorizontallyToColumn(clampedCol);
      _revealCurrentRow(clampedRow, items.length);
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      moveTo(rowIndex < 0 ? 0 : rowIndex + 1, colIndex < 0 ? 0 : colIndex);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      moveTo(rowIndex < 0 ? 0 : rowIndex - 1, colIndex < 0 ? 0 : colIndex);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowLeft) {
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final delta = key == LogicalKeyboardKey.arrowRight
          ? (isRtl ? -1 : 1)
          : (isRtl ? 1 : -1);
      moveTo(rowIndex < 0 ? 0 : rowIndex, colIndex < 0 ? 0 : colIndex + delta);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (rowIndex < 0 || colIndex < 0) {
        moveTo(0, 0);
        rowIndex = 0;
        colIndex = 0;
      }
      final item = items[rowIndex];
      if (widget.selectionMode == GridSelectionMode.single) {
        _selectionAnchor = item;
        _applySelection(<TItem>{item});
      } else if (widget.selectionMode == GridSelectionMode.multiple) {
        _toggleItemSelection(item);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.f2) {
      if (widget.editMode == GridEditMode.none || rowIndex < 0) {
        return KeyEventResult.ignored;
      }
      final col = colIndex >= 0 ? columns[colIndex] : null;
      if (col != null && canEditCell(col, items[rowIndex])) {
        startEdit(items[rowIndex], fieldName: col.fieldName);
        return KeyEventResult.handled;
      }
      if (widget.editMode == GridEditMode.inline && hasEditableColumns) {
        startEdit(items[rowIndex]);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (rowIndex < 0) return KeyEventResult.ignored;
      final item = items[rowIndex];
      final col = colIndex >= 0 ? columns[colIndex] : null;
      if (widget.editMode != GridEditMode.none &&
          ((col != null && canEditCell(col, item)) ||
              (widget.editMode == GridEditMode.inline && hasEditableColumns))) {
        startEdit(item, fieldName: col?.fieldName);
        return KeyEventResult.handled;
      }
      if (canExpandRow(item)) {
        toggleRowExpanded(item);
      } else {
        widget.itemTapped?.call(item);
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  bool get isEditing =>
      _editingItem != null && widget.editMode != GridEditMode.none;

  TItem? get editingItem => isEditing ? _editingItem : null;

  String? get editingFieldName => isEditing ? _editingFieldName : null;

  bool get hasEditableColumns => layoutColumns.any(canEditColumn);

  bool canEditColumn(GridColumn<TItem, dynamic> column) {
    if (!column.canEdit) return false;
    return switch (widget.editMode) {
      GridEditMode.inCell => widget.onCellCommit != null,
      GridEditMode.inline => widget.onRowEdit != null,
      GridEditMode.none => false,
    };
  }

  /// The editors are single line, which would strip the newlines out of a
  /// multi-line value, so such a cell stays read-only.
  bool canEditCell(GridColumn<TItem, dynamic> column, TItem item) {
    if (!canEditColumn(column)) return false;
    final value = column.value(item);
    return value is! String || !value.contains('\n');
  }

  bool isEditingRow(TItem item) =>
      isEditing &&
      widget.editMode == GridEditMode.inline &&
      _editingItem == item;

  bool isEditingField(TItem item, String fieldName) {
    if (!isEditing || _editingItem != item) return false;
    return switch (widget.editMode) {
      GridEditMode.inCell => _editingFieldName == fieldName,
      GridEditMode.inline => _editDrafts.containsKey(fieldName),
      GridEditMode.none => false,
    };
  }

  bool get hasUncommittedChanges {
    if (!isEditing) return false;
    return _editDrafts.keys.any(_isDirty);
  }

  GridColumn<TItem, dynamic>? _findColumn(String fieldName) {
    for (final column in widget.columns) {
      if (column.fieldName == fieldName) return column;
    }
    return null;
  }

  _EditDraft _createEditDraft(GridColumn<TItem, dynamic> column, TItem item) {
    final original = column.value(item);
    if (_isTextEditedColumn(column)) {
      return _EditDraft.text(
        original,
        _formatEditInitialText(column, original),
      );
    }
    return _EditDraft.value(original, original);
  }

  void handleCellEditTrigger(TItem item, String fieldName) {
    if (widget.editMode == GridEditMode.none) return;
    // The two taps never reach onTap, so select the row here, leaving a
    // multiple selection that already holds it alone.
    final mode = widget.selectionMode;
    if (mode == GridSelectionMode.single ||
        (mode == GridSelectionMode.multiple &&
            !currentSelectedItems.contains(item))) {
      _selectionAnchor = item;
      _applySelection(<TItem>{item});
    }
    _setCurrentCell(GridCell<TItem>(item, fieldName));
    startEdit(item, fieldName: fieldName);
  }

  void startEdit(TItem item, {String? fieldName}) {
    final mode = widget.editMode;
    if (mode == GridEditMode.none || isLoading || loadError != null) return;
    if (_editSaving || _pasteInProgress) return;
    final items = displayedItems;
    final rowIndex = items.indexOf(item);
    if (rowIndex < 0) return;
    // Edit the row on screen, not an equal instance the caller still holds.
    final row = items[rowIndex];
    final columns = layoutColumns;
    final editableCols = [
      for (final column in columns)
        if (canEditCell(column, row)) column,
    ];
    if (editableCols.isEmpty) return;

    if (isEditing) {
      final sameTarget =
          _editingItem == item &&
          (mode == GridEditMode.inline ||
              fieldName == null ||
              _editingFieldName == fieldName);
      if (sameTarget) return;
      // Save what was typed first; a rejected save keeps the editor where
      // it is, with its message.
      if (hasUncommittedChanges) {
        unawaited(
          _commitEdit(restoreFocus: false).then((saved) {
            if (saved && mounted) startEdit(item, fieldName: fieldName);
          }),
        );
        return;
      }
    }

    if (mode == GridEditMode.inCell) {
      GridColumn<TItem, dynamic>? target;
      if (fieldName != null) {
        for (final column in editableCols) {
          if (column.fieldName == fieldName) {
            target = column;
            break;
          }
        }
      } else {
        target = editableCols.first;
      }
      if (target == null) return;
      _editGeneration++;
      _editingItem = row;
      _editingFieldName = target.fieldName;
      _editFocusFieldName = target.fieldName;
      _editError = null;
      _editSaving = false;
      _lastDirtyEmitted = false;
      _editDrafts
        ..clear()
        ..[target.fieldName] = _createEditDraft(target, row);
      if (widget.selectionMode != GridSelectionMode.none) {
        _setCurrentCell(GridCell<TItem>(row, target.fieldName));
      }
      final colIndex = columns.indexOf(target);
      _scrollHorizontallyToColumn(colIndex);
      _revealCurrentRow(rowIndex, items.length);
    } else {
      final focusCol =
          fieldName != null && editableCols.any((c) => c.fieldName == fieldName)
          ? fieldName
          : editableCols.first.fieldName;
      _editGeneration++;
      _editingItem = row;
      _editingFieldName = null;
      _editFocusFieldName = focusCol;
      _editError = null;
      _editSaving = false;
      _lastDirtyEmitted = false;
      _editDrafts.clear();
      for (final column in editableCols) {
        _editDrafts[column.fieldName] = _createEditDraft(column, row);
      }
      final focusIndex = columns.indexWhere((c) => c.fieldName == focusCol);
      if (focusIndex >= 0) {
        _scrollHorizontallyToColumn(focusIndex);
      }
      _revealCurrentRow(rowIndex, items.length);
    }
    _pasteError = null;
    setState(() {});
    widget.controller?._emit();
  }

  void _updateEditText(String fieldName, String text) {
    final draft = _editDrafts[fieldName];
    if (draft == null) return;
    draft.text = text;
    _onEditDraftChanged(rebuildAlways: false);
  }

  void _updateEditValue(String fieldName, dynamic value) {
    final draft = _editDrafts[fieldName];
    if (draft == null) return;
    draft.value = value;
    _onEditDraftChanged(rebuildAlways: true);
  }

  void _onEditDraftChanged({required bool rebuildAlways}) {
    final clearedError = _editError != null;
    if (clearedError) _editError = null;
    final dirty = hasUncommittedChanges;
    final dirtyChanged = dirty != _lastDirtyEmitted;
    if (dirtyChanged) _lastDirtyEmitted = dirty;
    if (rebuildAlways || clearedError) {
      setState(() {});
    }
    if (dirtyChanged || clearedError) {
      widget.controller?._emit();
    }
  }

  Future<bool> commitEdit() => _commitEdit(restoreFocus: true);

  Future<bool> _commitEdit({required bool restoreFocus}) async {
    // The row may have been replaced or removed since the last frame.
    _reconcileEdit();
    // A pending or failed load may already have left this row behind.
    if (!isEditing || _editSaving || isLoading || loadError != null) {
      return false;
    }
    final l10n = GridLocalizations.of(context);
    final item = _editingItem!;
    final changes = <String, dynamic>{};
    for (final entry in _editDrafts.entries) {
      final column = _findColumn(entry.key);
      if (column == null || !_isEditDraftDirty(column, entry.value)) continue;
      final parsed = _parseEditDraft(column, entry.value, l10n);
      if (!parsed.ok) {
        setState(() => _editError = parsed.error);
        widget.controller?._emit();
        return false;
      }
      changes[entry.key] = parsed.value;
    }
    if (changes.isEmpty) {
      _finishEdit(restoreFocus: restoreFocus);
      return true;
    }
    final generation = _editGeneration;
    setState(() {
      _editSaving = true;
      _editError = null;
    });
    widget.controller?._emit();
    final errorMessage = await _invokeCommit(item, changes, l10n);
    if (!mounted) return false;
    // The host saved, even if the editor has gone since.
    if (errorMessage == null) _recomputeClientPages();
    if (generation != _editGeneration) {
      if (errorMessage == null) widget.controller?._emit();
      return false;
    }
    if (errorMessage != null) {
      setState(() {
        _editSaving = false;
        _editError = errorMessage;
      });
      widget.controller?._emit();
      return false;
    }
    _finishEdit(restoreFocus: restoreFocus);
    return true;
  }

  /// A client side grid computes its own totals and groups, so they are
  /// computed again after the host saves an edit. Without groups the rows keep
  /// their places until the next load; a grouped page takes the rows of its
  /// new groups.
  void _recomputeClientPages() {
    // A load that is running, failed or due computes them itself.
    if (widget.items == null || isLoading || loadError != null || _pagesStale) {
      return;
    }
    final grouped = criteria.groupBy?.isNotEmpty ?? false;
    setState(() {
      for (final entry in _dataCache.pageMap.entries.toList()) {
        final page = entry.value;
        final fresh = _clientPage(entry.key);
        _dataCache.addPage(
          grouped
              ? fresh
              : ListResponse(
                  totalCount: page.totalCount,
                  items: page.items,
                  groups: page.groups,
                  aggregates: fresh.aggregates,
                ),
          entry.key,
        );
      }
    });
    if (!grouped) return;
    // The grouped scroll list holds the pages it has shown.
    _dataCache.notifyRecomputed();
    // The edit can leave fewer pages of groups than the one shown. Turning
    // back here, not with [setPage], keeps a paste's error on show.
    final last = math.max(
      1,
      pagerPageCount(totalCount: _dataCache.totalCount, pageSize: _pageSize),
    );
    if (pageNumber <= last) return;
    setState(() {
      pageNumber = last;
      criteria = criteria.copyWith(skip: () => _skipForPage(last));
      _dataCache.addPage(_clientPage(last), last);
    });
    _reportedPage = last;
    widget.onStateChanged?.call(captureState());
  }

  ListResponse<TItem> _clientPage(int pageNumber) => ListResponse.fromData(
    data: widget.items!,
    criteria: criteria.copyWith(
      skip: () => _skipForPage(pageNumber),
      take: () => _takeCount,
    ),
    getFieldValue: (fieldName, item) =>
        widget.columns.firstWhere((c) => c.fieldName == fieldName).value(item),
  );

  /// Saves [changes] through the host. Returns its error, or null if accepted.
  Future<String?> _invokeCommit(
    TItem item,
    Map<String, dynamic> changes,
    GridLocalizations l10n,
  ) async {
    try {
      if (widget.editMode == GridEditMode.inCell) {
        final change = changes.entries.single;
        return await widget.onCellCommit!(item, change.key, change.value);
      }
      return await widget.onRowEdit!(item, changes);
    } catch (error, stack) {
      _reportCommitError(error, stack);
      return l10n.editFailed;
    }
  }

  /// The user sees a plain message; the app still gets the error.
  void _reportCommitError(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'responsive_data_grid',
        context: ErrorDescription('while committing an edit'),
      ),
    );
  }

  Future<bool> moveEdit({required bool forward}) async {
    if (!isEditing || widget.editMode != GridEditMode.inCell) return false;
    final currentItem = _editingItem!;
    final currentField = _editingFieldName!;
    final items = displayedItems;
    final columns = layoutColumns;
    final rowIndex = items.indexOf(currentItem);
    final colIndex = columns.indexWhere((c) => c.fieldName == currentField);

    final ok = await _commitEdit(restoreFocus: false);
    if (!ok || !mounted || widget.editMode != GridEditMode.inCell) return false;

    final nextItems = displayedItems;
    final nextCols = layoutColumns;
    if (nextItems.isEmpty || nextCols.isEmpty) return true;
    var r = rowIndex >= 0 ? nextItems.indexOf(currentItem) : -1;
    if (r < 0) r = rowIndex.clamp(0, nextItems.length - 1);
    var c = colIndex >= 0
        ? nextCols.indexWhere((col) => col.fieldName == currentField)
        : -1;
    if (c < 0) c = colIndex.clamp(0, nextCols.length - 1);

    final step = forward ? 1 : -1;
    c += step;
    while (r >= 0 && r < nextItems.length) {
      while (c >= 0 && c < nextCols.length) {
        if (canEditCell(nextCols[c], nextItems[r])) {
          startEdit(nextItems[r], fieldName: nextCols[c].fieldName);
          return true;
        }
        c += step;
      }
      r += step;
      c = forward ? 0 : nextCols.length - 1;
    }
    if (widget.selectionMode != GridSelectionMode.none) {
      _focusBodyFromPointer();
    }
    return true;
  }

  void cancelEdit() {
    if (!isEditing) return;
    _finishEdit(restoreFocus: true);
  }

  void _clearEditFields() {
    _editGeneration++;
    _editingItem = null;
    _editingFieldName = null;
    _editFocusFieldName = null;
    _editDrafts.clear();
    _editError = null;
    _editSaving = false;
    _lastDirtyEmitted = false;
  }

  void _finishEdit({required bool restoreFocus}) {
    _clearEditFields();
    if (mounted) {
      setState(() {});
      if (restoreFocus && widget.selectionMode != GridSelectionMode.none) {
        _focusBodyFromPointer();
      }
    }
    widget.controller?._emit();
  }

  /// An edit lasts only while its row and an editor of it are on screen. A
  /// sort that keeps both keeps the draft, and follows a replaced row object;
  /// a page, filter, reload or hidden column that drops one cancels it, so no
  /// unseen draft can block the grid or be saved.
  void _reconcileEdit() {
    final item = _editingItem;
    if (item == null || _editSaving || isLoading || loadError != null) return;
    final rows = displayedItems;
    final row = rows.indexOf(item);
    final laidOut = {for (final column in layoutColumns) column.fieldName};
    // A changed draft must stay on screen; an unchanged one is never saved.
    final shown =
        _editDrafts.keys.any(laidOut.contains) &&
        _editDrafts.keys.every(
          (field) => laidOut.contains(field) || !_isDirty(field),
        );
    if (row >= 0 && shown && _followRow(rows[row])) return;
    setState(_clearEditFields);
    widget.controller?._emit();
  }

  /// Moves the edit onto [row], an equal object that replaced the edited one.
  /// An unchanged draft takes the new value. A changed one whose value moved
  /// underneath it cannot be kept, and returns false.
  bool _followRow(TItem row) {
    if (identical(row, _editingItem)) return true;
    final drafts = <String, _EditDraft>{};
    for (final entry in _editDrafts.entries) {
      final column = _findColumn(entry.key);
      if (column == null) continue;
      if (column.value(row) == entry.value.originalValue) {
        drafts[entry.key] = entry.value;
      } else if (_isDirty(entry.key)) {
        return false;
      } else if (canEditCell(column, row)) {
        drafts[entry.key] = _createEditDraft(column, row);
      }
    }
    if (drafts.isEmpty) return false;
    setState(() {
      _editingItem = row;
      _editDrafts
        ..clear()
        ..addAll(drafts);
    });
    return true;
  }

  bool _isDirty(String fieldName) {
    final column = _findColumn(fieldName);
    final draft = _editDrafts[fieldName];
    return column != null && draft != null && _isEditDraftDirty(column, draft);
  }

  void _applyEditUpdate(ResponsiveDataGrid<TItem> oldWidget) {
    final modeChanged = oldWidget.editMode != widget.editMode;
    final callbackLost =
        (widget.editMode == GridEditMode.inCell &&
            widget.onCellCommit == null) ||
        (widget.editMode == GridEditMode.inline && widget.onRowEdit == null);
    if (modeChanged || callbackLost) _pasteError = null;
    if (_editingItem == null) return;
    if (modeChanged || callbackLost) {
      _clearEditFields();
      _emitPostFrame();
      return;
    }
    if (widget.editMode == GridEditMode.inCell) {
      final field = _editingFieldName;
      final column = field == null ? null : _findColumn(field);
      if (column == null || !canEditColumn(column)) {
        _clearEditFields();
        _emitPostFrame();
      }
    } else if (widget.editMode == GridEditMode.inline) {
      final removed = [
        for (final key in _editDrafts.keys)
          if (_findColumn(key) == null || !canEditColumn(_findColumn(key)!))
            key,
      ];
      for (final key in removed) {
        _editDrafts.remove(key);
      }
      if (_editDrafts.isEmpty) {
        _clearEditFields();
        _emitPostFrame();
      }
    }
  }

  void _emitPostFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        widget.controller?._emit();
      })
      ..ensureVisualUpdate();
  }

  void _revealColumn(String fieldName) => _scrollHorizontallyToColumn(
    layoutColumns.indexWhere((column) => column.fieldName == fieldName),
  );

  void _scrollHorizontallyToColumn(int colIndex) {
    if (widget.layoutMode != GridLayoutMode.fixed) return;
    if (!_horizontalScroll.hasClients) return;
    final columns = layoutColumns;
    final widths = _tableColumnWidths;
    if (colIndex < 0 || colIndex >= widths.length) return;
    final frozenCount = columns.takeWhile((c) => c.frozen).length;
    if (colIndex < frozenCount) return;

    var frozenWidth = 0.0;
    for (var i = 0; i < frozenCount; i++) {
      frozenWidth += widths[i];
    }
    var colStart = _tableGutter;
    for (var i = 0; i < colIndex; i++) {
      colStart += widths[i];
    }
    final colEnd = colStart + widths[colIndex];
    final pinnedWidth = _tableGutter + frozenWidth;

    final pos = _horizontalScroll.position;
    if (!pos.hasContentDimensions) return;
    final visibleStart = pos.pixels + pinnedWidth;
    final visibleEnd = pos.pixels + pos.viewportDimension;
    double? target;
    if (colStart < visibleStart) {
      target = colStart - pinnedWidth;
    } else if (colEnd > visibleEnd) {
      final alignEnd = colEnd - pos.viewportDimension;
      final alignStart = colStart - pinnedWidth;
      target = alignEnd > alignStart ? alignStart : alignEnd;
    }
    if (target == null) return;
    final clamped = target.clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if ((clamped - pos.pixels).abs() > 0.5) {
      _horizontalScroll.jumpTo(clamped);
    }
  }

  /// The next build of the current cell scrolls it into view. A row the user
  /// scrolled far away from is not built, so jump near it first.
  void _revealCurrentRow(int rowIndex, int rowCount) {
    setState(() => _revealPending = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_revealPending) return;
      final position = _bodyPosition();
      if (position != null) {
        position.jumpTo(
          position.maxScrollExtent * rowIndex / math.max(1, rowCount - 1),
        );
      }
      // A cell that is still not built must not scroll to itself later.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _revealPending = false)
        ..ensureVisualUpdate();
    });
  }

  /// Called by the current cell as it builds. Every vertical scrollable
  /// above it moves, so a shrink-wrapped grid scrolls its page.
  void revealIfPending(BuildContext cell) {
    if (!_revealPending) return;
    _revealPending = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!cell.mounted) return;
      final target = cell.findRenderObject()!;
      var context = cell;
      var scrollable = Scrollable.maybeOf(context);
      // Every level is walked, the horizontal table scroll included: each
      // position must be handed an object directly inside its own viewport.
      while (scrollable != null) {
        if (axisDirectionToAxis(scrollable.axisDirection) == Axis.vertical) {
          for (final policy in const [
            ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          ]) {
            scrollable.position.ensureVisible(
              context.findRenderObject()!,
              targetRenderObject: target,
              alignmentPolicy: policy,
            );
          }
        }
        context = scrollable.context;
        scrollable = Scrollable.maybeOf(context);
      }
    });
  }

  bool canExpandRow(TItem item) {
    if (widget.detailBuilder == null) return false;
    return widget.isRowExpandable?.call(item) ?? true;
  }

  GridRowPin pinOf(TItem item) {
    if (_unpinned.contains(item)) return GridRowPin.none;
    if (_pinnedTop.contains(item)) return GridRowPin.top;
    if (_pinnedBottom.contains(item)) return GridRowPin.bottom;
    return widget.rowPin?.call(item) ?? GridRowPin.none;
  }

  bool isRowSticky(TItem item) => widget.isRowSticky?.call(item) ?? false;

  void pinRow(TItem item, {GridRowPin position = GridRowPin.top}) {
    setState(() {
      _unpinned.remove(item);
      _pinnedTop.remove(item);
      _pinnedBottom.remove(item);
      if (position == GridRowPin.top) _pinnedTop.add(item);
      if (position == GridRowPin.bottom) _pinnedBottom.add(item);
    });
    _notifyState();
  }

  void unpinRow(TItem item) {
    setState(() {
      _pinnedTop.remove(item);
      _pinnedBottom.remove(item);
      _unpinned.add(item);
    });
    _notifyState();
  }

  bool get canReorderRows {
    if (!widget.allowRowReorder) return false;
    if (criteria.orderBy.isNotEmpty) return false;
    if (criteria.groupBy != null && criteria.groupBy!.isNotEmpty) {
      return false;
    }
    if (_activePagingMode == PagingMode.infiniteScroll) return false;
    return true;
  }

  void reorderRow(int from, int to, {bool adjustForRemoval = false}) {
    if (!canReorderRows) return;
    var dest = to;
    if (adjustForRemoval && dest > from) dest -= 1;
    if (from == dest || from < 0 || dest < 0) return;
    final page = _dataCache.pageMap[pageNumber];
    if (page == null ||
        from >= page.items.length ||
        dest >= page.items.length) {
      return;
    }
    final next = List<TItem>.of(page.items);
    final item = next.removeAt(from);
    next.insert(dest, item);
    _dataCache.pageMap[pageNumber] = ListResponse<TItem>(
      totalCount: page.totalCount,
      items: next,
      groups: page.groups,
      aggregates: page.aggregates,
    );
    setState(() {});
    widget.onRowReorder?.call(from, dest, item);
    _notifyState();
  }

  void toggleRowExpanded(TItem item) {
    if (!canExpandRow(item)) return;
    final next = Set<TItem>.of(currentExpandedItems);
    if (next.contains(item)) {
      next.remove(item);
    } else {
      if (widget.detailExpandMode == GridDetailExpandMode.single) {
        next.clear();
      }
      next.add(item);
    }
    if (widget.expandedItems == null) {
      setState(() {
        _expandedItems
          ..clear()
          ..addAll(next);
      });
    }
    widget.onExpandedChanged?.call(next);
  }

  void setColumnVisible(String fieldName, bool visible) {
    for (final column in widget.columns) {
      if (column.fieldName == fieldName) {
        column.visible = visible;
        break;
      }
    }
    setState(() {});
    _notifyState();
  }

  void setColumnWidth(
    String fieldName,
    double width, {
    bool userResize = false,
  }) {
    for (final column in widget.columns) {
      if (column.fieldName == fieldName) {
        var next = width;
        if (column.minWidth != null && next < column.minWidth!) {
          next = column.minWidth!;
        }
        if (column.maxWidth != null && next > column.maxWidth!) {
          if (userResize) {
            // Drag past the declared max: treat max as a soft preference (#138).
            column.maxWidth = next;
          } else {
            next = column.maxWidth!;
          }
        }
        column.width = next;
        break;
      }
    }
    setState(() {});
    _notifyState();
  }

  void reorderColumnByField(String fromField, String toField) {
    reorderColumn(
      _columnOrder.indexOf(fromField),
      _columnOrder.indexOf(toField),
    );
  }

  void reorderColumn(int from, int to) {
    if (from < 0 || to < 0 || from >= _columnOrder.length) return;
    final last = _columnOrder.length - 1;
    final clampedTo = to < 0 ? 0 : (to > last ? last : to);
    if (from == clampedTo) return;
    final name = _columnOrder.removeAt(from);
    _columnOrder.insert(clampedTo, name);
    setState(() {});
    _notifyState();
  }

  GridStateSnapshot captureState() {
    return GridStateSnapshot(
      pageNumber: pageNumber,
      pageSize: _pageSize,
      criteria: LoadCriteria(
        skip: criteria.skip,
        take: criteria.take,
        filterBy: List.of(criteria.filterBy),
        orderBy: List.of(criteria.orderBy),
        groupBy: criteria.groupBy == null ? null : List.of(criteria.groupBy!),
        aggregates: criteria.aggregates == null
            ? null
            : List.of(criteria.aggregates!),
      ),
      columns: [
        for (final name in _columnOrder)
          for (final column in widget.columns)
            if (column.fieldName == name)
              GridColumnSnapshot(
                fieldName: name,
                visible: column.visible,
                frozen: column.frozen,
                sticky: column.sticky,
                width: column.width,
                maxWidth: column.maxWidth,
              ),
      ],
      height: _effectiveHeight,
    );
  }

  void restoreState(GridStateSnapshot snapshot) {
    _applySnapshot(snapshot, notify: false);
    Future(() async {
      await _reloadSnapshotPage();
      _notifyState();
    });
  }

  void _applySnapshot(GridStateSnapshot snapshot, {required bool notify}) {
    if (snapshot.columns.isNotEmpty) {
      _restoredColumnLayout = true;
    }
    pageNumber = snapshot.pageNumber < 1 ? 1 : snapshot.pageNumber;
    // The host gave this page, so it is not news to it.
    _reportedPage = pageNumber;
    if (snapshot.pageSize > 0) {
      _pageSize = snapshot.pageSize;
    }
    if (snapshot.height != null) {
      _height = snapshot.height;
    }
    criteria = snapshot.criteria;
    if (snapshot.columns.isNotEmpty) {
      _columnOrder = [for (final column in snapshot.columns) column.fieldName];
      for (final snap in snapshot.columns) {
        for (final column in widget.columns) {
          if (column.fieldName == snap.fieldName) {
            column.visible = snap.visible;
            column.frozen = snap.frozen;
            column.sticky = snap.sticky;
            // Restore max before width so soft-max user overrides survive
            // a round trip with fresh column definitions (#138).
            if (snap.maxWidth != null) {
              column.maxWidth = snap.maxWidth;
            }
            column.width = snap.width;
            break;
          }
        }
      }
    }
    for (final column in widget.columns) {
      column.sortDirection = OrderDirections.notSet;
      column.filterRules.criteria = null;
    }
    _filterUnderSearch = null;
    _applyOrderByToColumns(criteria.orderBy);
    _savedFilters = _applyFiltersToColumns(criteria.filterBy);
    _pruneSavedFilters();
    criteria = criteria.copyWith(filterBy: _filtersToLoad);
    if (notify) {
      setState(() {});
      _notifyState();
    }
  }

  void _notifyState() {
    if (!mounted) return;
    _reportedPage = pageNumber;
    widget.onStateChanged?.call(captureState());
    widget.controller?._emit();
  }

  void cycleDensity() {
    setState(() {
      density =
          GridDensity.values[(density.index + 1) % GridDensity.values.length];
    });
    _notifyState();
  }

  Future<void> setSearch(String query) async {
    final previous = _searchQuery;
    _searchQuery = query.trim();
    for (final column in widget.columns) {
      if (column.filterRules is StringFilterRules) {
        final current = column.filterRules.criteria;
        final searching =
            previous.isNotEmpty &&
            current == _searchFilter(column.fieldName, previous);
        if (_searchQuery.isNotEmpty) {
          if (!searching) _filterUnderSearch = current;
          column.filterRules.criteria = _searchFilter(
            column.fieldName,
            _searchQuery,
          );
        } else if (searching) {
          column.filterRules.criteria = _filterUnderSearch;
        }
        break;
      }
    }
    await refreshData();
  }

  static FilterCriteria<String> _searchFilter(String fieldName, String query) =>
      FilterCriteria<String>(
        fieldName: fieldName,
        op: Operators.and,
        logicalOperator: Logic.contains,
        values: [query],
      );

  Future<void> clearFilters() async {
    _savedFilters = const [];
    for (final column in widget.columns) {
      column.filterRules.criteria = null;
    }
    await refreshData();
  }

  ResponsiveDataGridState() {
    //Validate that everything is setup correctly.
    if (TItem == Object) {
      throw UnsupportedError("You must specify a generic type for the grid.");
    }
  }

  @override
  initState() {
    super.initState();
    _bodyFocusNode = FocusNode(debugLabel: 'rdg-body');
    _pageSize = widget.pageSize;
    _height = widget.height;
    widget.controller?._attach(this);
    _columnOrder = [for (final c in widget.columns) c.fieldName];
    // Before anything writes to the columns.
    _carryColumnChoices();
    criteria = _criteriaFromInitial();
    _applyOrderByToColumns(criteria.orderBy);
    _applyFiltersToColumns(criteria.filterBy);
    if (widget.initialState != null) {
      _restoredColumnLayout = widget.initialState!.columns.isNotEmpty;
      _applySnapshot(widget.initialState!, notify: false);
      Future(() async {
        await _reloadSnapshotPage();
      });
    } else {
      refreshData();
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _searchDebounce?.cancel();
    _doubleTapTimer?.cancel();
    final route = _contextMenuRoute;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator!.removeRoute(route);
      });
    }
    _dataCache.dispose();
    _viewportChanges.dispose();
    _horizontalScroll.dispose();
    _bodyFocusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ResponsiveDataGrid<TItem> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }

    _carryColumnChoices();
    if (!setEquals(oldWidget.selectedItems, widget.selectedItems) ||
        !listEquals(
          [for (final c in _visibleColumns(oldWidget.columns)) c.fieldName],
          [for (final c in _visibleColumns(widget.columns)) c.fieldName],
        )) {
      _emitPostFrame();
    }
    _applyModeChange(oldWidget.selectionMode);
    _applyEditUpdate(oldWidget);
    if (oldWidget.pageSize != widget.pageSize) {
      _pageSize = widget.pageSize;
    }
    if (oldWidget.height != widget.height && _height == oldWidget.height) {
      _height = widget.height;
    }
    if (_columnsChanged(oldWidget.columns, widget.columns)) {
      _columnOrder = [for (final c in widget.columns) c.fieldName];
    }
    _filterNewColumns(oldWidget.columns);
    _pruneSavedFilters();

    if (_parentRequiresReload(oldWidget)) {
      if (oldWidget.initialLoadCriteria != widget.initialLoadCriteria) {
        final previousInitialOrderBy =
            oldWidget.initialLoadCriteria?.orderBy ?? const <OrderCriteria>[];
        criteria = _criteriaFromInitial();
        if (!_sameOrderBy(previousInitialOrderBy, criteria.orderBy)) {
          _applyOrderByToColumns(
            criteria.orderBy,
            previousInitialOrderBy: previousInitialOrderBy,
          );
        }
        _replaceInitialFilters(
          oldWidget.initialLoadCriteria?.filterBy ??
              const <FilterCriteria<dynamic>>[],
          criteria.filterBy,
        );
      }
      refreshData();
    }
  }

  bool _parentRequiresReload(ResponsiveDataGrid<TItem> oldWidget) {
    return !_sameRows(oldWidget.items, widget.items) ||
        oldWidget.loadData != widget.loadData ||
        oldWidget.initialLoadCriteria != widget.initialLoadCriteria ||
        oldWidget.pageSize != widget.pageSize ||
        oldWidget.pagingMode != widget.pagingMode ||
        oldWidget.maximumRows != widget.maximumRows ||
        _columnsChanged(oldWidget.columns, widget.columns);
  }

  /// The same row objects in the same order. Uses identity, not `==`, so a
  /// new row that only compares equal to the old one still reloads.
  static bool _sameRows(List<Object>? a, List<Object>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  bool _columnsChanged(
    List<GridColumn<TItem, dynamic>> oldColumns,
    List<GridColumn<TItem, dynamic>> newColumns,
  ) {
    if (identical(oldColumns, newColumns)) return false;
    if (oldColumns.length != newColumns.length) return true;
    for (var i = 0; i < newColumns.length; i++) {
      if (oldColumns[i].fieldName != newColumns[i].fieldName) return true;
    }
    return false;
  }

  LoadCriteria _criteriaFromInitial() {
    return widget.initialLoadCriteria?.copyWith(
          take: () => widget.initialLoadCriteria!.take ?? _takeCount,
          groupBy: () =>
              widget.initialLoadCriteria!.groupBy ??
              List<GroupCriteria>.empty(growable: true),
          aggregates: () =>
              widget.initialLoadCriteria!.aggregates ??
              List<AggregateCriteria>.empty(growable: true),
        ) ??
        LoadCriteria(
          skip: 0,
          take: _takeCount,
          aggregates: widget.columns
              .map((e) => e.aggregations)
              .selectMany((element, index) => element)
              .toList(),
        );
  }

  /// Gives a column the parent has just added, or retyped, its initial filter.
  void _filterNewColumns(List<GridColumn<TItem, dynamic>> oldColumns) {
    final added = {
      for (final column in widget.columns)
        if (!oldColumns.any(
          (old) =>
              old.fieldName == column.fieldName &&
              old.runtimeType == column.runtimeType,
        ))
          column.fieldName,
    };
    _applyFiltersToColumns([
      for (final filter in _savedAndInitialFilters)
        if (added.contains(filter.fieldName)) filter,
    ]);
  }

  bool _namesNoColumn(FilterCriteria<dynamic> filter) =>
      widget.columns.every((c) => c.fieldName != filter.fieldName);

  List<FilterCriteria<dynamic>> get _savedAndInitialFilters => [
    ..._savedFilters,
    ...?widget.initialLoadCriteria?.filterBy,
  ];

  /// Forgets the saved filters a column now holds, where the user may change
  /// them, and those for a field `initialLoadCriteria` names, which wins.
  void _pruneSavedFilters() {
    final initial = widget.initialLoadCriteria?.filterBy ?? const [];
    _savedFilters = [
      for (final saved in _savedFilters)
        if (_namesNoColumn(saved) &&
            initial.every((f) => f.fieldName != saved.fieldName))
          saved,
    ];
  }

  /// Swaps the parent's initial filters for new ones. A column whose initial
  /// filter is unchanged is left alone, so the user's own edit to it stays.
  void _replaceInitialFilters(
    List<FilterCriteria<dynamic>> previous,
    List<FilterCriteria<dynamic>> next,
  ) {
    for (final column in widget.columns) {
      bool named(FilterCriteria<dynamic> f) => f.fieldName == column.fieldName;
      final filters = next.where(named).toList();
      if (listEquals(previous.where(named).toList(), filters)) continue;
      column.filterRules.criteria = null;
      _applyFiltersToColumns(filters);
    }
  }

  /// The filters a load sends: each column's, then the saved and initial ones
  /// no column can hold, which only `loadData` can apply. The initial ones go
  /// last, so that an `or` before them cannot get around them.
  List<FilterCriteria<dynamic>> _filtersToLoad() => [
    for (final column in widget.columns) ?column.filterRules.criteria,
    if (widget.loadData != null)
      for (final filter in _savedAndInitialFilters)
        if (!_isHalfBetween(filter) && _namesNoColumn(filter)) filter,
  ];

  Future<void> updateFilterCriteria(
    List<FilterCriteria<dynamic>> filterCriteria,
  ) async {
    _applyFiltersToColumns(filterCriteria);
    await refreshData();
  }

  /// Sets each column's filter and returns [filters] typed to match. A filter
  /// is dropped when none of its values exist any more.
  List<FilterCriteria<dynamic>> _applyFiltersToColumns(
    List<FilterCriteria<dynamic>> filters,
  ) {
    final applied = <FilterCriteria<dynamic>>[];
    for (final filter in filters) {
      final column = widget.columns
          .where((c) => c.fieldName == filter.fieldName)
          .firstOrDefault();
      if (column == null) {
        if (!_isHalfBetween(filter)) applied.add(filter);
        continue;
      }
      final typed = column.filterRules.typedCriteria(filter);
      if (typed.values.isEmpty && filter.values.isNotEmpty) continue;
      column.filterRules.criteria = typed;
      final kept = column.filterRules.criteria;
      if (kept != null) applied.add(kept);
    }
    return applied;
  }

  /// When true, [fetchPage] skips the pageMap short-circuit so filter/sort
  /// refresh reloads while the previous page stays painted (#135).
  bool _bypassPageCache = false;

  /// A refresh failed, so the pages still cached and painted are from the
  /// old criteria or source. They are never served again.
  bool _pagesStale = false;

  /// Repeats the load that set [loadError].
  void Function()? _retryLoad;

  FutureOr<void> refreshData() async {
    final items = widget.items;
    if (items != null) _dropRemovedRows(items);
    setState(() {
      isLoading = true;
      loadError = null;
      _pasteError = null;
      criteria = criteria.copyWith(
        skip: () => _skipForPage(pageNumber),
        take: () => _takeCount,
        filterBy: () {
          final filters = _filtersToLoad();
          if (_searchQuery.isNotEmpty) {
            for (final column in widget.columns) {
              if (column.filterRules is StringFilterRules) {
                filters.add(_searchFilter(column.fieldName, _searchQuery));
                break;
              }
            }
          }
          return filters;
        },
        orderBy: () => _orderByFromColumns(),
        aggregates: () => widget.columns
            .map((e) => e.aggregations)
            .selectMany((element, index) => element)
            .toList(),
      );

      // Keep prior pageMap painted under the loading scrim until the new
      // response arrives (#135). Bypass cache so setPage(1) actually loads.
      _bypassPageCache = true;
      _loadId++;
    });

    final loadId = _loadId;
    final done = Completer<void>();
    _refresh = done.future;
    try {
      await _loadPage(1);
      // Page 1 was replaced under the scrim; drop stale pages from the
      // prior criteria so pager/infinite scroll cannot serve them (#135).
      // A newer refresh does its own.
      if (mounted && loadId == _loadId) _dataCache.dropPagesExcept(1);
    } finally {
      if (identical(_refresh, done.future)) _refresh = null;
      done.complete();
      _bypassPageCache = false;
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
      _notifyState();
    }
  }

  Future<void> _reloadSnapshotPage() async {
    if (!mounted) return;
    final target = pageNumber;
    setState(() {
      isLoading = true;
      loadError = null;
      _pasteError = null;
      _bypassPageCache = true;
      _loadId++;
    });
    final loadId = _loadId;
    try {
      await fetchPage(1, false);
    } catch (error) {
      // A newer load owns the grid; its result decides what is shown.
      if (mounted && loadId == _loadId) {
        _pagesStale = true;
        setState(() {
          isLoading = false;
          loadError = error;
          _retryLoad = _reloadSnapshotPage;
        });
        widget.controller?._emit();
      }
      return;
    } finally {
      _bypassPageCache = false;
    }
    if (!mounted) return;
    _dataCache.dropPagesExcept(1);
    final pageCount = pagerPageCount(
      totalCount: _dataCache.totalCount,
      pageSize: _pageSize,
    );
    final page = target < 1
        ? 1
        : (pageCount > 0 && target > pageCount ? pageCount : target);
    if (page == 1) {
      setState(() => isLoading = false);
      widget.controller?._emit();
      return;
    }
    // The caller reports the restored state.
    await _loadPage(page);
    if (mounted) setState(() => isLoading = false);
  }

  FutureOr<void> addGroup(GroupCriteria group) async {
    final current = List<GroupCriteria>.from(
      criteria.groupBy ?? const <GroupCriteria>[],
    )..add(group);
    criteria = criteria.copyWith(groupBy: () => current);
    await refreshData();
  }

  FutureOr<void> updateGroup(GroupCriteria group) async {
    //Must use the indexWhere because the group has changed so equality won't work.
    final currentIndex = criteria.groupBy!.indexWhere(
      (g) => g.fieldName == group.fieldName,
    );

    if (currentIndex >= 0) {
      criteria.groupBy!.replaceRange(currentIndex, currentIndex + 1, [group]);
    }
    await refreshData();
  }

  FutureOr<void> removeGroup(GroupCriteria group) async {
    setState(() => isLoading = true);

    criteria.groupBy!.remove(group);

    await refreshData();
  }

  FutureOr<void> setPageSize(int pageSize) async {
    if (pageSize <= 0 || pageSize == _pageSize) return;
    _pageSize = pageSize;
    pageNumber = 1;
    // Keep the total: the pager must not vanish while the new size loads.
    final total = _dataCache.totalCount;
    _dataCache.clear();
    _dataCache.totalCount = total;
    _loadId++;
    await refreshData();
  }

  FutureOr<void> setPage(int pageNumber) async {
    final loadId = _loadId;
    // A refresh ends on page 1 and drops the other pages, so turn after it.
    while (_refresh != null) {
      await _refresh;
    }
    // A newer refresh replaced the one this turn was waiting on.
    if (!mounted || loadId != _loadId) return;
    await _loadPage(pageNumber);
    // A failed or superseded load reports nothing: a retry or the newer load
    // does.
    if (mounted &&
        loadId == _loadId &&
        loadError == null &&
        pageNumber == this.pageNumber &&
        pageNumber != _reportedPage) {
      _reportedPage = pageNumber;
      widget.onStateChanged?.call(captureState());
    }
  }

  Future<void> _loadPage(int pageNumber) async {
    if (pageNumber < 1) return;
    final pageCount = pagerPageCount(
      totalCount: _dataCache.totalCount,
      pageSize: _pageSize,
    );
    if (pageCount == 0) {
      if (pageNumber != 1) return;
    } else if (pageNumber > pageCount) {
      return;
    }

    setState(() {
      isLoading = true;
      loadError = null;
      _pasteError = null;
    });

    this.pageNumber = pageNumber;

    criteria = criteria.copyWith(
      skip: () => _skipForPage(pageNumber),
      take: () => _takeCount,
      filterBy: _filtersToLoad,
      orderBy: () => _orderByFromColumns(),
      aggregates: () => widget.columns
          .map((e) => e.aggregations)
          .selectMany((element, index) => element)
          .toList(),
    );

    final loadId = _loadId;
    // Read before the await: an older load finishing clears the flag.
    final refreshing = _bypassPageCache;
    try {
      await fetchPage(pageNumber, false);
    } catch (error) {
      // A newer refresh or page change owns what is shown. A failed refresh
      // is never ignored: the cached pages are from before it.
      if (loadId == _loadId && (refreshing || pageNumber == this.pageNumber)) {
        loadError = error;
        _pagesStale |= refreshing;
        // A failed refresh retries as a refresh: the cached page is from the
        // old criteria.
        _retryLoad = refreshing ? refreshData : () => setPage(pageNumber);
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        // A refresh notifies once it has dropped the old pages.
        if (!refreshing) widget.controller?._emit();
      }
    }
  }

  /// The pages being loaded, by load and page number.
  final _pendingPages = <(int, int), Future<ListResponse<TItem>>>{};

  Future<ListResponse<TItem>> fetchPage(int pageNumber, bool updateState) {
    // A refresh and the scroll list it restarts both ask for page 1.
    final key = (_loadId, pageNumber);
    return _pendingPages[key] ??= _fetchPage(pageNumber, updateState)
        .whenComplete(() {
          _pendingPages.remove(key);
        });
  }

  Future<ListResponse<TItem>> _fetchPage(
    int pageNumber,
    bool updateState,
  ) async {
    ListResponse<TItem> response;

    if (!_bypassPageCache &&
        !_pagesStale &&
        _dataCache.pageMap.containsKey(pageNumber)) {
      return _dataCache.pageMap[pageNumber]!;
    }

    if (updateState) {
      setState(() => isLoading = true);
    }

    final loadId = _loadId;

    try {
      if (widget.items != null) {
        response = _clientPage(pageNumber);
      } else if (widget.loadData != null) {
        response =
            await widget.loadData!(
              criteria.copyWith(
                skip: () => _skipForPage(pageNumber),
                take: () => _takeCount,
              ),
            ) ??
            ListResponse(totalCount: 0, items: [], groups: [], aggregates: []);
        if (!mounted || loadId != _loadId) {
          return _dataCache.pageMap[pageNumber] ??
              ListResponse(
                totalCount: 0,
                items: [],
                groups: [],
                aggregates: [],
              );
        }
      } else {
        throw UnsupportedError(
          "Either the items must be specified OR the loadData function must be specified.",
        );
      }

      if (loadId != _loadId) {
        return _dataCache.pageMap[pageNumber] ?? response;
      }

      if (_pagesStale) {
        _pagesStale = false;
        _dataCache.pageMap.clear();
        _dataCache.groups.clear();
        _dataCache.aggregates.clear();
      }
      if (updateState) {
        setState(() {
          _dataCache.addPage(response, pageNumber);
        });
      } else {
        _dataCache.addPage(response, pageNumber);
      }

      return response;
    } catch (error, stackTrace) {
      // Nobody is left to tell once the grid is gone.
      if (mounted) widget.onLoadError?.call(error, stackTrace);
      rethrow;
    } finally {
      if (updateState && mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editingItem != null) {
      // Whatever rebuilt the grid may have taken the edit off screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reconcileEdit();
      });
    }
    return wrapGridHost(
      context: context,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final visualDensity = switch (density) {
            GridDensity.compact => VisualDensity.compact,
            GridDensity.comfortable => VisualDensity.comfortable,
            GridDensity.standard => VisualDensity.standard,
          };
          return Theme(
            data: theme.copyWith(visualDensity: visualDensity),
            child: Card(
              margin: widget.sizing == GridSizing.fill ? EdgeInsets.zero : null,
              borderOnForeground: false,
              elevation: widget.elevationOf(
                ResponsiveDataGridTheme.of(context),
              ),
              child: Padding(
                padding: widget.paddingOf(ResponsiveDataGridTheme.of(context)),
                child: LayoutBuilder(
                  builder: (context, outer) {
                    final pagingMode = _resolvePagingMode(outer);
                    _activePagingMode = pagingMode;
                    _scrollbarRoom =
                        _overflows(
                          _tableWidths(outer.maxWidth).contentWidth,
                          outer.maxWidth,
                        )
                        ? _scrollbarGutter
                        : 0;
                    final minContent = _minContentHeight(context);
                    final parentMax =
                        outer.hasBoundedHeight && outer.maxHeight.isFinite
                        ? outer.maxHeight
                        : null;
                    final hostHeight = resolveGridHostHeight(
                      sizing: widget.sizing,
                      pagingMode: pagingMode,
                      explicitHeight: widget.height,
                      parentMaxHeight: parentMax,
                      minContent: minContent,
                      minHeight: widget.minHeight,
                      maxHeight: widget.maxHeight,
                      resizable: widget.resizable,
                      resizedHeight: _height,
                    );
                    final parentFitsPage =
                        parentMax == null ||
                        parentMax >= (widget.minHeight ?? minContent);
                    return _heightHost(
                      SizedBox(
                        key: const ValueKey('rdg-height'),
                        height: hostHeight,
                        width: double.infinity,
                        child: _maybeResizable(
                          context,
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final expandVertically =
                                  widget.sizing != GridSizing.shrinkWrap &&
                                  constraints.hasBoundedHeight;

                              final parts = List<Widget>.empty(growable: true);
                              if (widget.title != null) {
                                parts.add(
                                  TitleRowWidget(
                                    widget.title!,
                                    onRefresh:
                                        widget.controller != null &&
                                            widget.toolbar?.refresh != true
                                        ? () {
                                            widget.controller!.refresh();
                                          }
                                        : null,
                                  ),
                                );
                              }
                              if (widget.toolbar != null &&
                                  !widget.toolbar!.isEmpty) {
                                parts.add(
                                  GridToolbarRow<TItem>(
                                    grid: this,
                                    toolbar: widget.toolbar!,
                                  ),
                                );
                              }

                              if (widget.allowGrouping &&
                                  widget.groupPanel !=
                                      GroupPanelDisplay.hidden) {
                                parts.add(
                                  GridGroupChooser<TItem>(
                                    gridState: this,
                                    theme: theme,
                                    addGroup: addGroup,
                                    removeGroup: removeGroup,
                                    updateGroup: updateGroup,
                                  ),
                                );
                              }

                              final columns = layoutColumns;
                              final (
                                :detailGutter,
                                :viewportWidth,
                                :columnWidths,
                                :contentWidth,
                              ) = _tableWidths(
                                constraints.maxWidth,
                              );
                              _tableViewportWidth = viewportWidth;
                              _tableColumnWidths = columnWidths;
                              _tableGutter = detailGutter;
                              if (!_didInitialAutoSize &&
                                  _dataCache.pageMap.isNotEmpty) {
                                final needsAutoSize =
                                    widget.autoSize ||
                                    widget.columns.any(
                                      (column) => column.autoSize,
                                    );
                                _didInitialAutoSize = true;
                                if (needsAutoSize && !_restoredColumnLayout) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (!mounted) return;
                                    _autoFitColumns(
                                      onlyFlagged: !widget.autoSize,
                                    );
                                  });
                                }
                              }
                              final frozenCount = columns
                                  .takeWhile((column) => column.frozen)
                                  .length;
                              final stickyIndexes = [
                                for (var i = 0; i < columns.length; i++)
                                  if (columns[i].sticky && i >= frozenCount) i,
                              ];

                              Widget tableBody = _dataCache.pageMap.isEmpty
                                  ? (expandVertically
                                        ? const SizedBox.expand()
                                        : const SizedBox.shrink())
                                  : GridBody<TItem>(
                                      gridState: this,
                                      constraints: constraints,
                                      pagingMode: pagingMode,
                                      gridTheme: theme,
                                      pageFitsHost: parentFitsPage,
                                    );
                              if (widget.selectionMode !=
                                  GridSelectionMode.none) {
                                tableBody = Focus(
                                  focusNode: _bodyFocusNode,
                                  onKeyEvent: _handleBodyKeyEvent,
                                  onFocusChange: _onBodyFocusChange,
                                  child: tableBody,
                                );
                              }
                              if (isLoading || loadError != null) {
                                final chrome = ResponsiveDataGridTheme.of(
                                  context,
                                ).chrome;
                                final overlay = loadError != null
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                GridLocalizations.of(
                                                  context,
                                                ).loadFailed,
                                              ),
                                              const SizedBox(height: 8),
                                              TextButton(
                                                onPressed: _retryLoad,
                                                child: Text(
                                                  GridLocalizations.of(
                                                    context,
                                                  ).retry,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : ColoredBox(
                                        color: chrome.loadingScrim,
                                        child: Center(
                                          child: SizedBox(
                                            width: chrome.loadingBarWidth,
                                            height: chrome.loadingBarWidth,
                                            child:
                                                CircularProgressIndicator.adaptive(
                                                  strokeWidth:
                                                      chrome.loadingBarHeight,
                                                ),
                                          ),
                                        ),
                                      );
                                tableBody = expandVertically
                                    ? Stack(
                                        fit: StackFit.expand,
                                        children: [tableBody, overlay],
                                      )
                                    : overlay;
                              }

                              final table = GridTableLayout(
                                contentWidth: contentWidth,
                                columnWidths: columnWidths,
                                frozenCount: frozenCount,
                                stickyIndexes: stickyIndexes,
                                detailGutter: detailGutter,
                                viewportChanges: _viewportChanges,
                                child: Semantics(
                                  container: true,
                                  label:
                                      widget.title?.title ??
                                      GridLocalizations.of(context).dataGrid,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    mainAxisSize: expandVertically
                                        ? MainAxisSize.max
                                        : MainAxisSize.min,
                                    children: [
                                      ResponsiveDataGridHeaderRowWidget<TItem>(
                                        this,
                                        columns,
                                      ),
                                      if (_pasteError != null &&
                                          !isLoading &&
                                          loadError == null)
                                        _PasteErrorBar(
                                          message: _pasteError!,
                                          onDismiss: () => _setPasteError(null),
                                        ),
                                      if (expandVertically)
                                        Expanded(child: tableBody)
                                      else
                                        tableBody,
                                      if (_dataCache.aggregates.isNotEmpty)
                                        GridFooter(_dataCache, this, theme),
                                    ],
                                  ),
                                ),
                              );

                              final overflows = _overflows(
                                contentWidth,
                                constraints.maxWidth,
                              );
                              // The rows scroll, so they give up the room. A table too
                              // short for its header and footer has none to give: the
                              // scrollbar then lies over it.
                              final gridTheme = ResponsiveDataGridTheme.of(
                                context,
                              );
                              final fixedExtent =
                                  gridHeaderExtent(
                                    theme: gridTheme,
                                    stacked:
                                        widget.headerGroups?.isNotEmpty ??
                                        false,
                                  ) +
                                  (widget.filterable.usesRow
                                      ? gridFilterRowExtent(gridTheme)
                                      : 0) +
                                  (_dataCache.aggregates.isNotEmpty
                                      ? gridAggregatesFooterExtent(gridTheme)
                                      : 0);
                              double gutterIn(double? height) =>
                                  overflows &&
                                      (height == null ||
                                          height >=
                                              fixedExtent + _scrollbarGutter)
                                  ? _scrollbarGutter
                                  : 0.0;
                              final media = MediaQuery.of(context);
                              Widget scroller(double? height) {
                                final gutter = gutterIn(height);
                                return NotificationListener<
                                  ScrollMetricsNotification
                                >(
                                  onNotification: (notification) {
                                    // Depth 0 is this scroller, not one in a cell.
                                    if (notification.depth == 0) {
                                      _viewportChanges.value++;
                                    }
                                    return false;
                                  },
                                  // A home indicator's inset would lift the bar off its
                                  // room and over the rows.
                                  child: MediaQuery.removePadding(
                                    context: context,
                                    removeBottom: true,
                                    child: Scrollbar(
                                      key: const ValueKey(
                                        'rdg-horizontal-scrollbar',
                                      ),
                                      controller: _horizontalScroll,
                                      thumbVisibility: overflows,
                                      child: MediaQuery(
                                        data: media,
                                        child: SingleChildScrollView(
                                          controller: _horizontalScroll,
                                          scrollDirection: Axis.horizontal,
                                          padding: EdgeInsets.only(
                                            bottom: gutter,
                                          ),
                                          child: SizedBox(
                                            width: contentWidth,
                                            height: height == null
                                                ? null
                                                : height - gutter,
                                            child: table,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }

                              parts.add(
                                expandVertically
                                    ? Expanded(
                                        child: LayoutBuilder(
                                          builder: (context, inner) =>
                                              scroller(inner.maxHeight),
                                        ),
                                      )
                                    : scroller(null),
                              );

                              if (pagingMode == PagingMode.pager) {
                                parts.add(
                                  PagerWidget(
                                    pageNumber: pageNumber,
                                    totalCount: _dataCache.totalCount,
                                    setPage: setPage,
                                    setPageSize: isLoading ? null : setPageSize,
                                    theme: theme,
                                    pageSize: _pageSize,
                                    pageSizeOptions: widget.pageSizeOptions,
                                  ),
                                );
                              }

                              return NotificationListener<
                                GridCriteriaChangeNotification
                              >(
                                onNotification: (notification) {
                                  refreshData();
                                  return true;
                                },
                                child: Column(
                                  mainAxisSize: expandVertically
                                      ? MainAxisSize.max
                                      : MainAxisSize.min,
                                  children: parts,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _rebuildAllChildren() {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  void _updateAllRules() {
    refreshData();
    GridCriteriaChangeNotification().dispatch(context);
  }

  void _updateOrderByCriteria<TValue extends dynamic>(
    GridColumn<TItem, TValue> col,
  ) {
    if (widget.sortable == SortableOptions.single) {
      //Remove all other orders becuase only one is allowed at a time.
      widget.columns
          .where((c) => c != col && c.sortDirection != OrderDirections.notSet)
          .forEach((c) => c.sortDirection = OrderDirections.notSet);
    }

    _updateAllRules();
  }

  void _applyOrderByToColumns(
    List<OrderCriteria> orderBy, {
    List<OrderCriteria> previousInitialOrderBy = const [],
  }) {
    if (orderBy.isNotEmpty) {
      final fields = {for (final order in orderBy) order.fieldName};
      for (final column in widget.columns) {
        if (!fields.contains(column.fieldName)) {
          column.sortDirection = OrderDirections.notSet;
        }
      }
    } else {
      for (final order in previousInitialOrderBy) {
        for (final column in widget.columns) {
          if (column.fieldName == order.fieldName) {
            column.sortDirection = OrderDirections.notSet;
          }
        }
      }
    }
    for (final order in orderBy) {
      for (final column in widget.columns) {
        if (column.fieldName == order.fieldName) {
          column.sortDirection = order.direction;
        }
      }
    }
  }

  bool _sameOrderBy(List<OrderCriteria> left, List<OrderCriteria> right) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i] != right[i]) return false;
    }
    return true;
  }

  List<OrderCriteria> _orderByFromColumns() {
    final remaining = widget.columns
        .where((c) => c.sortDirection != OrderDirections.notSet)
        .toList();
    final result = <OrderCriteria>[];

    for (final existing in criteria.orderBy) {
      final index = remaining.indexWhere(
        (c) => c.fieldName == existing.fieldName,
      );
      if (index >= 0) {
        final column = remaining.removeAt(index);
        result.add(
          OrderCriteria(
            fieldName: column.fieldName,
            direction: column.sortDirection,
          ),
        );
      }
    }

    for (final column in remaining) {
      result.add(
        OrderCriteria(
          fieldName: column.fieldName,
          direction: column.sortDirection,
        ),
      );
    }
    return result;
  }

  int? sortIndexFor(String fieldName) {
    if (widget.sortable != SortableOptions.multiColumn) return null;
    if (criteria.orderBy.length < 2) return null;
    final index = criteria.orderBy.indexWhere((o) => o.fieldName == fieldName);
    return index < 0 ? null : index + 1;
  }

  void reload() {
    _rebuildAllChildren();
  }
}

class _ColumnChoices<TItem extends Object> {
  _ColumnChoices(this.column)
    : visible = column.visible,
      frozen = column.frozen,
      sticky = column.sticky,
      width = column.width,
      maxWidth = column.maxWidth,
      sortDirection = column.sortDirection,
      criteria = column.filterRules.criteria,
      aggregations = List.of(column.aggregations);

  final GridColumn<TItem, dynamic> column;
  final bool visible;
  final bool frozen;
  final bool sticky;
  final double? width;
  final double? maxWidth;
  final OrderDirections sortDirection;
  final FilterCriteria<dynamic>? criteria;
  final List<AggregateCriteria> aggregations;

  /// Sets the column of [next] to the values in use here, and to what [next]
  /// declares wherever the parent changed it.
  void carryTo(_ColumnChoices<TItem> next) {
    final target = next.column;
    target.visible = next.visible == visible ? column.visible : next.visible;
    target.frozen = next.frozen == frozen ? column.frozen : next.frozen;
    target.sticky = next.sticky == sticky ? column.sticky : next.sticky;
    target.width = next.width == width ? column.width : next.width;
    target.maxWidth = next.maxWidth == maxWidth
        ? column.maxWidth
        : next.maxWidth;
    target.sortDirection = next.sortDirection == sortDirection
        ? column.sortDirection
        : next.sortDirection;
    target.filterRules.criteria = next.criteria == criteria
        ? column.filterRules.criteria
        : next.criteria;
    target.aggregations = List.of(
      listEquals(next.aggregations, aggregations)
          ? column.aggregations
          : next.aggregations,
    );
  }
}
