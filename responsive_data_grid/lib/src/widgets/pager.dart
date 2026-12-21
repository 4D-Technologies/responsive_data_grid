part of '../../responsive_data_grid.dart';

/// Visible page numbers for a compact pager. `null` is an ellipsis slot.
List<int?> compactPagerPages({
  required int pageCount,
  required int currentPage,
  required int maxSlots,
}) {
  if (pageCount <= 0 || maxSlots <= 0) return const [];
  final current = currentPage < 1
      ? 1
      : (currentPage > pageCount ? pageCount : currentPage);
  if (pageCount <= maxSlots) {
    return [for (var i = 1; i <= pageCount; i++) i];
  }
  if (maxSlots == 1) return [current];
  if (maxSlots == 2) return [1, pageCount];

  final selected = <int>{1, pageCount, current};

  bool fits() {
    final sorted = selected.toList()..sort();
    var length = sorted.length;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] - sorted[i - 1] > 1) length++;
    }
    return length <= maxSlots;
  }

  var offset = 1;
  while (true) {
    var added = false;
    final left = current - offset;
    final right = current + offset;
    if (left >= 1) {
      selected.add(left);
      if (!fits()) {
        selected.remove(left);
      } else {
        added = true;
      }
    }
    if (right <= pageCount) {
      selected.add(right);
      if (!fits()) {
        selected.remove(right);
      } else {
        added = true;
      }
    }
    if (!added) break;
    offset++;
  }

  final sorted = selected.toList()..sort();
  final result = <int?>[];
  for (var i = 0; i < sorted.length; i++) {
    if (i > 0 && sorted[i] - sorted[i - 1] > 1) {
      result.add(null);
    }
    result.add(sorted[i]);
  }
  while (result.length > maxSlots) {
    final ellipsisAt = result.lastIndexOf(null);
    if (ellipsisAt == -1) break;
    result.removeAt(ellipsisAt);
  }
  if (result.length > maxSlots) {
    if (maxSlots == 1) return [current];
    if (maxSlots == 2) return [1, pageCount];
    return [current];
  }
  return result;
}

String pagerRangeLabel({
  required int pageNumber,
  required int pageSize,
  required int totalCount,
}) {
  if (totalCount <= 0 || pageSize <= 0) return '0–0 of 0';
  final start = (pageNumber - 1) * pageSize + 1;
  final end = math.min(pageNumber * pageSize, totalCount);
  return GridLocalizations.en.pagerRange(
    start: start,
    end: end,
    total: totalCount,
  );
}

int pagerPageCount({required int totalCount, required int pageSize}) {
  if (totalCount <= 0 || pageSize <= 0) return 0;
  return (totalCount / pageSize).ceil();
}

class PagerWidget extends StatelessWidget {
  final int totalCount;
  final int pageNumber;
  final int pageSize;
  final List<int> pageSizeOptions;
  final FutureOr<void> Function(int pageNumber) setPage;
  final FutureOr<void> Function(int pageSize)? setPageSize;
  final ThemeData theme;

