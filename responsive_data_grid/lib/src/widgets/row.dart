part of '../../responsive_data_grid.dart';

class DataGridRowWidget<TItem extends Object> extends StatelessWidget {
  final TItem item;
  final List<GridColumn<TItem, dynamic>> columns;
  final void Function(TItem item)? itemTapped;
  final ThemeData theme;
  final EdgeInsets padding;
  final ResponsiveDataGridState<TItem>? gridState;
  final int? rowIndex;
  final List<int>? cellRowspans;

  DataGridRowWidget({
    super.key,
    required this.item,
    required this.columns,
    required this.itemTapped,
    required this.theme,
    required this.padding,
    this.gridState,
    this.rowIndex,
    this.cellRowspans,
  }) {
    assert(TItem != Object);
  }

  @override
  Widget build(BuildContext context) {
    final grid = context
        .findAncestorWidgetOfExactType<ResponsiveDataGrid<TItem>>();
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final custom = grid?.rowDecoration?.call(item);
    final selectionMode = grid?.selectionMode ?? GridSelectionMode.none;
    final isRowSelectionMode =
        selectionMode == GridSelectionMode.single ||
        selectionMode == GridSelectionMode.multiple;
    final selected = gridState?.isRowSelected(item) ?? false;
    final baseFill = gridTheme.body.fillForIndex(rowIndex);
    final themeFill = selected
        ? Color.alphaBlend(gridTheme.body.selectedColor, baseFill)
        : baseFill;

    final expandable =
        grid?.detailBuilder != null &&
        (grid!.isRowExpandable?.call(item) ?? true);
    final expanded = gridState?.isRowExpanded(item) ?? false;

    void activate() {
      if (expandable) {
        gridState!.toggleRowExpanded(item);
        return;
      }
      itemTapped?.call(item);
    }

    final isEditingRow = gridState?.isEditingRow(item) ?? false;
    final showEditBar = gridState != null && gridState!.editingItem == item;

    Widget row = InkWell(
      onTap: itemTapped == null || isEditingRow
          ? null
          : () => itemTapped?.call(item),
      canRequestFocus: selectionMode == GridSelectionMode.none && !isEditingRow,
      enableFeedback: true,
      excludeFromSemantics: false,
      hoverColor: gridTheme.body.hoverColor,
      focusColor: gridTheme.body.focusColor,
      mouseCursor:
          !isEditingRow &&
              (itemTapped != null || selectionMode != GridSelectionMode.none)
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: DefaultTextStyle(
        style: gridTheme.body.textStyle,
        child: _rowCells(
          context,
          grid!,
          item,
          themeFill,
          custom,
          expandable: expandable,
          expanded: expanded,
        ),
      ),
    );
    if (custom != null) {
      row = DecoratedBox(decoration: custom, child: row);
    }
    row = DecoratedBox(
      decoration: BoxDecoration(color: themeFill),
      child: row,
    );

    Widget body = Semantics(
      selected: isRowSelectionMode ? selected : null,
      button: (itemTapped != null || expandable) && !isEditingRow,
      expanded: expandable ? expanded : null,
      onTap: (itemTapped == null && !expandable) || isEditingRow
          ? null
          : activate,
      child: selectionMode == GridSelectionMode.none && !isEditingRow
          ? FocusableActionDetector(
              onShowFocusHighlight: (_) {},
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    activate();
                    return null;
                  },
                ),
              },
              child: row,
            )
          : row,
    );

    // An editable row is always a column, so that showing the bar does not
    // remount the row and its editors.
    if (grid.editMode == GridEditMode.none && grid.detailBuilder == null) {
      return body;
    }
    final detail = grid.detailBuilder == null
        ? null
        : expanded
        ? Padding(
            padding: gridTheme.body.detailPadding,
            child: grid.detailBuilder!(context, item),
          )
        : const SizedBox(width: double.infinity, height: 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        if (showEditBar) _InlineEditBar<TItem>(gridState: gridState!),
        if (detail != null)
          AnimatedSize(
            key: const ValueKey('rdg-row-detail'),
            duration: gridTheme.body.expandAnimationDuration,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: detail,
          ),
      ],
    );
  }

  Widget _rowCells(
    BuildContext context,
    ResponsiveDataGrid<TItem> grid,
    TItem item,
    Color themeFill,
    BoxDecoration? custom, {
    required bool expandable,
    required bool expanded,
  }) {
    final l10n = GridLocalizations.of(context);
    final gridTheme = ResponsiveDataGridTheme.of(context);
    final leadingChildren = <Widget>[];
    if (grid.selectionMode == GridSelectionMode.multiple && gridState != null) {
      leadingChildren.add(
        SizedBox(
          width: gridTheme.body.expandExtent,
          height: gridTheme.body.expandExtent,
          child: Center(
            child: ExcludeFocus(
              child: Semantics(
                label: l10n.selectRow,
                child: Checkbox(
                  key: ValueKey('rdg-row-select-$item'),
                  value: gridState!.isRowSelected(item),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  onChanged: (_) => gridState!.handleRowCheckboxToggle(item),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final canReorder = gridState?.canReorderRows ?? false;
    if (canReorder && rowIndex != null) {
      leadingChildren.add(
        ReorderableDragStartListener(
          key: ValueKey('rdg-row-drag-$rowIndex'),
          index: rowIndex!,
          child: Tooltip(
            message: l10n.reorderRow,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: SizedBox(
                width: gridTheme.body.dragHandleWidth,
                height: gridTheme.body.dragHandleHeight,
                child: Icon(
                  Icons.drag_indicator,
                  size: gridTheme.body.dragIconSize,
                  semanticLabel: l10n.reorderRow,
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (expandable) {
      final expandButton = SizedBox(
        width: gridTheme.body.expandExtent,
        child: IconButton(
          key: ValueKey('rdg-detail-toggle-$item'),
          tooltip: expanded ? l10n.collapseRow : l10n.expandRow,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(
            width: gridTheme.body.expandExtent,
            height: gridTheme.body.expandExtent,
          ),
          icon: Icon(
            expanded ? Icons.expand_more : Icons.chevron_right,
            size: gridTheme.body.expandIconSize,
          ),
          onPressed: () => gridState!.toggleRowExpanded(item),
        ),
      );
      leadingChildren.add(
        grid.selectionMode == GridSelectionMode.none
            ? expandButton
            : ExcludeFocus(child: expandButton),
      );
    }
    final leading = leadingChildren.isEmpty
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: leadingChildren.length == 1
                ? leadingChildren.first
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: leadingChildren,
                  ),
          );
    final layout = GridTableLayout.of(context);
    // The leading controls are pinned inside the row, so the cells have to be
    // at least as tall as they are.
    final minHeight =
        gridState?.leadingExtent(gridTheme, draggable: rowIndex != null) ?? 0;
    return GridTableRow(
      cellCount: columns.length,
      cellBuilder: (i) {
        final span = cellRowspans != null && i < cellRowspans!.length
            ? cellRowspans![i]
            : 1;
        // A covered cell keeps the height too: a row can be covered in full.
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: span == 0
              ? const SizedBox.shrink()
              : DataGridFieldWidget<TItem, dynamic>(
                  columns[i],
                  item,
                  key: ValueKey('rdg-cell-${columns[i].fieldName}-$item'),
                  gridState: gridState,
                ),
        );
      },
      widths: layout.columnWidths,
      frozenCount: layout.frozenCount,
      frozenBackground: themeFill,
      frozenDecoration: custom,
      leading: leading,
      cellColspan: columns.any((column) => column.colspan != null)
          ? (i) => columns[i].colspan?.call(item) ?? 1
          : null,
    );
  }
}
