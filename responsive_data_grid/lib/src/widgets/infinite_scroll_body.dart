part of '../../responsive_data_grid.dart';

Widget _infiniteError(BuildContext context, VoidCallback retry) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(GridLocalizations.of(context).loadFailed),
          const SizedBox(height: 8),
          TextButton(
            onPressed: retry,
            child: Text(GridLocalizations.of(context).retry),
          ),
        ],
      ),
    ),
  );
}

/// An [Exception], so the paging controller keeps the page for Retry instead
/// of rethrowing. The load error itself went to `onLoadError`.
class _PageLoadFailed implements Exception {
  const _PageLoadFailed();
}

class _GroupedInfiniteEntry<TItem extends Object> {
  final GroupResult group;
  final ListResponse<TItem> page;

  const _GroupedInfiniteEntry({required this.group, required this.page});
}

class ResponsiveGridInfiniteScrollBodyWidget<TItem extends Object>
    extends StatefulWidget {
  final ResponsiveDataGridState<TItem> gridState;
  final ThemeData theme;

  const ResponsiveGridInfiniteScrollBodyWidget({
    super.key,
    required this.gridState,
    required this.theme,
  });

  @override
  State<ResponsiveGridInfiniteScrollBodyWidget<TItem>> createState() =>
      _ResponsiveGridInfiniteScrollBodyWidgetState<TItem>();
}