  const PagerWidget({
    super.key,
    required this.pageNumber,
    required this.totalCount,
    required this.pageSize,
    this.pageSizeOptions = const [10, 25, 50, 100],
    required this.setPage,
    this.setPageSize,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final pageCount = pagerPageCount(
      totalCount: totalCount,
      pageSize: pageSize,
    );
    // A page number past the count keeps the arrows, as the way back.
    final onePage = pageCount <= 1 && pageNumber <= 1;
    // With one page, only a smaller page size can change anything.
    if (onePage &&
        (pageSizeOptions.isEmpty ||
            totalCount <= pageSizeOptions.reduce(math.min))) {
      return const SizedBox.shrink();
    }
    // No pages at all still leaves page 1 to go back to.
    final atStart = pageNumber <= 1;
    final atEnd = pageCount <= 0 || pageNumber >= pageCount;
    // Past the count, one page back is the last page.
    final previous = math.max(1, math.min(pageCount, pageNumber - 1));
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final l10n = GridLocalizations.of(context);
    final sizes = {...pageSizeOptions, pageSize}.toList()..sort();
    final showPageSize = setPageSize != null && sizes.length > 1;

    return Focus(
      key: const ValueKey('rdg-pager'),
      autofocus: false,
      // With one page there is nothing to focus.
      canRequestFocus: !onePage,
      onKeyEvent: (node, event) {
        // Keys also bubble up from the page-size picker.
        if (onePage || event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          if (!atStart) setPage(previous);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          if (!atEnd) setPage(pageNumber + 1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.home) {
          if (!atStart) setPage(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.end) {
          if (!atEnd) setPage(pageCount);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return GestureDetector(
            onTap: () => Focus.of(context).requestFocus(),
            child: IconTheme(
        data: IconThemeData(
          color: gridTheme.pager.iconColor,
          size: gridTheme.pager.iconSize,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: gridTheme.pager.background,
            border: Border(
              top: BorderSide(
                color: focused
                    ? gridTheme.header.sortActiveColor
                    : gridTheme.chrome.borderColor,
                width: focused ? gridTheme.chrome.borderWidth + 1 : gridTheme.chrome.borderWidth,
              ),
            ),
          ),
          child: Padding(
            padding: gridTheme.resolvePadding(gridTheme.pager.padding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final iconExtent = gridTheme.pager.buttonExtent;
                final pageExtent = gridTheme.pager.buttonExtent;
                final rangeLabel = totalCount <= 0 || pageSize <= 0
                    ? l10n.pagerRange(start: 0, end: 0, total: 0)
                    : l10n.pagerRange(
                        start: (pageNumber - 1) * pageSize + 1,
                        end: math.min(pageNumber * pageSize, totalCount),
                        total: totalCount,
                      );
                final textStyle = gridTheme.pager.textStyle.copyWith(
                  color: gridTheme.pager.foreground,
                );
                // As Text draws it, with the platform's bold text setting.
                var drawn = DefaultTextStyle.of(context).style.merge(textStyle);
                if (MediaQuery.boldTextOf(context)) {
                  drawn = drawn.copyWith(fontWeight: FontWeight.bold);
                }
                double textWidth(String text) {
                  final painter = TextPainter(
                    text: TextSpan(text: text, style: drawn),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout();
                  final width = painter.width;
                  painter.dispose();
                  return width;
                }

                // Everything but the page numbers: four arrows, the range and
                // the picker (8 of gap, 16 of arrow, its number). Without room
                // for one page number too, only the ways to step and the range
                // stay.
                final fixedWidth =
                    iconExtent * 4 +
                    textWidth(rangeLabel) +
                    (showPageSize ? 24 + textWidth('$pageSize') : 0);
                final compact =
                    !onePage && constraints.maxWidth < fixedWidth + pageExtent;
                final maxSlots = math.max(
                  1,
                  (constraints.maxWidth - fixedWidth) ~/ pageExtent,
                );
                final range = Text(rangeLabel, maxLines: 1, style: textStyle);
                final pages = compactPagerPages(
                  pageCount: pageCount,
                  currentPage: pageNumber,
                  maxSlots: maxSlots,
                );

                return Row(
                  children: [
                    if (!onePage) ...[
                      if (!compact)
                        GridChromeIconButton(
                          tooltip: l10n.firstPage,
                          onPressed: atStart ? null : () => setPage(1),
                          icon: Icon(gridTheme.pager.firstIcon),
                          color: gridTheme.pager.iconColor,
                          disabledColor: gridTheme.pager.disabledIconColor,
                          size: gridTheme.pager.iconSize,
                          extent: iconExtent,
                        ),
                      GridChromeIconButton(
                        tooltip: l10n.previousPage,
                        onPressed: atStart
                            ? null
                            : () => setPage(previous),
                        icon: Icon(gridTheme.pager.previousIcon),
                        color: gridTheme.pager.iconColor,
                        disabledColor: gridTheme.pager.disabledIconColor,
                        size: gridTheme.pager.iconSize,
                        extent: iconExtent,
                      ),
                      if (!compact)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final page in pages)
                                  if (page == null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: Text(
                                        '…',
                                        style: gridTheme.pager.textStyle.copyWith(
                                          color: gridTheme.pager.foreground,
                                        ),
                                      ),
                                    )
                                  else
                                    _PagerPageButton(
                                      page: page,
                                      selected: page == pageNumber,
                                      gridTheme: gridTheme,
                                      onPressed: page == pageNumber
                                          ? null
                                          : () => setPage(page),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      GridChromeIconButton(
                        tooltip: l10n.nextPage,
                        onPressed: atEnd
                            ? null
                            : () => setPage(math.min(pageCount, pageNumber + 1)),
                        icon: Icon(gridTheme.pager.nextIcon),
                        color: gridTheme.pager.iconColor,
                        disabledColor: gridTheme.pager.disabledIconColor,
                        size: gridTheme.pager.iconSize,
                        extent: iconExtent,
                      ),
                      if (!compact)
                        GridChromeIconButton(
                          tooltip: l10n.lastPage,
                          onPressed: atEnd ? null : () => setPage(pageCount),
                          icon: Icon(gridTheme.pager.lastIcon),
                          color: gridTheme.pager.iconColor,
                          disabledColor: gridTheme.pager.disabledIconColor,
                          size: gridTheme.pager.iconSize,
                          extent: iconExtent,
                        ),
                    ],
                    // Alone or compact, the range takes the rest and sits at
                    // the end. It shrinks before it loses any of itself.
                    if (onePage || compact)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: range,
                        ),
                      )
                    else
                      range,
                    if (showPageSize) ...[
                      const SizedBox(width: 8),
                      PopupMenuButton<int>(
                        key: const ValueKey('rdg-pager-page-size'),
                        tooltip: l10n.pageSize,
                        enabled: setPageSize != null,
                        initialValue: pageSize,
                        onSelected: setPageSize,
                        // No side padding: the arrow takes that room, so a
                        // narrow pager is no wider than with the number alone.
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$pageSize',
                                style: gridTheme.pager.textStyle.copyWith(
                                  color: gridTheme.pager.foreground,
                                ),
                              ),
                              // Without it the number reads as a stray one.
                              // The number's colour, not the buttons'.
                              Icon(
                                Icons.arrow_drop_down,
                                size: 16,
                                color: gridTheme.pager.foreground,
                              ),
                            ],
                          ),
                        ),
                        itemBuilder: (context) => [
                          for (final size in sizes)
                            PopupMenuItem<int>(
                              value: size,
                              child: Text('$size'),
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
            ),
          );
      },
      ),
    );
  }
}

class _PagerPageButton extends StatelessWidget {
  final int page;
  final bool selected;
  final ResponsiveDataGridTheme gridTheme;
  final VoidCallback? onPressed;

  const _PagerPageButton({
    required this.page,
    required this.selected,
    required this.gridTheme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: GridLocalizations.of(context).pageLabel(page),
      child: Tooltip(
        message: GridLocalizations.of(context).pageLabel(page),
        child: GestureDetector(
          key: ValueKey('rdg-pager-page-$page'),
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: gridTheme.pager.buttonExtent,
            height: gridTheme.pager.buttonExtent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? gridTheme.header.background : null,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(
                child: Text(
                  '$page',
                  style: gridTheme.pager.textStyle.copyWith(
                    color: selected
                        ? gridTheme.header.foreground
                        : gridTheme.pager.foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
