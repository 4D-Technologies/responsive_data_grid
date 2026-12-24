part of '../../responsive_data_grid.dart';

class GroupMenu<TItem extends Object> extends DropDownViewWidget {
  final FutureOr<void> Function(GroupCriteria) removeGroup;
  final GroupCriteria group;
  final ResponsiveDataGridState<TItem> gridState;

  const GroupMenu({
    required this.removeGroup,
    required super.theme,
    required this.group,
    required this.gridState,
    required super.sheetBreakpoint,
    super.iconColor,
    super.iconSize,
    super.key,
  }) : super(icon: Icons.more_vert);

  @override
  Widget build(
    BuildContext context,
    void Function(BuildContext context) close, {
    double? maxHeight,
  }) {
    final menu = ResponsiveDataGridTheme.of(context).menu;
    ButtonStyle rowStyle(Color foreground) => TextButton.styleFrom(
      foregroundColor: foreground,
      iconSize: menu.icons.size,
      alignment: Alignment.centerLeft,
      padding: menu.itemPadding,
      minimumSize: Size(double.infinity, menu.itemMinHeight),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: menu.elevation,
          child: SizedBox(
            width: dropDownWidth ?? menu.width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GridGroupAggregateChooser<TItem>(
                  gridState: gridState,
                  theme: theme,
                  criteria: group,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: menu.itemPadding.left,
                    vertical: menu.sectionPadding.top,
                  ),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(iconSize: menu.icons.size),
                    label: Text(GridLocalizations.of(context).apply),
                    onPressed: () {
                      close(context);
                      gridState.updateGroup(group);
                    },
                    icon: Icon(menu.icons.apply),
                  ),
                ),
                TextButton.icon(
                  style: rowStyle(menu.itemForeground),
                  label: _menuLabel(GridLocalizations.of(context).clearAll),
                  onPressed: () {
                    group.aggregates.clear();
                    close(context);
                    gridState.updateGroup(group);
                  },
                  icon: Icon(menu.icons.clear, color: menu.itemIconColor),
                ),
                Divider(height: menu.dividerHeight, color: menu.dividerColor),
                TextButton.icon(
                  style: rowStyle(menu.destructiveForeground),
                  label: _menuLabel(GridLocalizations.of(context).removeGroup),
                  onPressed: () {
                    close(context);
                    removeGroup(group);
                  },
                  icon: Icon(
                    menu.icons.remove,
                    color: menu.destructiveForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
