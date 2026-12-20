part of '../../responsive_data_grid.dart';

class GridGroupFooter<TItem extends Object> extends StatelessWidget {
  final GroupResult group;
  final int groupCount;
  final ResponsiveDataGridState gridState;
  final ThemeData theme;

  GridGroupFooter({
    super.key,
    required this.group,
    required this.groupCount,
    required this.theme,
    required this.gridState,
  }) {
    assert(TItem != Object);
  }

  @override
  Widget build(BuildContext context) {
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final layout = GridTableLayout.of(context);
    final resolved = gridTheme.resolvePadding(gridTheme.groupFooter.padding);
    return DecoratedBox(
      decoration: BoxDecoration(color: gridTheme.groupFooter.background),
      child: Padding(
        padding: EdgeInsets.only(top: resolved.top, bottom: resolved.bottom),
        child: GridTableRow(
          cells: [
            for (final column in gridState.layoutColumns)
              _groupFooterCell(context, column),
          ],
          widths: layout.columnWidths,
          frozenCount: layout.frozenCount,
          frozenBackground: gridTheme.groupFooter.background,
        ),
      ),
    );
  }

  Widget _groupFooterCell(
    BuildContext context,
    GridColumn<dynamic, dynamic> column,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: group.aggregates
          .where((g) => g.fieldName == column.fieldName && g.result != null)
          .map(
            (agg) => Text(
              "${agg.aggregation}: ${agg.formatResult()}",
              style: ResponsiveDataGridTheme.of(context).groupFooter.textStyle
                  .copyWith(
                    color: ResponsiveDataGridTheme.of(
                      context,
                    ).groupFooter.foreground,
                  ),
            ),
          )
          .toList(),
    );
  }
}
