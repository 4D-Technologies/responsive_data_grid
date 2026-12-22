part of '../responsive_data_grid.dart';

/// Layout numbers for one grid table so header, body, and footer share a
/// single non-wrapping row.
class GridTableLayout extends InheritedWidget {
  final double contentWidth;
  final List<double> columnWidths;
  final int frozenCount;
  final List<int> stickyIndexes;
  final double detailGutter;

  /// Fires after the horizontal viewport changes size. The scroll position
  /// only notifies when it scrolls, and a build reads it from before layout.
  final Listenable? viewportChanges;

  const GridTableLayout({
    super.key,
    required this.contentWidth,
    this.columnWidths = const [],
    this.frozenCount = 0,
    this.stickyIndexes = const [],
    this.detailGutter = 0,
    this.viewportChanges,
    required super.child,
  });

  static GridTableLayout? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GridTableLayout>();
  }

  static GridTableLayout of(BuildContext context) {
    final layout = maybeOf(context);
    assert(layout != null, 'GridTableLayout not found in context');
    return layout!;
  }

  @override
  bool updateShouldNotify(GridTableLayout oldWidget) {
    return contentWidth != oldWidget.contentWidth ||
        frozenCount != oldWidget.frozenCount ||
        !_sameInts(stickyIndexes, oldWidget.stickyIndexes) ||
        detailGutter != oldWidget.detailGutter ||
        !_sameWidths(columnWidths, oldWidget.columnWidths);
  }

  static bool _sameWidths(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameInts(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

Listenable _scrollAndViewport(BuildContext context, ScrollPosition position) {
  return Listenable.merge([
    position,
    GridTableLayout.maybeOf(context)?.viewportChanges,
  ]);
}

double clampGridHeight(
  double height, {
  double? minHeight,
  double? maxHeight,
  double floor = 80,
}) {
  if (minHeight != null &&
      maxHeight != null &&
      minHeight > maxHeight) {
    return maxHeight;
  }
  final lower = minHeight ?? floor;
  var next = height;
  if (next < lower) next = lower;
  if (maxHeight != null && next > maxHeight) next = maxHeight;
  return next;
}

double _textBlockHeight(TextStyle style, {double fallback = 14}) {
  final size = style.fontSize ?? fallback;
  final height = style.height ?? 1.2;
  return size * height;
}

/// Estimated body-row height from theme, [contentPadding], and [rowSpacing].
double gridRowExtent({
  required ResponsiveDataGridTheme theme,
  required EdgeInsets contentPadding,
  required double rowSpacing,
  double leadingExtent = 0,
}) {
  final padding = theme.resolvePadding(contentPadding);
  final text = _textBlockHeight(theme.body.textStyle);
  return math.max(
    math.max(32, leadingExtent),
    text + padding.vertical + rowSpacing,
  );
}

double gridHeaderExtent({
  required ResponsiveDataGridTheme theme,
  bool stacked = false,
}) {
  final padding = theme.resolvePadding(theme.header.cellPadding);
  final text = _textBlockHeight(theme.header.textStyle);
  final row =
      math.max(text, theme.header.actionExtent) +
      padding.vertical +
      theme.chrome.borderWidth;
  return stacked ? row + 32 : row;
}

double gridFilterRowExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.filterRow.padding);
  return theme.filterRow.editorHeight +
      padding.vertical +
      theme.chrome.borderWidth;
}

double gridPagerExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.pager.padding);
  return theme.pager.buttonExtent +
      padding.vertical +
      theme.chrome.borderWidth;
}

double gridTitleExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.title.padding);
  return math.max(
        theme.title.actionExtent,
        _textBlockHeight(theme.title.textStyle),
      ) +
      padding.vertical;
}

double gridToolbarExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.toolbar.padding);
  return theme.toolbar.searchHeight +
      padding.vertical +
      theme.chrome.borderWidth;
}

double gridGroupChooserExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.groupPanel.padding);
  return theme.groupPanel.iconSize +
      padding.vertical +
      theme.chrome.borderWidth;
}

double gridGroupHeaderExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.groupHeader.padding);
  return theme.groupHeader.iconExtent + padding.vertical;
}

double gridGroupFooterExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.groupFooter.padding);
  return _textBlockHeight(theme.groupFooter.textStyle, fallback: 12) +
      padding.vertical;
}

