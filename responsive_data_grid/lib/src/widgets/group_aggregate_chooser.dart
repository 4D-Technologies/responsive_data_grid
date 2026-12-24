part of '../../responsive_data_grid.dart';

class GridGroupAggregateChooser<TItem extends Object> extends StatefulWidget {
  final ResponsiveDataGridState<TItem> gridState;
  final ThemeData theme;
  final GroupCriteria criteria;

  GridGroupAggregateChooser({
    required this.gridState,
    required this.theme,
    required this.criteria,
  }) : super(key: ObjectKey(criteria));

  @override
  State<GridGroupAggregateChooser<TItem>> createState() =>
      _GridGroupAggregateChooserState<TItem>();
}

class _GridGroupAggregateChooserState<TItem extends Object>
    extends State<GridGroupAggregateChooser<TItem>> {
  late List<bool> expansionStates;
  late List<GridColumn<TItem, dynamic>> columns;

  late final ObjectKey key;

  _GridGroupAggregateChooserState();

  @override
  void initState() {
    key = ObjectKey(widget.criteria);
    columns = widget.gridState.widget.columns
        .where((c) => c.hasAggregations)
        .orderBy((c) => c.header.text ?? c.fieldName)
        .toList();
    expansionStates = columns
        .map(
          (e) =>
              widget.criteria.aggregates.any((a) => a.fieldName == e.fieldName),
        )
        .toList();

    super.initState();
  }

  void updateAggregations(AggregateCriteria aggregation, bool selected) async {
    if (selected) {
      if (widget.criteria.aggregates.any((a) => a == aggregation)) return;

      widget.criteria.aggregates.add(aggregation);
    } else {
      widget.criteria.aggregates.removeWhere((a) => a == aggregation);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: columns.isNotEmpty,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: ResponsiveDataGridTheme.of(context).menu.sectionBackground,
            ),
            child: Padding(
              padding: ResponsiveDataGridTheme.of(context).menu.sectionPadding,
              child: Text(
                GridLocalizations.of(context).aggregates,
                style: ResponsiveDataGridTheme.of(
                  context,
                ).menu.sectionTextStyle,
              ),
            ),
          ),
          ExpansionPanelList(
            key: key,
            expansionCallback: (panelIndex, isExpanded) {
              setState(() {
                expansionStates[panelIndex] = isExpanded ? false : true;
              });
            },
            children: columns.map<ExpansionPanel>((e) {
              final state = expansionStates[columns.indexOf(e)];
              final aggViews = e.getAggregations(
                selected: widget.criteria.aggregates,
                update: updateAggregations,
              );

              return ExpansionPanel(
                canTapOnHeader: false,
                isExpanded: state,
                headerBuilder: (context, isExpanded) =>
                    ListTile(title: Text(e.header.text ?? e.fieldName)),
                body: ListView.builder(
                  // The menu around it scrolls.
                  primary: false,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final aggView = aggViews[index];
                    return aggView;
                  },
                  itemCount: aggViews.length,
                  shrinkWrap: true,
                ),
              );
            }).toList(),
          ),
          Divider(color: widget.theme.dividerColor),
        ],
      ),
    );
  }
}
