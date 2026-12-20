part of '../../responsive_data_grid.dart';

class GridFooter<TItem extends Object> extends StatelessWidget {
  final ResponseCache<TItem> data;
  final ResponsiveDataGridState<TItem> gridState;
  final ThemeData theme;

  GridFooter(this.data, this.gridState, this.theme, {super.key}) {
    assert(TItem != Object);
  }

  @override
  Widget build(BuildContext context) {
    final gridTheme = ResponsiveDataGridTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(top: 3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: gridTheme.pager.background,
          border: Border(
            top: BorderSide(
              color: gridTheme.chrome.borderColor,
              width: gridTheme.chrome.borderWidth,
            ),
          ),
        ),
        child: Padding(
          padding: _footerPadding(gridTheme),
          child: _footerCells(context, gridTheme),
        ),
      ),
    );
  }

  EdgeInsets _footerPadding(ResponsiveDataGridTheme gridTheme) {
    final resolved = gridTheme.resolvePadding(gridTheme.pager.padding);
    return EdgeInsets.only(top: resolved.top, bottom: resolved.bottom);
  }

  Widget _footerCells(
    BuildContext context,
    ResponsiveDataGridTheme gridTheme,
  ) {
    final layout = GridTableLayout.of(context);
    final columns = gridState.layoutColumns;
    return GridTableRow(
      cells: [
        for (final column in columns) _footerCell(context, column, columns),
      ],
      widths: layout.columnWidths,
      frozenCount: layout.frozenCount,
      frozenBackground: gridTheme.pager.background,
    );
  }

  Widget _footerCell(
    BuildContext context,
    GridColumn<TItem, dynamic> column,
    List<GridColumn<TItem, dynamic>> columns,
  ) {
    final gridTheme = ResponsiveDataGridTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: columns.indexOf(column) == 0
            ? 0
            : gridState.widget.columnSpacingOf(gridTheme),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: data.aggregates
            .where((g) => g.fieldName == column.fieldName && g.result != null)
            .map(
              (agg) => Text(
                "${agg.aggregation}: ${agg.formatResult()}",
                style: gridTheme.pager.textStyle.copyWith(
                  color: gridTheme.pager.foreground,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