double gridAggregatesFooterExtent(ResponsiveDataGridTheme theme) {
  final padding = theme.resolvePadding(theme.pager.padding);
  return 3 +
      _textBlockHeight(theme.pager.textStyle, fallback: 12) +
      padding.vertical +
      theme.chrome.borderWidth;
}

int countGroupNodes(Iterable<GroupResult> groups) {
  var n = 0;
  for (final group in groups) {
    n += 1 + countGroupNodes(group.subGroups);
  }
  return n;
}

/// Minimum height of one page of rows plus header, filter, groups, footers,
/// pager, and padding. An explicit [minHeight] from the caller wins.
double computeGridMinHeight({
  required int pageSize,
  required double rowExtent,
  required double headerExtent,
  double filterRowExtent = 0,
  double pagerExtent = 0,
  double titleExtent = 0,
  double toolbarExtent = 0,
  double groupChooserExtent = 0,
  double groupHeaderExtent = 0,
  int groupHeaderCount = 0,
  double groupFooterExtent = 0,
  int groupFooterCount = 0,
  double aggregatesFooterExtent = 0,
  double paddingVertical = 0,
  double resizeHandleExtent = 0,
  double separatorExtent = 0,
  double? minHeight,
}) {
  if (minHeight != null) return minHeight;
  final rows = math.max(pageSize, 0);
  return rows * rowExtent +
      math.max(rows - 1, 0) * separatorExtent +
      headerExtent +
      filterRowExtent +
      pagerExtent +
      titleExtent +
      toolbarExtent +
      groupChooserExtent +
      groupHeaderExtent * groupHeaderCount +
      groupFooterExtent * groupFooterCount +
      aggregatesFooterExtent +
      paddingVertical +
      resizeHandleExtent;
}

double gridMinHeightFromTheme({
  required ResponsiveDataGridTheme theme,
  required int pageSize,
  required EdgeInsets contentPadding,
  required double rowSpacing,
  required EdgeInsets padding,
  double leadingExtent = 0,
  bool hasTitle = false,
  bool hasToolbar = false,
  bool hasGroupChooser = false,
  bool hasFilterRow = false,
  bool hasPager = false,
  bool hasAggregatesFooter = false,
  bool hasStackedHeaders = false,
  bool resizable = false,
  int groupHeaderCount = 0,
  int groupFooterCount = 0,
  double separatorExtent = 0,
  double? minHeight,
}) {
  return computeGridMinHeight(
    pageSize: pageSize,
    rowExtent: gridRowExtent(
      theme: theme,
      contentPadding: contentPadding,
      rowSpacing: rowSpacing,
      leadingExtent: leadingExtent,
    ),
    headerExtent: gridHeaderExtent(theme: theme, stacked: hasStackedHeaders),
    filterRowExtent: hasFilterRow ? gridFilterRowExtent(theme) : 0,
    pagerExtent: hasPager ? gridPagerExtent(theme) : 0,
    titleExtent: hasTitle ? gridTitleExtent(theme) : 0,
    toolbarExtent: hasToolbar ? gridToolbarExtent(theme) : 0,
    groupChooserExtent: hasGroupChooser ? gridGroupChooserExtent(theme) : 0,
    groupHeaderExtent: gridGroupHeaderExtent(theme),
    groupHeaderCount: groupHeaderCount,
    groupFooterExtent: gridGroupFooterExtent(theme),
    groupFooterCount: groupFooterCount,
    aggregatesFooterExtent: hasAggregatesFooter
        ? gridAggregatesFooterExtent(theme)
        : 0,
    paddingVertical: padding.vertical,
    resizeHandleExtent: resizable ? theme.chrome.resizeHandleHeight : 0,
    separatorExtent: separatorExtent,
    minHeight: minHeight,
  );
}

