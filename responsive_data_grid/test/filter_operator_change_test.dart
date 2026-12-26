import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Row {
  const _Row();
}

Future<void> _choose(WidgetTester tester, Logic logic) async {
  await tester.tap(find.byType(DropdownButton<Logic?>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(logic.toString()).last);
  await tester.pumpAndSettle();
}

void _testDropsEnd<TValue extends Object>(
  String type,
  TValue start,
  TValue end,
  GridColumn<_Row, TValue> Function(FilterCriteria<TValue> criteria) column,
) {
  testWidgets('$type filter drops the between end with the operator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final col = column(
      FilterCriteria<TValue>.between(
        fieldName: 'v',
        op: Operators.and,
        logicalOperator: Logic.between,
        value1: start,
        value2: end,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 600,
            child: ResponsiveDataGrid<_Row>.clientSide(
              height: 600,
              filterable: FilterableMode.menu,
              items: const [_Row()],
              columns: [col],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rdg-header-menu-v')));
    await tester.pumpAndSettle();

    await _choose(tester, Logic.equals);
    expect(col.filterRules.criteria!.logicalOperator, Logic.equals);
    expect(col.filterRules.criteria!.values, [start]);

    // The discarded end does not come back with "between".
    await _choose(tester, Logic.between);
    expect(col.filterRules.criteria!.values, [start]);
    expect(tester.takeException(), isNull);
  });
}

void main() {
  const header = ColumnHeader(text: 'V', showFilter: true);

  _testDropsEnd<DateTime>(
    'date',
    DateTime(2026, 1, 1),
    DateTime(2026, 2, 1),
    (criteria) => DateTimeColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: DateTimeFilterRules<_Row>(
        filterType: DateTimeFilterTypes.DateOnly,
        criteria: criteria,
      ),
    ),
  );
  _testDropsEnd<TimeOfDay>(
    'time of day',
    const TimeOfDay(hour: 9, minute: 0),
    const TimeOfDay(hour: 17, minute: 0),
    (criteria) => TimeOfDayColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: TimeOfDayFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEnd<Duration>(
    'duration',
    const Duration(minutes: 10),
    const Duration(minutes: 20),
    (criteria) => DurationColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: DurationFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEnd<int>(
    'int',
    1,
    9,
    (criteria) => IntColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: IntFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEnd<double>(
    'double',
    1.5,
    9.5,
    (criteria) => DoubleColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: DoubleFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEnd<num>(
    'num',
    1,
    9,
    (criteria) => NumColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (_) => null,
      xsCols: 12,
      filterRules: NumFilterRules<_Row>(criteria: criteria),
    ),
  );
}
