part of '../../responsive_data_grid.dart';

class IntFilterRules<TItem extends Object>
    extends FilterRules<TItem, DataGridIntColumnFilter<TItem>, int> {
  final String hintText;
  final int? minValue;
  final int? maxValue;
  IntFilterRules({
    String? hintText,
    this.minValue,
    this.maxValue,
    super.criteria,
  }) : hintText = hintText ?? LocalizedMessages.value;

  @override
  bool get _isRange => true;

  @override
  DataGridIntColumnFilter<TItem> showFilter(
    GridColumn<TItem, int> definition,
    ResponsiveDataGridState<TItem> grid,
  ) => DataGridIntColumnFilter(definition, grid);
}

class DataGridIntColumnFilter<TItem extends Object>
    extends DataGridColumnFilter<TItem, int> {
  DataGridIntColumnFilter(super.definition, super.grid, {super.key}) {
    assert(TItem != Object);
  }

  @override
  State<StatefulWidget> createState() => DataGridIntColumnFilterState<TItem>();
}

class DataGridIntColumnFilterState<TItem extends Object>
    extends DataGridColumnFilterState<TItem, int> {
  late TextEditingController tecValue1;
  late TextEditingController tecValue2;

  int? iValue;
  int? iValue2;
  Logic? logic;

  late IntFilterRules filterRules;

  void applyCriteria() => writeCriteria(logic, [?iValue, ?iValue2]);

  @override
  void initState() {
    super.initState();

    filterRules = widget.definition.filterRules as IntFilterRules;

    final criteria = filterRules.criteria;
    if (criteria != null) {
      iValue = criteria.values.isNotEmpty ? criteria.values.first : null;
      tecValue1 = TextEditingController(text: iValue?.toString());
      iValue2 =
          criteria.logicalOperator == Logic.between && criteria.values.length > 1
          ? criteria.values.last
          : null;
      tecValue2 = TextEditingController(text: iValue2?.toString());
      logic = criteria.logicalOperator;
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
      mainAxisSize: MainAxisSize.max,
      children: [
        DropdownButton<Logic?>(
          isExpanded: true,
          isDense: true,
          style: gridMenuFilterTextStyle(context),
          items: gridFilterLogicItems(context, gridComparableFilterLogics),
          value: logic,
          onChanged: (Logic? value) {
            setState(() {
              logic = value;
              if (value != Logic.between) {
                iValue2 = null;
                tecValue2.clear();
              }
              applyCriteria();
            });
          },
        ),
        Visibility(
          visible:
              logic != null &&
              (logic == Logic.greaterThan ||
                  logic == Logic.greaterThanOrEqualTo ||
                  logic == Logic.between ||
                  logic == Logic.equals ||
                  logic == Logic.notEqual ||
                  logic == Logic.lessThan ||
                  logic == Logic.lessThanOrEqualTo),
          child: TextField(
            decoration: gridMenuFilterDecoration(
              context,
              hintText: logic?.toString(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            controller: tecValue1,
            onChanged: (value) {
              setState(() {
                iValue = int.tryParse(value);
                applyCriteria();
              });
            },
          ),
        ),
        Visibility(
          visible: logic == Logic.between,
          child: TextField(
            decoration: gridMenuFilterDecoration(
              context,
              hintText: logic?.toString(),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            controller: tecValue2,
            onChanged: (value) {
              setState(() {
                iValue2 = int.tryParse(value);
                applyCriteria();
              });
            },
          ),
        ),
      ],
    );
  }
}
