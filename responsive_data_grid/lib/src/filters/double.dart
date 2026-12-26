part of '../../responsive_data_grid.dart';

class DoubleFilterRules<TItem extends Object>
    extends FilterRules<TItem, DataGridDoubleColumnFilter<TItem>, double> {
  final String hintText;
  final int decimalPlaces;
  final double? minValue;
  final double? maxValue;
  DoubleFilterRules({
    String? hintText,
    this.minValue,
    this.maxValue,
    this.decimalPlaces = 2,
    super.criteria,
  }) : hintText = hintText ?? LocalizedMessages.value;

  @override
  bool get _isRange => true;

  @override
  DataGridDoubleColumnFilter<TItem> showFilter(
    GridColumn<TItem, double> definition,
    ResponsiveDataGridState<TItem> grid,
  ) => DataGridDoubleColumnFilter(definition, grid);
}

class DataGridDoubleColumnFilter<TItem extends Object>
    extends DataGridColumnFilter<TItem, double> {
  DataGridDoubleColumnFilter(super.definition, super.grid, {super.key}) {
    assert(TItem != Object);
  }

  @override
  State<StatefulWidget> createState() =>
      DataGridDoubleColumnFilterState<TItem>();
}

class DataGridDoubleColumnFilterState<TItem extends Object>
    extends DataGridColumnFilterState<TItem, double> {
  late TextEditingController tecValue1;
  late TextEditingController tecValue2;

  double? dValue;
  double? dValue2;
  Logic? op;

  late DoubleFilterRules filterRules;

  @override
  void initState() {
    super.initState();

    filterRules = widget.definition.filterRules as DoubleFilterRules;

    final criteria = filterRules.criteria;
    if (criteria != null) {
      dValue = criteria.values.isNotEmpty ? criteria.values.first : null;
      tecValue1 = TextEditingController(text: dValue?.toString());
      dValue2 =
          criteria.logicalOperator == Logic.between && criteria.values.length > 1
          ? criteria.values.last
          : null;
      tecValue2 = TextEditingController(text: dValue2?.toString());
      op = criteria.logicalOperator;
    } else {
      tecValue1 = TextEditingController();
      tecValue2 = TextEditingController();
    }
  }

  @override
  void dispose() {
    tecValue1.dispose();
    tecValue2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButton<Logic?>(
          isExpanded: true,
          isDense: true,
          style: gridMenuFilterTextStyle(context),
          items: gridFilterLogicItems(context, gridComparableFilterLogics),
          value: op,
          onChanged: (Logic? value) {
            setState(() {
              op = value;
              if (value != Logic.between) {
                dValue2 = null;
                tecValue2.clear();
              }
              writeCriteria(op, [
                ?dValue,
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
          child: TextField(
            decoration: gridMenuFilterDecoration(
              context,
              hintText: op?.toString(),
            ),
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              DecimalTextInputFormatter(
                decimalRange: filterRules.decimalPlaces,
              ),
            ],
            controller: tecValue1,
            onChanged: (value) {
              setState(() {
                dValue = double.tryParse(value);
                writeCriteria(op, [
                  ?dValue,
                  ?dValue2,
                ]);
              });
            },
          ),
        ),
        Visibility(
          visible: op == Logic.between,
          child: TextField(
            decoration: gridMenuFilterDecoration(
              context,
              hintText: op?.toString(),
            ),
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              DecimalTextInputFormatter(
                decimalRange: filterRules.decimalPlaces,
              ),
            ],
            controller: tecValue2,
            onChanged: (value) {
              setState(() {
                dValue2 = double.tryParse(value);
                writeCriteria(op, [
                  ?dValue,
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