/// Vertical size of the grid host for fill, shrink-wrap, infinite-scroll
/// bounds, and the legacy auto/fixed modes.
double? resolveGridHostHeight({
  required GridSizing sizing,
  required PagingMode pagingMode,
  required double? explicitHeight,
  required double? parentMaxHeight,
  required double minContent,
  required double? minHeight,
  required double? maxHeight,
  required bool resizable,
  double? resizedHeight,
}) {
  final parentMax =
      parentMaxHeight != null && parentMaxHeight.isFinite
          ? parentMaxHeight
          : null;

  if (pagingMode == PagingMode.infiniteScroll) {
    final floor = minHeight ?? minContent;
    final preferred =
        resizedHeight ?? explicitHeight ?? parentMax ?? floor;
    return clampGridHeight(
      preferred,
      minHeight: floor,
      maxHeight: maxHeight,
    );
  }

  if (resizable) {
    final floor = minHeight ??
        (sizing == GridSizing.fill ? minContent : null);
    return clampGridHeight(
      resizedHeight ?? explicitHeight ?? parentMax ?? 400,
      minHeight: floor,
      maxHeight: maxHeight,
    );
  }

  switch (sizing) {
    case GridSizing.shrinkWrap:
      return null;
    case GridSizing.fill:
      final floor = minHeight ?? minContent;
      if (parentMax != null) return math.max(parentMax, floor);
      return floor;
    case GridSizing.auto:
      return explicitHeight ?? parentMax;
  }
}

List<int> computeRowspans<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  List<TItem> items,
) {
  if (items.isEmpty) return const [];
  final spans = List<int>.filled(items.length, 1);
  if (column.rowspanFor != null) {
    for (var i = 0; i < items.length; i++) {
      if (spans[i] == 0) continue;
      var length = column.rowspanFor!(items[i], i);
      if (length < 1) length = 1;
      if (i + length > items.length) length = items.length - i;
      spans[i] = length;
      for (var k = 1; k < length; k++) {
        spans[i + k] = 0;
      }
    }
    return spans;
  }
  if (!column.rowspan) return spans;
  var i = 0;
  while (i < items.length) {
    final value = column.getFormattedValue(items[i]);
    if (value == null || value.isEmpty) {
      i++;
      continue;
    }
    var j = i + 1;
    while (j < items.length &&
        column.getFormattedValue(items[j]) == value) {
      j++;
    }
    spans[i] = j - i;
    for (var k = i + 1; k < j; k++) {
      spans[k] = 0;
    }
    i = j;
  }
  return spans;
}

double clampColumnWidth(double width, double? minWidth, double? maxWidth) {
  var next = width;
  if (minWidth != null && next < minWidth) next = minWidth;
  if (maxWidth != null && next > maxWidth) next = maxWidth;
  return next;
}

/// Grow or shrink [widths] so they sum to [viewport], honoring min/max.
List<double> fitWidthsToViewport({
  required List<double> widths,
  required List<double?> minWidths,
  required List<double?> maxWidths,
  required double viewport,
}) {
  if (widths.isEmpty || viewport <= 0) return List<double>.of(widths);
  final next = [
    for (var i = 0; i < widths.length; i++)
      clampColumnWidth(widths[i], minWidths[i], maxWidths[i]),
  ];
  for (var pass = 0; pass < 16; pass++) {
    final sum = next.fold<double>(0, (a, b) => a + b);
    final remaining = viewport - sum;
    if (remaining.abs() < 0.01) break;
    final flexible = <int>[];
    for (var i = 0; i < next.length; i++) {
      if (remaining > 0) {
        final max = maxWidths[i];
        if (max == null || next[i] < max - 0.01) flexible.add(i);
      } else {
        final min = minWidths[i];
        if (min == null || next[i] > min + 0.01) flexible.add(i);
      }
    }
    if (flexible.isEmpty) break;
    final share = remaining / flexible.length;
    for (final i in flexible) {
      next[i] = clampColumnWidth(next[i] + share, minWidths[i], maxWidths[i]);
    }
  }
  return next;
}

List<double> gridColumnPixelWidths<TItem extends Object>({
  required List<GridColumn<TItem, dynamic>> columns,
  required double contentWidth,
  required int totalSegments,
  required double screenWidth,
  GridLayoutMode layoutMode = GridLayoutMode.fixed,
}) {
  if (columns.isEmpty) return const [];
  if (layoutMode == GridLayoutMode.responsive) {
    return _responsiveWidths(
      columns: columns,
      viewport: contentWidth,
      totalSegments: totalSegments,
      screenWidth: screenWidth,
    );
  }
  final segments = [
    for (final column in columns) gridColumnSegments(column, screenWidth),
  ];
  final used = segments.fold<int>(0, (sum, value) => sum + value);
  final denom = used <= 0 ? totalSegments : used;
  return [
    for (var i = 0; i < columns.length; i++)
      clampColumnWidth(
        columns[i].width ?? contentWidth * segments[i] / denom,
        columns[i].minWidth,
        columns[i].maxWidth,
      ),
  ];
}

