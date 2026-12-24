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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 5),
        Material(
          elevation: menu.elevation,
          type: MaterialType.card,
          child: Container(
            padding: menu.sectionPadding,
            width: dropDownWidth ?? menu.width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridGroupAggregateChooser<TItem>(
                  gridState: gridState,
                  theme: theme,
                  criteria: group,
                ),
                Padding(
                  padding: menu.footerPadding,
                  child: FilledButton.icon(
                    label: Text(GridLocalizations.of(context).apply),
                    onPressed: () {
                      close(context);
                      gridState.updateGroup(group);
                    },
                    icon: Icon(menu.icons.apply),
                  ),
                ),
                Padding(
                  padding: menu.itemPadding,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: menu.itemForeground,
                      iconSize: menu.icons.size,
                      alignment: Alignment.centerLeft,
                    ),
                    label: Text(GridLocalizations.of(context).clearAll),
                    onPressed: () {
                      group.aggregates.clear();
                      close(context);
                      gridState.updateGroup(group);
                    },
                    icon: Icon(menu.icons.clear, color: menu.itemIconColor),
                  ),
                ),
                Divider(height: menu.dividerHeight, color: menu.dividerColor),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: menu.destructiveForeground,
                    iconSize: menu.icons.size,
                    alignment: Alignment.centerLeft,
                  ),
                  label: Text(GridLocalizations.of(context).removeGroup),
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
