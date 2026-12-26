import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Row {
  const _Row([this.value]);

  final Object? value;
}

typedef _Column<TValue extends Object> =
    GridColumn<_Row, TValue> Function(FilterCriteria<TValue>? criteria);

ListResponse<_Row> _noRows() => const ListResponse<_Row>(
  totalCount: 0,
  items: [],
  groups: [],
  aggregates: [],
);

Future<void> _pumpGrid(WidgetTester tester, Widget grid) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SizedBox(width: 900, height: 600, child: grid)),
    ),
  );
  await tester.pumpAndSettle();
}

/// Turns an applied "equals [start]" into a between with no end, then applies.
Future<void> _leaveEndEmpty(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('rdg-header-menu-v')));
  await tester.pumpAndSettle();
  await _choose(tester, Logic.between);
  await tester.tap(find.text(LocalizedMessages.apply));
  await tester.pumpAndSettle();
}

FilterCriteria<TValue> _criteria<TValue>(Logic logic, List<TValue> values) =>
    FilterCriteria<TValue>(
      fieldName: 'v',
      op: Operators.and,
      logicalOperator: logic,
      values: values,
    );

void _testHalfBetween<TValue extends Object>(
  String type,
  TValue start,
  TValue other,
  _Column<TValue> column,
) {
  testWidgets('$type between with one value is not sent', (tester) async {
    final requests = <List<FilterCriteria<dynamic>>>[];
    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.serverSide(
        height: 600,
        filterable: FilterableMode.menu,
        loadData: (criteria) async {
          requests.add(List.of(criteria.filterBy));
          return _noRows();
        },
        columns: [
          column(_criteria<TValue>(Logic.equals, [start])),
        ],
      ),
    );
    expect(requests.last, hasLength(1));

    await _leaveEndEmpty(tester);

    expect(requests, hasLength(greaterThan(1)));
    expect(requests.last, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('$type between with one value hides no client rows', (
    tester,
  ) async {
    final col = column(_criteria<TValue>(Logic.equals, [start]));
    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.clientSide(
        height: 600,
        filterable: FilterableMode.menu,
        items: [_Row(other)],
        columns: [col],
      ),
    );
    final grid = tester.state<ResponsiveDataGridState<_Row>>(
      find.byType(ResponsiveDataGrid<_Row>),
    );
    expect(grid.captureState().criteria.filterBy, hasLength(1));
    final filtered = find.text(col.format(other)!).evaluate().length;

    await _leaveEndEmpty(tester);

    expect(grid.captureState().criteria.filterBy, isEmpty);
    expect(find.text(col.format(other)!).evaluate().length, filtered + 1);
  });
}

void _testDropsEndAndHalfBetween<TValue extends Object>(
  String type,
  TValue start,
  TValue end,
  _Column<TValue> column,
) {
  _testDropsEnd<TValue>(type, start, end, column);
  _testHalfBetween<TValue>(type, start, end, column);
  _testCodeSuppliedList<TValue>(type, start, end, column);
  _testEditorEnd<TValue>(type, start, end, column);
}

/// Several values with "equals" or "notEqual" mean "any of" to a server.
void _testCodeSuppliedList<TValue extends Object>(
  String type,
  TValue first,
  TValue second,
  _Column<TValue> column,
) {
  for (final logic in [Logic.equals, Logic.notEqual]) {
    testWidgets('$type ${logic.name} keeps every supplied value', (
      tester,
    ) async {
      final requests = <List<FilterCriteria<dynamic>>>[];
      final supplied = _criteria<TValue>(logic, [first, second]);
      final json = FilterCriteria.fromJson<dynamic>(supplied.toJson());
      final col = column(supplied);
      expect(col.filterRules.criteria!.values, [first, second]);

      await _pumpGrid(
        tester,
        ResponsiveDataGrid<_Row>.serverSide(
          height: 600,
          filterable: FilterableMode.menu,
          initialState: GridStateSnapshot(
            pageNumber: 1,
            pageSize: 10,
            criteria: LoadCriteria(filterBy: [json]),
            columns: const [],
          ),
          loadData: (criteria) async {
            requests.add(List.of(criteria.filterBy));
            return _noRows();
          },
          columns: [col],
        ),
      );
      final grid = tester.state<ResponsiveDataGridState<_Row>>(
        find.byType(ResponsiveDataGrid<_Row>),
      );

      grid.restoreState(grid.captureState());
      await tester.pumpAndSettle();
      await grid.updateFilterCriteria([json]);
      await tester.pumpAndSettle();

      // Opening the menu and applying leaves the list alone.
      await tester.tap(find.byKey(const ValueKey('rdg-header-menu-v')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(LocalizedMessages.apply));
      await tester.pumpAndSettle();

      expect(requests, hasLength(greaterThan(3)));
      for (final request in requests) {
        expect(request.single.values, [first, second]);
      }
    });
  }
}

void _testEditorEnd<TValue extends Object>(
  String type,
  TValue start,
  TValue end,
  _Column<TValue> column,
) {
  testWidgets('$type editor loads no end without between', (tester) async {
    final col = column(null);
    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.clientSide(
        height: 600,
        filterable: FilterableMode.menu,
        items: const [_Row()],
        columns: [col],
      ),
    );
    col.filterRules.criteria = _criteria<TValue>(Logic.equals, [start, end]);
    await tester.tap(find.byKey(const ValueKey('rdg-header-menu-v')));
    await tester.pumpAndSettle();

    await _choose(tester, Logic.between);
    expect(col.filterRules.criteria, isNull);
  });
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
    expect(col.filterRules.criteria, isNull);
    expect(tester.takeException(), isNull);
  });
}

