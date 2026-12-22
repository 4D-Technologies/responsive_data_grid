part of '../../responsive_data_grid.dart';

class DataGridFieldWidget<TItem extends Object, TValue extends dynamic>
    extends StatelessWidget {
  final GridColumn<TItem, TValue> definition;
  final TItem item;
  final ResponsiveDataGridState<TItem>? gridState;
  DataGridFieldWidget(this.definition, this.item, {super.key, this.gridState}) {
    assert(TItem != dynamic);
  }

  @override
  Widget build(BuildContext context) {
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final effectiveDataTextStyle =
        definition.textStyle ?? gridTheme.body.textStyle;

    Widget? child;
    if (definition is CommandColumn<TItem>) {
      child = (definition as CommandColumn<TItem>).builder(context, item);
    } else if (definition.customFieldWidget != null) {
      child = DefaultTextStyle(
        style: effectiveDataTextStyle,
        child: definition.customFieldWidget!(item) ?? SizedBox(),
      );
    } else {
      final stringValue = definition.getFormattedValue(item);
      if (stringValue == null) {
        child = SizedBox();
      } else {
        child = Text(
          stringValue,
          style: effectiveDataTextStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
    }

    final grid = context
        .findAncestorWidgetOfExactType<ResponsiveDataGrid<TItem>>();
    final cellDecoration = grid?.cellDecoration?.call(item, definition);
    Widget aligned = Align(
      alignment: definition.alignment ?? AlignmentDirectional.centerStart,
      child: child,
    );
    if (cellDecoration != null) {
      aligned = DecoratedBox(decoration: cellDecoration, child: aligned);
    }

    final cellPad =
        grid?.contentPaddingOf(gridTheme) ?? gridTheme.body.contentPadding;
    final selectionMode = grid?.selectionMode ?? GridSelectionMode.none;
    final isCellSelectionMode = selectionMode == GridSelectionMode.cell;
    final isCurrent =
        gridState?.isCurrentCell(item, definition.fieldName) ?? false;
    Widget content = Padding(
      padding: gridTheme.resolvePadding(cellPad),
      child: ClipRect(child: aligned),
    );
    if (isCellSelectionMode && isCurrent) {
      content = DecoratedBox(
        decoration: BoxDecoration(color: gridTheme.body.selectedColor),
        child: content,
      );
    }
    if (isCurrent) {
      gridState!.revealIfPending(context);
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(
            color: gridTheme.body.currentCellBorderColor,
            width: gridTheme.body.currentCellBorderWidth,
          ),
        ),
        child: content,
      );
    }
    if (selectionMode != GridSelectionMode.none && gridState != null) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => gridState!.handleCellTap(item, definition.fieldName),
        child: content,
      );
    }
    return Semantics(
      label: definition.getFormattedValue(item) ?? '',
      selected: isCellSelectionMode ? isCurrent : null,
      child: content,
    );
  }
}
