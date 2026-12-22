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
    final grid = context
        .findAncestorWidgetOfExactType<ResponsiveDataGrid<TItem>>();
    final effectiveDataTextStyle =
        definition.textStyle ?? gridTheme.body.textStyle;

    final isEditingCell =
        gridState?.isEditingField(item, definition.fieldName) ?? false;
    final editError = gridState?._editError;
    if (isEditingCell && gridState != null) {
      gridState!.revealIfPending(context);
      final autofocus = gridState!._editFocusFieldName == definition.fieldName;
      // Tab moves focus between editors; the column it lands on may be off
      // screen or under a pinned one.
      return Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (focused) gridState!._revealColumn(definition.fieldName);
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(
              color: editError != null
                  ? gridTheme.body.editErrorColor
                  : gridTheme.body.editBorderColor,
              width: gridTheme.body.currentCellBorderWidth,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: gridTheme.body.editBackground ?? gridTheme.body.background,
            ),
            child: SizedBox(
              height: gridTheme.body.editActionExtent,
              child: ClipRect(
                child: Align(
                  alignment:
                      definition.alignment ?? AlignmentDirectional.centerStart,
                  child: DataGridCellEditor<TItem, TValue>(
                    key: ValueKey((item, definition.fieldName)),
                    column: definition,
                    item: item,
                    gridState: gridState!,
                    autofocus: autofocus,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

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
    final editMode = grid?.editMode ?? GridEditMode.none;
    final canTriggerEdit =
        gridState != null &&
        editMode != GridEditMode.none &&
        definition is! CommandColumn<TItem> &&
        definition is! WidgetColumn<TItem> &&
        (editMode == GridEditMode.inline
            ? gridState!.hasEditableColumns
            : gridState!.canEditCell(definition, item));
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
    final allowContextMenu = grid?.allowContextMenu ?? false;
    if (gridState != null &&
        (selectionMode != GridSelectionMode.none ||
            canTriggerEdit ||
            allowContextMenu)) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Not onDoubleTap, which would hold every tap back until it had
        // waited for a second one.
        onTap: selectionMode != GridSelectionMode.none || canTriggerEdit
            ? () => gridState!.handleCellPress(
                item,
                definition.fieldName,
                canEdit: canTriggerEdit,
              )
            : null,
        onLongPressStart: allowContextMenu
            ? (details) => gridState!._showCellContextMenu(
                context,
                item,
                definition,
                globalPosition: details.globalPosition,
              )
            : (canTriggerEdit
                  ? (_) => gridState!.handleCellEditTrigger(
                      item,
                      definition.fieldName,
                    )
                  : null),
        onSecondaryTapUp: allowContextMenu
            ? (details) => gridState!._showCellContextMenu(
                context,
                item,
                definition,
                globalPosition: details.globalPosition,
              )
            : null,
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
