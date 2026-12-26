part of '../../responsive_data_grid.dart';

enum DurationFilterTypes { all, noMilliseconds }

class DurationFilterRules<TItem extends Object>
    extends FilterRules<TItem, DataGridDurationColumnFilter<TItem>, Duration> {
  final DurationFilterTypes filterType;
  final DateTime firstDate;
  final DateTime lastDate;

  DurationFilterRules({
    this.filterType = DurationFilterTypes.all,
    super.criteria,
    DateTime? firstDate,
    DateTime? lastDate,
  }) : firstDate = firstDate ?? DateTime.parse("0001-01-01"),
       lastDate = lastDate ?? DateTime.parse("3000-01-01");

  @override
  bool get _isRange => true;

  @override
  FilterCriteria<Duration> typedCriteria(FilterCriteria<dynamic> filter) =>
      filter is FilterCriteria<Duration>
      ? filter
      : FilterCriteria<Duration>(
          fieldName: filter.fieldName,
          op: filter.op,
          logicalOperator: filter.logicalOperator,
          values: [
            for (final value in filter.values) _parseDuration(value.toString()),
          ],
        );

  /// Reverses [Duration.toString], for example `-1:02:03.000004`.
  static Duration _parseDuration(String value) {
    final [hours, minutes, seconds, microseconds] = value
        .replaceFirst('-', '')
        .split(RegExp('[:.]'))
        .map(int.parse)
        .toList();
    final duration = Duration(
      hours: hours,
      minutes: minutes,
      seconds: seconds,
      microseconds: microseconds,
    );
    return value.startsWith('-') ? -duration : duration;
  }

  @override
  DataGridDurationColumnFilter<TItem> showFilter(
    GridColumn<TItem, Duration> definition,
    ResponsiveDataGridState<TItem> grid,
  ) => DataGridDurationColumnFilter<TItem>(definition, grid);
}

class DataGridDurationColumnFilter<TItem extends Object>
    extends DataGridColumnFilter<TItem, Duration> {
  DataGridDurationColumnFilter(super.definition, super.grid, {super.key}) {
    assert(TItem != Object);
  }

  @override
  State<StatefulWidget> createState() =>
      DataGridDurationColumnFilterState<TItem>();
}

class DataGridDurationColumnFilterState<TItem extends Object>
    extends DataGridColumnFilterState<TItem, Duration> {
  Duration? dValue1;
  Duration? dValue2;
  Logic? op;

  late DurationFilterRules<TItem> filterRules;

  @override
  initState() {
    filterRules = widget.definition.filterRules as DurationFilterRules<TItem>;

    final criteria = filterRules.criteria;
    if (criteria != null) {
      dValue1 = criteria.values.isNotEmpty ? criteria.values.first : null;
      dValue2 =
          criteria.logicalOperator == Logic.between && criteria.values.length > 1
          ? criteria.values.last
          : null;
      op = criteria.logicalOperator;
    }

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<Logic?>(
          isExpanded: true,
          isDense: true,
          style: gridMenuFilterTextStyle(context),
          decoration: gridMenuFilterDecoration(context),
          items: gridFilterLogicItems(context, gridComparableFilterLogics),
          initialValue: op,
          onChanged: (Logic? value) {
            setState(() {
              op = value;
              if (value != Logic.between) {
                dValue2 = null;
              }
              writeCriteria(op, [
                ?dValue1,
                ?dValue2,
              ]);
            });
          },
        ),
        Visibility(
          visible:
              op != null &&
              (op == Logic.greaterThan ||
                  op == Logic.greaterThanOrEqualTo ||
                  op == Logic.between ||
                  op == Logic.equals ||
                  op == Logic.notEqual ||
                  op == Logic.lessThan ||
                  op == Logic.lessThanOrEqualTo),
          child: TextFormField(
            initialValue: dValue1?.inMinutes.toString(),
            decoration: gridMenuFilterDecoration(
              context,
              hintText: GridLocalizations.of(context).minutes,
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              final minutes = int.tryParse(value);
              setState(() {
                dValue1 = minutes == null ? null : Duration(minutes: minutes);
                writeCriteria(op, [
                  ?dValue1,
                  ?dValue2,
                ]);
              });
            },
          ),
        ),
        Visibility(
          visible: op != null && (op == Logic.between),
          child: TextFormField(
            initialValue: dValue2?.inMinutes.toString(),
            decoration: gridMenuFilterDecoration(
              context,
              hintText: GridLocalizations.of(context).minutes,
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              final minutes = int.tryParse(value);
              setState(() {
                dValue2 = minutes == null ? null : Duration(minutes: minutes);
                writeCriteria(op, [
                  ?dValue1,
                  ?dValue2,
                ]);
              });
            },
          ),
        ),
      ],
    );
  }
}