void main() {
  const header = ColumnHeader(text: 'V', showFilter: true);

  _testDropsEndAndHalfBetween<DateTime>(
    'date',
    DateTime(2026, 1, 1),
    DateTime(2026, 2, 1),
    (criteria) => DateTimeColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as DateTime?,
      xsCols: 12,
      filterRules: DateTimeFilterRules<_Row>(
        filterType: DateTimeFilterTypes.DateOnly,
        criteria: criteria,
      ),
    ),
  );
  _testDropsEndAndHalfBetween<TimeOfDay>(
    'time of day',
    const TimeOfDay(hour: 9, minute: 0),
    const TimeOfDay(hour: 17, minute: 0),
    (criteria) => TimeOfDayColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as TimeOfDay?,
      xsCols: 12,
      filterRules: TimeOfDayFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEndAndHalfBetween<Duration>(
    'duration',
    const Duration(minutes: 10),
    const Duration(minutes: 20),
    (criteria) => DurationColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as Duration?,
      xsCols: 12,
      filterRules: DurationFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEndAndHalfBetween<int>(
    'int',
    1,
    9,
    (criteria) => IntColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as int?,
      xsCols: 12,
      filterRules: IntFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEndAndHalfBetween<double>(
    'double',
    1.5,
    9.5,
    (criteria) => DoubleColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as double?,
      xsCols: 12,
      filterRules: DoubleFilterRules<_Row>(criteria: criteria),
    ),
  );
  _testDropsEndAndHalfBetween<num>(
    'num',
    1,
    9,
    (criteria) => NumColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as num?,
      xsCols: 12,
      filterRules: NumFilterRules<_Row>(criteria: criteria),
    ),
  );

  testWidgets('int between with only an end typed is no filter', (
    tester,
  ) async {
    final col = IntColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as int?,
      xsCols: 12,
    );
    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.clientSide(
        height: 600,
        filterable: FilterableMode.menu,
        items: const [_Row(3)],
        columns: [col],
      ),
    );
    await tester.tap(find.byKey(const ValueKey('rdg-header-menu-v')));
    await tester.pumpAndSettle();
    await _choose(tester, Logic.between);
    await tester.enterText(find.byType(TextField).last, '9');
    expect(col.filterRules.criteria, isNull);

    // The typed end is still there once the start is filled in.
    await tester.enterText(find.byType(TextField).first, '1');
    expect(col.filterRules.criteria!.values, [1, 9]);
  });

  testWidgets('a restored between with one value is not sent', (tester) async {
    final requests = <List<FilterCriteria<dynamic>>>[];
    final half = _criteria<int>(Logic.between, [1]);
    final col = IntColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as int?,
      xsCols: 12,
      filterRules: IntFilterRules<_Row>(criteria: half),
    );
    expect(col.filterRules.criteria, isNull);

    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.serverSide(
        height: 600,
        loadData: (criteria) async {
          requests.add(List.of(criteria.filterBy));
          return _noRows();
        },
        columns: [col],
      ),
    );
    final grid = tester.state<ResponsiveDataGridState<_Row>>(
      find.byType(ResponsiveDataGrid<_Row>),
    );

    grid.restoreState(
      GridStateSnapshot(
        pageNumber: 1,
        pageSize: 10,
        criteria: LoadCriteria(
          filterBy: [
            half,
            half.copyWith(fieldName: () => 'noColumn'),
          ],
        ),
        columns: const [],
      ),
    );
    await tester.pumpAndSettle();
    await grid.updateFilterCriteria([half]);
    await tester.pumpAndSettle();

    expect(requests, hasLength(greaterThan(2)));
    expect(requests, everyElement(isEmpty));
    expect(grid.captureState().criteria.filterBy, isEmpty);
  });

  testWidgets('updating to a half-filled between clears the active filter', (
    tester,
  ) async {
    final requests = <List<FilterCriteria<dynamic>>>[];
    final col = IntColumn<_Row>(
      fieldName: 'v',
      header: header,
      value: (row) => row.value as int?,
      xsCols: 12,
      filterRules: IntFilterRules<_Row>(
        criteria: _criteria<int>(Logic.equals, [1]),
      ),
    );
    await _pumpGrid(
      tester,
      ResponsiveDataGrid<_Row>.serverSide(
        height: 600,
        loadData: (criteria) async {
          requests.add(List.of(criteria.filterBy));
          return _noRows();
        },
        columns: [col],
      ),
    );
    final grid = tester.state<ResponsiveDataGridState<_Row>>(
      find.byType(ResponsiveDataGrid<_Row>),
    );
    expect(requests.last, hasLength(1));

    await grid.updateFilterCriteria([
      _criteria<int>(Logic.between, [1]),
    ]);
    await tester.pumpAndSettle();

    expect(requests.last, isEmpty);
    expect(col.filterRules.criteria, isNull);
  });
}