/// Widths that always sum to [viewport]. Columns with a pixel width keep it
/// and the others share the rest by segments. Those never drop below half
/// their Bootstrap share; past that, every column scales down. Filling the
/// width wins over `minWidth` and `maxWidth`.
List<double> _responsiveWidths<TItem extends Object>({
  required List<GridColumn<TItem, dynamic>> columns,
  required double viewport,
  required int totalSegments,
  required double screenWidth,
}) {
  var pixels = 0.0;
  var used = 0;
  for (final column in columns) {
    if (column.width != null) {
      pixels += column.width!;
    } else {
      used += gridColumnSegments(column, screenWidth);
    }
  }
  final share = used == 0
      ? 0.0
      : viewport * used / math.max(totalSegments, used);
  final rest = math.max(viewport - pixels, share / 2);
  final fitted = fitWidthsToViewport(
    widths: _scaleTo([
      for (final column in columns)
        column.width ??
            (used == 0
                ? 0.0
                : rest * gridColumnSegments(column, screenWidth) / used),
    ], viewport),
    minWidths: [for (final column in columns) column.minWidth ?? 0],
    maxWidths: [for (final column in columns) column.maxWidth],
    viewport: viewport,
  );
  return _scaleTo(fitted, viewport);
}

List<double> _scaleTo(List<double> widths, double viewport) {
  final sum = widths.fold<double>(0, (a, b) => a + b);
  if (sum <= 0 || sum == viewport) return widths;
  return [for (final width in widths) width * viewport / sum];
}

class GridTableRow extends StatelessWidget {
  final List<Widget>? cells;
  final Widget Function(int index)? cellBuilder;
  final int? cellCount;
  final List<double> widths;
  final int frozenCount;
  final Color? frozenBackground;
  final Decoration? frozenDecoration;
  final Widget? leading;
  final List<int>? stickyIndexes;
  final int Function(int index)? cellColspan;

  const GridTableRow({
    super.key,
    this.cells,
    this.cellBuilder,
    this.cellCount,
    required this.widths,
    this.frozenCount = 0,
    this.frozenBackground,
    this.frozenDecoration,
    this.leading,
    this.stickyIndexes,
    this.cellColspan,
  });

  static const double overscan = 120;

  int get _count => cellCount ?? cells?.length ?? 0;

  Widget _cell(int index) {
    if (cellBuilder != null) return cellBuilder!(index);
    return cells![index];
  }

  Widget _frozenChrome(BuildContext context, Widget child) {
    if (frozenDecoration != null) {
      child = DecoratedBox(decoration: frozenDecoration!, child: child);
    }
    child = ColoredBox(
      color: frozenBackground ?? const Color(0x00000000),
      child: child,
    );
    final overlay = ResponsiveDataGridTheme.of(context).chrome.frozenOverlay;
    if (overlay.a == 0) return child;
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(color: overlay, blurRadius: 6, offset: const Offset(2, 0)),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gutter = GridTableLayout.maybeOf(context)?.detailGutter ?? 0;
    final frozenWidth = widths
        .take(frozenCount)
        .fold<double>(0, (sum, width) => sum + width);
    final pinnedWidth = gutter + frozenWidth;
    final sticky = [
      for (final index
          in stickyIndexes ??
              GridTableLayout.maybeOf(context)?.stickyIndexes ??
              const <int>[])
        if (index >= frozenCount && index < _count) index,
    ];
    final stickySet = sticky.toSet();
    final scrolling = _scrollingRow(context, pinnedWidth, stickySet);
    if (frozenCount <= 0 && sticky.isEmpty && gutter <= 0) {
      return scrolling;
    }
    final textDirection = Directionality.of(context);
    final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);

    List<double> extras() {
      if (scrollable == null || !scrollable.position.hasContentDimensions) {
        return List<double>.filled(sticky.length, 0);
      }
      return stickyExtras(
        indexes: sticky,
        widths: widths,
        pixels: scrollable.position.pixels,
        viewport: scrollable.position.viewportDimension,
        frozenWidth: pinnedWidth,
      );
    }