class _ResponsiveGridInfiniteScrollBodyWidgetState<TItem extends Object>
    extends State<ResponsiveGridInfiniteScrollBodyWidget<TItem>> {
  late final PagingController<int, TItem> _rowController;
  late final PagingController<int, _GroupedInfiniteEntry<TItem>>
  _groupController;
  late final StreamSubscription<void> _onClearedSub;
  late final StreamSubscription<void> _onRecomputedSub;
  late bool _grouped;

  bool get _isGrouped =>
      widget.gridState.criteria.groupBy?.isNotEmpty == true;

  @override
  void initState() {
    super.initState();
    _grouped = _isGrouped;
    _rowController = PagingController(
      getNextPageKey: (state) => (state.keys?.last ?? 0) + 1,
      fetchPage: _fetchRows,
    );
    _groupController = PagingController(
      getNextPageKey: (state) => (state.keys?.last ?? 0) + 1,
      fetchPage: _fetchGroups,
    );
    _onClearedSub = widget.gridState._dataCache.onCleared.listen((void v) {
      _rowController.refresh();
      _groupController.refresh();
    });
    _onRecomputedSub = widget.gridState._dataCache.onRecomputed.listen(
      (_) => _showRecomputedGroups(),
    );
  }

  /// Takes the recomputed pages where they are, so the list does not scroll
  /// back to its top.
  void _showRecomputedGroups() {
    final keys = _groupController.value.keys;
    if (keys == null) return;
    final pages = widget.gridState._dataCache.pageMap;
    _groupController.value = _groupController.value.copyWith(
      pages: [for (final key in keys) _entries(pages[key]!)],
      hasNextPage: keys.last < _pageCount(),
    );
  }

  List<_GroupedInfiniteEntry<TItem>> _entries(ListResponse<TItem> page) => [
    for (final group in page.groups)
      _GroupedInfiniteEntry<TItem>(group: group, page: page),
  ];

  @override
  void didUpdateWidget(
    covariant ResponsiveGridInfiniteScrollBodyWidget<TItem> oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    final grouped = _isGrouped;
    if (grouped != _grouped) {
      _grouped = grouped;
      _rowController.refresh();
      _groupController.refresh();
    }
  }

  @override
  void dispose() {
    _onClearedSub.cancel();
    _onRecomputedSub.cancel();
    // A load still running must not write to a disposed controller.
    _rowController.cancel();
    _groupController.cancel();
    _rowController.dispose();
    _groupController.dispose();
    super.dispose();
  }

  int _pageCount() {
    final total = widget.gridState._dataCache.totalCount;
    final size = widget.gridState.widget.pageSize;
    if (size <= 0) return 0;
    return (total / size).ceil();
  }

  Future<List<TItem>> _fetchRows(int page) async {
    try {
      final loadId = widget.gridState._loadId;
      final response = await widget.gridState.fetchPage(page, false);
      // A refresh since then owns the controller.
      if (mounted && loadId == widget.gridState._loadId) {
        _rowController.value = _rowController.value.copyWith(
          hasNextPage: page < _pageCount(),
        );
        // More rows are loaded. A refresh notifies for itself.
        if (!widget.gridState._bypassPageCache) {
          widget.gridState.widget.controller?._emit();
        }
      }
      return response.items;
    } catch (_) {
      throw const _PageLoadFailed();
    }
  }

  Future<List<_GroupedInfiniteEntry<TItem>>> _fetchGroups(int page) async {
    try {
      final loadId = widget.gridState._loadId;
      final response = await widget.gridState.fetchPage(page, false);
      // A refresh since then owns the controller.
      if (mounted && loadId == widget.gridState._loadId) {
        _groupController.value = _groupController.value.copyWith(
          hasNextPage: page < _pageCount(),
        );
        // More rows are loaded. A refresh notifies for itself.
        if (!widget.gridState._bypassPageCache) {
          widget.gridState.widget.controller?._emit();
        }
      }
      return _entries(response);
    } catch (_) {
      throw const _PageLoadFailed();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isGrouped) {
      return PagingListener(
        controller: _groupController,
        builder: (context, state, fetchNextPage) =>
            PagedListView<int, _GroupedInfiniteEntry<TItem>>(
                state: state,
                fetchNextPage: fetchNextPage,
                shrinkWrap: false,
                scrollDirection: Axis.vertical,
                padding: EdgeInsets.zero,
                builderDelegate:
                    PagedChildBuilderDelegate<_GroupedInfiniteEntry<TItem>>(
                      firstPageProgressIndicatorBuilder: (_) =>
                          const Center(
                            child: CircularProgressIndicator.adaptive(),
                          ),
                      newPageProgressIndicatorBuilder: (_) => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      ),
                      firstPageErrorIndicatorBuilder: (context) =>
                          _infiniteError(context, fetchNextPage),
                      newPageErrorIndicatorBuilder: (context) =>
                          _infiniteError(context, fetchNextPage),
                      noItemsFoundIndicatorBuilder: (context) =>
                          gridNoRecordsBody(widget.gridState),
                      itemBuilder: (context, entry, index) {
                        return GridGroupSection<TItem>(
                          response: entry.page,
                          group: entry.group,
                          items: entry.page.items,
                          depth: 0,
                          path: '',
                          gridState: widget.gridState,
                          theme: widget.theme,
                        );
                      },
                    ),
              ),
      );
    }

    return PagingListener(
      controller: _rowController,
      builder: (context, state, fetchNextPage) =>
          PagedListView<int, TItem>.separated(
              state: state,
              fetchNextPage: fetchNextPage,
              separatorBuilder: (context, index) => gridRowSeparator(
                context,
                widget.gridState.widget.separatorThickness,
              ),
              shrinkWrap: false,
              scrollDirection: Axis.vertical,
              padding: EdgeInsets.zero,
              builderDelegate: PagedChildBuilderDelegate(
                firstPageProgressIndicatorBuilder: (_) => const Center(
                  child: CircularProgressIndicator.adaptive(),
                ),
                newPageProgressIndicatorBuilder: (_) => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                ),
                firstPageErrorIndicatorBuilder: (context) =>
                    _infiniteError(context, fetchNextPage),
                newPageErrorIndicatorBuilder: (context) =>
                    _infiniteError(context, fetchNextPage),
                noItemsFoundIndicatorBuilder: (context) =>
                    gridNoRecordsBody(widget.gridState),
                itemBuilder: (context, item, index) {
                  return DataGridRowWidget<TItem>(
                    item: item,
                    columns: widget.gridState.layoutColumns,
                    itemTapped: widget.gridState.widget.itemTapped,
                    theme: widget.theme,
                    padding: widget.gridState.widget.contentPaddingOf(
                      ResponsiveDataGridTheme.of(widget.gridState.context),
                    ),
                    gridState: widget.gridState,
                    rowIndex: index,
                  );
                },
              ),
            ),
    );
  }
}
