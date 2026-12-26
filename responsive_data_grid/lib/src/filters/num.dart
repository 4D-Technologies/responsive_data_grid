part of '../../responsive_data_grid.dart';

class NumFilterRules<TItem extends Object>
    extends FilterRules<TItem, DataGridNumColumnFilter<TItem>, num> {
  final String hintText;
  final int decimalPlaces;
  final num? minValue;
  final num? maxValue;
  NumFilterRules({
    String? hintText,
    this.minValue,
    this.maxValue,
    this.decimalPlaces = 2,
    super.criteria,
  }) : hintText = hintText ?? LocalizedMessages.value;

  @override
  bool get _isRange => true;

  @override
  DataGridNumColumnFilter<TItem> showFilter(
    GridColumn<TItem, num> definition,
    ResponsiveDataGridState<TItem> grid,
  ) => DataGridNumColumnFilter(definition, grid);
}

class DataGridNumColumnFilter<TItem extends Object>
    extends DataGridColumnFilter<TItem, num> {
  DataGridNumColumnFilter(super.definition, super.grid, {super.key}) {
    assert(TItem != Object);
  }

  @override
  State<StatefulWidget> createState() => DataGridNumColumnFilterState<TItem>();
}

class DataGridNumColumnFilterState<TItem extends Object>
    extends DataGridColumnFilterState<TItem, num> {
  late TextEditingController tecValue1;
  late TextEditingController tecValue2;

  num? nValue;
  num? nValue2;
  Logic? op;

  late NumFilterRules filterRules;

  @override
  void initState() {
    super.initState();

    filterRules = widget.definition.filterRules as NumFilterRules;

    final criteria = filterRules.criteria;
    if (criteria != null) {
      nValue = criteria.values.isNotEmpty ? criteria.values.first : null;
      tecValue1 = TextEditingController(text: nValue?.toString());
      nValue2 =
          criteria.logicalOperator == Logic.between && criteria.values.length > 1
          ? criteria.values.last
          : null;
      tecValue2 = TextEditingController(text: nValue2?.toString());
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
                nValue2 = null;
                tecValue2.clear();
              }
              writeCriteria(op, [
                ?nValue,
                ?nValue2,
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
                nValue = num.tryParse(value);
                writeCriteria(op, [
                  ?nValue,
                  ?nValue2,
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
                nValue2 = num.tryParse(value);
                writeCriteria(op, [
                  ?nValue,
                  ?nValue2,
                ]);
              });
            },
          ),
        ),
      ],
    );
  }
}
