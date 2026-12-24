part of '../../responsive_data_grid.dart';

class ResponsiveDataGridPagedBodyWidget<TItem extends Object>
    extends StatelessWidget {
  final ResponsiveDataGridState<TItem> gridState;
  final ThemeData theme;
  final bool shrinkWrap;
  final bool neverScroll;

  const ResponsiveDataGridPagedBodyWidget({
    super.key,
    required this.gridState,
    required this.theme,
    this.shrinkWrap = false,
    bool? neverScroll,
  }) : neverScroll = neverScroll ?? shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final pageData = gridState._dataCache.pageMap[gridState.pageNumber];
    if (pageData == null) {
      return gridNoRecordsBody(gridState);
    }
    if (pageData.groups.isNotEmpty) {
      return buildGroups(
        pageData,
        pageData.groups,
        pageData.items,
        nested: false,
        depth: 0,
      );
    }
    return getPage(pageData.items);
  }

  Widget buildGroups(
    ListResponse<TItem> response,
    List<GroupResult> groups,
    List<TItem> items, {
    required bool nested,
    required int depth,
    String path = '',
  }) {
    if (!nested && !shrinkWrap) {
      return CustomScrollView(
        key: const ValueKey('rdg-body-scroll'),
        slivers: [
          for (final group in groups)
            ..._stickyGroupSlivers(
              response: response,
              group: group,
              items: items,
              depth: depth,
              path: path,
            ),
        ],
      );
    }

    // Nested group lists live inside a Column, so they must always shrink-wrap.
    final wrap = nested || shrinkWrap;
    Widget groupAt(int index) {
      return GridGroupSection<TItem>(
        response: response,
        group: groups[index],
        items: items,
        depth: depth,
        path: path,
        gridState: gridState,
        theme: theme,
      );
    }

    Widget groupsList({required bool lockScroll}) {
      return ListView.builder(
        key: nested ? null : const ValueKey('rdg-body-scroll'),
        shrinkWrap: wrap,
        physics: nested || lockScroll
            ? const NeverScrollableScrollPhysics()
            : null,
        itemBuilder: (context, index) => groupAt(index),
        itemCount: groups.length,
      );
    }

    if (nested || !_usesFillChrome) {
      return groupsList(lockScroll: neverScroll);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final occupied = countGroupNodes(groups) + items.length;
        return ColoredBox(
          color: ResponsiveDataGridTheme.of(context).body.background,
          child: groupsList(
            lockScroll: neverScroll || _pageFitsViewport(occupied, constraints),
          ),
        );
      },
    );
  }

  List<Widget> _stickyGroupSlivers({
    required ListResponse<TItem> response,
    required GroupResult group,
    required List<TItem> items,
    required int depth,
    required String path,
  }) {
    final collapsed = gridState.isGroupCollapsed(group, path: path);
    return [
      SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: GridStickyGroupHeaderDelegate(
              height: gridGroupHeaderExtent(
                ResponsiveDataGridTheme.of(gridState.context),
              ),
              child: GridGroupHeader(
                group: group,
                theme: theme,
                depth: depth,
                indent: gridState.widget.groupIndent,
                collapsed: collapsed,
                onToggle: () =>
                    gridState.toggleGroupCollapsed(group, path: path),
              ),
            ),
          ),
          if (!collapsed)
            SliverList.list(
              children: [
                GridGroupSection<TItem>(
                  response: response,
                  group: group,
                  items: items,
                  depth: depth,
                  path: path,
                  gridState: gridState,
                  theme: theme,
                  showHeader: false,
                ),
              ],
            ),
        ],
      ),
    ];
  }

  Widget getPage(List<TItem> items, {bool nested = false}) {
    if (items.isEmpty) {
      return gridNoRecordsBody(gridState);
    }
    final wrap = nested || shrinkWrap;

    final parts = gridState.partitionPageRows(items);
    final top = parts.top;
    final rest = parts.rest;
    final bottom = parts.bottom;

    final spanByColumn = [
      for (final column in gridState.layoutColumns)
        computeRowspans(column, rest),
    ];
    DataGridRowWidget<TItem> rowFor(TItem item, {int? index}) {
      return DataGridRowWidget<TItem>(
        key: ObjectKey(item),
        item: item,
        columns: gridState.layoutColumns,
        itemTapped: gridState.widget.itemTapped,
        theme: theme,
        padding: gridState.widget.contentPaddingOf(
          ResponsiveDataGridTheme.of(gridState.context),
        ),
        gridState: gridState,
        rowIndex: index,
        cellRowspans: index == null
            ? null
            : [
                for (var c = 0; c < spanByColumn.length; c++)
                  index < spanByColumn[c].length ? spanByColumn[c][index] : 1,
              ],
      );
    }

    Widget scroll = _scrollingRows(
      rest,
      wrap: wrap,
      rowFor: rowFor,
      allowReorder: top.isEmpty && bottom.isEmpty,
    );
    if (top.isEmpty && bottom.isEmpty) return scroll;

    final topRows = [for (final item in top) rowFor(item)];
    final bottomRows = [for (final item in bottom) rowFor(item)];
    if (wrap) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [...topRows, scroll, ...bottomRows],
      );
    }
    return Column(
      children: [
        ...topRows,
        Expanded(child: scroll),
        ...bottomRows,
      ],
    );
  }

  Widget _scrollingRows(
    List<TItem> items, {
    required bool wrap,
    required DataGridRowWidget<TItem> Function(TItem item, {int? index}) rowFor,
    bool allowReorder = true,
  }) {
    const scrollKey = ValueKey('rdg-body-scroll');
    final reorder = allowReorder && gridState.canReorderRows;
    final useSticky = !reorder && items.any(gridState.isRowSticky);

    Widget listWith(ScrollPhysics? physics) {
      if (reorder) {
        return ReorderableListView.builder(
          key: scrollKey,
          shrinkWrap: wrap,
          physics: physics,
          padding: EdgeInsets.zero,
          buildDefaultDragHandles: false,
          itemCount: items.length,
          onReorderItem: (from, to) {
            gridState.reorderRow(from, to, adjustForRemoval: false);
          },
          itemBuilder: (context, index) => rowFor(items[index], index: index),
        );
      }
      if (useSticky) {
        return CustomScrollView(
          key: scrollKey,
          shrinkWrap: wrap,
          physics: physics,
          slivers: [
            for (var i = 0; i < items.length; i++)
              // A pinned header has one height, so a row showing its detail
              // or edit bar is not pinned until it closes.
              if (gridState.isRowSticky(items[i]) && !_isOpen(items[i]))
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyRowHeaderDelegate(
                    height: math.max(
                      24 +
                          gridState.widget
                              .contentPaddingOf(
                                ResponsiveDataGridTheme.of(gridState.context),
                              )
                              .vertical,
                      gridState.leadingExtent(
                        ResponsiveDataGridTheme.of(gridState.context),
                      ),
                    ),
                    background: ResponsiveDataGridTheme.of(
                      gridState.context,
                    ).body.background,
                    child: rowFor(items[i], index: i),
                  ),
                )
              else if (gridState.isRowSticky(items[i]))
                SliverToBoxAdapter(
                  key: ObjectKey(items[i]),
                  child: _KeptInView(child: rowFor(items[i], index: i)),
                )
              else
                SliverToBoxAdapter(child: rowFor(items[i], index: i)),
          ],
        );
      }
      return ListView.separated(
        key: scrollKey,
        separatorBuilder: (context, index) =>
            gridRowSeparator(context, gridState.widget.separatorThickness),
        shrinkWrap: wrap,
        scrollDirection: Axis.vertical,
        physics: physics,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        itemBuilder: (context, index) => rowFor(items[index], index: index),
      );
    }

    ScrollPhysics? physicsFor(bool fits) =>
        (neverScroll || fits) ? const NeverScrollableScrollPhysics() : null;

    if (!_usesFillChrome) {
      return listWith(physicsFor(false));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        return ColoredBox(
          color: ResponsiveDataGridTheme.of(context).body.background,
          child: listWith(
            // An open row is taller than the estimate, so never lock it.
            physicsFor(
              !items.any(_isOpen) &&
                  _pageFitsViewport(items.length, constraints),
            ),
          ),
        );
      },
    );
  }

  /// Whether the row shows its detail or an edit bar below its cells.
  bool _isOpen(TItem item) =>
      (gridState.widget.detailBuilder != null &&
          gridState.isRowExpanded(item)) ||
      (gridState.isEditing && gridState.editingItem == item);

  bool get _usesFillChrome => gridState.widget.sizing == GridSizing.fill;

  double get _fillSlot {
    final theme = ResponsiveDataGridTheme.of(gridState.context);
    final rowHeight = gridRowExtent(
      theme: theme,
      contentPadding: gridState.widget.contentPaddingOf(theme),
      rowSpacing: gridState.widget.rowSpacingOf(theme),
      leadingExtent: gridState.leadingExtent(theme),
    );
    return rowHeight + gridState.widget.separatorThicknessOf(theme);
  }

  bool _pageFitsViewport(int realCount, BoxConstraints constraints) {
    if (!constraints.hasBoundedHeight || !constraints.maxHeight.isFinite) {
      return true;
    }
    final slot = _fillSlot;
    if (slot <= 0) return true;
    return realCount * slot <= constraints.maxHeight + 0.5;
  }
}

class _StickyRowHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;
  final Color background;

  _StickyRowHeaderDelegate({
    required this.child,
    required this.height,
    required this.background,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(color: background, child: child);
  }

  @override
  bool shouldRebuild(covariant _StickyRowHeaderDelegate oldDelegate) {
    return child != oldDelegate.child ||
        height != oldDelegate.height ||
        background != oldDelegate.background;
  }
}

/// Scrolls back to a sticky row that stops being pinned: it was stuck at the
/// top, and its own place may be above the viewport.
class _KeptInView extends StatefulWidget {
  final Widget child;

  const _KeptInView({required this.child});

  @override
  State<_KeptInView> createState() => _KeptInViewState();
}

class _KeptInViewState extends State<_KeptInView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only the body moves: walking every ancestor would also pull a fixed
      // grid back to its first column.
      Scrollable.of(context, axis: Axis.vertical).position.ensureVisible(
        context.findRenderObject()!,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