    Widget stackFor(List<double> extras) {
      return Stack(
        children: [
          scrolling,
          if (frozenCount > 0 || gutter > 0)
            Positioned.directional(
              textDirection: textDirection,
              start: 0,
              top: 0,
              bottom: 0,
              child: PinToHorizontalViewport(
                child: _frozenChrome(
                  context,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (gutter > 0)
                        SizedBox(
                          width: gutter,
                          child: leading ?? const SizedBox.shrink(),
                        ),
                      ..._frozenCells(),
                    ],
                  ),
                ),
              ),
            ),
          for (var i = 0; i < sticky.length; i++)
            Positioned.directional(
              textDirection: textDirection,
              start: _naturalStart(sticky[i]),
              top: 0,
              bottom: 0,
              child: Transform.translate(
                offset: Offset(
                  textDirection == TextDirection.rtl ? -extras[i] : extras[i],
                  0,
                ),
                child: _frozenChrome(
                  context,
                  SizedBox(
                    width: sticky[i] < widths.length ? widths[sticky[i]] : 0,
                    child: _cell(sticky[i]),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    if (scrollable == null) return stackFor(extras());
    return AnimatedBuilder(
      animation: _scrollAndViewport(context, scrollable.position),
      builder: (context, _) => stackFor(extras()),
    );
  }

  double _naturalStart(int index) {
    var x = 0.0;
    for (var i = 0; i < index && i < widths.length; i++) {
      x += widths[i];
    }
    return x;
  }

  Widget _scrollingRow(
    BuildContext context,
    double frozenWidth,
    Set<int> sticky,
  ) {
    final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);
    final position = scrollable?.position;
    if (scrollable == null ||
        position == null ||
        cellBuilder == null ||
        !position.hasContentDimensions ||
        axisDirectionToAxis(scrollable.axisDirection) != Axis.horizontal ||
        Directionality.of(context) == TextDirection.rtl ||
        cellColspan != null) {
      return _fullScrollingRow(frozenWidth, sticky);
    }
    final totalWidth = widths.fold<double>(0, (sum, width) => sum + width);
    return AnimatedBuilder(
      animation: _scrollAndViewport(context, position),
      builder: (context, _) {
        if (!position.hasContentDimensions || position.maxScrollExtent <= 0.5) {
          return _fullScrollingRow(frozenWidth, sticky);
        }
        final viewport = position.viewportDimension;
        if (totalWidth <= viewport + overscan * 2) {
          return _fullScrollingRow(frozenWidth, sticky);
        }
        return _virtualScrollingRow(
          frozenWidth,
          sticky,
          position.pixels,
          viewport,
        );
      },
    );
  }

  List<Widget> _frozenCells() {
    final cells = <Widget>[];
    var i = 0;
    while (i < frozenCount && i < _count) {
      var span = _colspanAt(i);
      if (i + span > frozenCount) span = frozenCount - i;
      if (span < 1) span = 1;
      cells.add(SizedBox(width: _spanWidth(i, span), child: _cell(i)));
      i += span;
    }
    return cells;
  }

  int _colspanAt(int index) {
    final span = cellColspan?.call(index) ?? 1;
    if (span < 1) return 1;
    final remaining = _count - index;
    return span > remaining ? remaining : span;
  }

  double _spanWidth(int index, int span) {
    var width = 0.0;
    for (var i = 0; i < span && index + i < widths.length; i++) {
      width += widths[index + i];
    }
    return width;
  }

  Widget _fullScrollingRow(double frozenWidth, Set<int> sticky) {
    final children = <Widget>[
      if (frozenWidth > 0) SizedBox(width: frozenWidth),
    ];
    var i = frozenCount;
    while (i < _count) {
      final span = _colspanAt(i);
      children.add(
        SizedBox(
          width: _spanWidth(i, span),
          child: sticky.contains(i)
              ? Opacity(opacity: 0, child: _cell(i))
              : _cell(i),
        ),
      );
      i += span;
    }
    return Row(mainAxisSize: MainAxisSize.min, children: children);
  }

  Widget _virtualScrollingRow(
    double frozenWidth,
    Set<int> sticky,
    double pixels,
    double viewport,
  ) {
    final start = pixels - overscan;
    final end = pixels + viewport + overscan;
    var x = frozenWidth;
    final children = <Widget>[
      if (frozenWidth > 0) SizedBox(width: frozenWidth),
    ];
    var gap = 0.0;
    for (var i = frozenCount; i < _count; i++) {
      final width = i < widths.length ? widths[i] : 0.0;
      final cellStart = x;
      final cellEnd = x + width;
      x += width;
      if (sticky.contains(i) || cellEnd < start || cellStart > end) {
        gap += width;
        continue;
      }
      if (gap > 0) {
        children.add(SizedBox(width: gap));
        gap = 0;
      }
      children.add(SizedBox(width: width, child: _cell(i)));
    }
    if (gap > 0) children.add(SizedBox(width: gap));
    return Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}

int gridColumnSegments<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  double screenWidth,
) {
  int? value;
  if (screenWidth >= 1600) {
    value =
        column.xlCols ??
        column.largeCols ??
        column.mediumCols ??
        column.smallCols ??
        column.xsCols;
  } else if (screenWidth >= 1200) {
    value =
        column.xlCols ??
        column.largeCols ??
        column.mediumCols ??
        column.smallCols ??
        column.xsCols;
  } else if (screenWidth >= 992) {
    value =
        column.largeCols ??
        column.mediumCols ??
        column.smallCols ??
        column.xsCols;
  } else if (screenWidth >= 768) {
    value = column.mediumCols ?? column.smallCols ?? column.xsCols;
  } else if (screenWidth >= 576) {
    value = column.smallCols ?? column.xsCols;
  } else {
    value = column.xsCols;
  }
  return value ?? 12;
}

({double contentWidth, int totalSegments})
gridTableMetrics<TItem extends Object>({
  required List<GridColumn<TItem, dynamic>> columns,
  required double viewportWidth,
  required int reactiveSegments,
  required double screenWidth,
  GridLayoutMode layoutMode = GridLayoutMode.fixed,
}) {
  if (layoutMode == GridLayoutMode.responsive) {
    return (contentWidth: viewportWidth, totalSegments: reactiveSegments);
  }
  var used = 0;
  for (final column in columns) {
    used += gridColumnSegments(column, screenWidth);
  }
  if (used <= 0) used = reactiveSegments;
  if (used <= reactiveSegments) {
    return (contentWidth: viewportWidth, totalSegments: reactiveSegments);
  }
  return (
    contentWidth: viewportWidth * used / reactiveSegments,
    totalSegments: used,
  );
}

/// Keeps [child] in the horizontal viewport while its ancestors scroll.
///
/// Group titles and full-width aggregate labels live inside the table's
/// horizontal scroll so they stay as wide as the columns. Translating by the
/// current scroll offset pins the label without breaking column alignment.
class PinToHorizontalViewport extends StatelessWidget {
  final Widget child;

  const PinToHorizontalViewport({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);
    if (scrollable == null) {
      return child;
    }

    return AnimatedBuilder(
      animation: _scrollAndViewport(context, scrollable.position),
      builder: (context, child) {
        final offset = scrollable.position.pixels;
        final dx = Directionality.of(context) == TextDirection.rtl
            ? -offset
            : offset;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: child,
    );
  }
}

double _widthsBefore(List<double> widths, int index) {
  var x = 0.0;
  for (var i = 0; i < index && i < widths.length; i++) {
    x += widths[i];
  }
  return x;
}

/// Per-column translate so sticky columns stack at the start or end instead
/// of covering each other. A column fully past the trailing edge stays off
/// screen until it enters view (CSS-sticky, not pulled in).
List<double> stickyExtras({
  required List<int> indexes,
  required List<double> widths,
  required double pixels,
  required double viewport,
  required double frozenWidth,
}) {
  if (indexes.isEmpty) return const [];
  final extras = List<double>.filled(indexes.length, 0);
  final startPinned = List<bool>.filled(indexes.length, false);
  var startInset = frozenWidth;
  for (var i = 0; i < indexes.length; i++) {
    final index = indexes[i];
    final width = index < widths.length ? widths[index] : 0.0;
    final visualStart = _widthsBefore(widths, index) - pixels;
    if (visualStart < startInset) {
      extras[i] = startInset - visualStart;
      startPinned[i] = true;
      startInset += width;
    }
  }
  var endInset = 0.0;
  for (var i = indexes.length - 1; i >= 0; i--) {
    if (startPinned[i]) continue;
    final index = indexes[i];
    final width = index < widths.length ? widths[index] : 0.0;
    final visualStart = _widthsBefore(widths, index) - pixels;
    final visualEnd = visualStart + width;
    final endLimit = viewport - endInset;
    if (visualStart < endLimit && visualEnd > endLimit) {
      extras[i] = endLimit - width - visualStart;
      endInset += width;
    }
  }
  return extras;
}
