import 'dart:convert';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

enum _Level { low, high }

class _Row {
  final String name;
  final int count;
  final double price;
  final num score;
  final bool active;
  final DateTime created;
  final TimeOfDay opens;
  final Duration? length;
  final _Level level;

  const _Row(
    this.name,
    this.count,
    this.price,
    this.score,
    this.active,
    this.created,
    this.opens,
    this.length,
    this.level,
  );
}

final _rows = [
  _Row(
    'Ada',
    1,
    1.5,
    10,
    true,
    DateTime(2026, 1, 1),
    const TimeOfDay(hour: 8, minute: 0),
    const Duration(hours: -1, minutes: -2, microseconds: -3),
    _Level.low,
  ),
  _Row(
    'Zoe',
    2,
    2.5,
    20,
    false,
    DateTime(2026, 6, 1),
    const TimeOfDay(hour: 17, minute: 30),
    null,
    _Level.high,
  ),
];

const _header = ColumnHeader(showFilter: true);

List<GridColumn<_Row, dynamic>> _columns() => [
  StringColumn<_Row>(
    fieldName: 'name',
    header: _header,
    xsCols: 1,
    value: (row) => row.name,
  ),
  IntColumn<_Row>(
    fieldName: 'count',
    header: _header,
    xsCols: 1,
    value: (row) => row.count,
  ),
  DoubleColumn<_Row>(
    fieldName: 'price',
    header: _header,
    xsCols: 1,
    value: (row) => row.price,
  ),
  NumColumn<_Row>(
    fieldName: 'score',
    header: _header,
    xsCols: 1,
    value: (row) => row.score,
  ),
  BoolColumn<_Row>(
    fieldName: 'active',
    header: _header,
    xsCols: 1,
    value: (row) => row.active,
  ),
  DateTimeColumn<_Row>(
    fieldName: 'created',
    header: _header,
    xsCols: 1,
    value: (row) => row.created,
  ),
  TimeOfDayColumn<_Row>(
    fieldName: 'opens',
    header: _header,
    xsCols: 1,
    value: (row) => row.opens,
  ),
  DurationColumn<_Row>(
    fieldName: 'length',
    header: _header,
    xsCols: 1,
    value: (row) => row.length,
  ),
  EnumColumn<_Row, _Level>(
    fieldName: 'level',
    header: _header,
    xsCols: 1,
    values: _Level.values,
    valueText: (e) => e.name,
    value: (row) => row.level,
  ),
];

FilterCriteria<T> _filter<T>(
  String fieldName,
  List<T> values, [
  Logic logic = Logic.equals,
]) => FilterCriteria<T>(
  fieldName: fieldName,
  op: Operators.and,
  logicalOperator: logic,
  values: values,
);

GridStateSnapshot _throughJson(FilterCriteria<dynamic> filter) {
  final snapshot = GridStateSnapshot(
    pageNumber: 1,
    pageSize: 10,
    criteria: LoadCriteria(skip: 0, take: 10, filterBy: [filter]),
    columns: const [],
  );
  return GridStateSnapshot.fromJson(
    jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>,
  );
}

Future<ResponsiveDataGridState<_Row>> _pump(
  WidgetTester tester, {
  GridStateSnapshot? initialState,
}) async {
  tester.view.physicalSize = const Size(1400, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final key = GlobalKey<ResponsiveDataGridState<_Row>>();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveDataGrid<_Row>.clientSide(
          key: key,
          height: 600,
          pagingMode: PagingMode.pager,
          pageSize: 10,
          initialState: initialState,
          items: _rows,
          columns: _columns(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return key.currentState!;
}

/// Text and checkbox values in the open column filter, in order.
List<Object?> _shownInMenu(WidgetTester tester) => [
  for (final widget in tester.widgetList(
    find.descendant(
      of: find.byWidgetPredicate((w) => w is DataGridColumnFilter),
      matching: find.byWidgetPredicate(
        (w) => w is Text || w is EditableText || w is Checkbox,
      ),
    ),
  ))
    switch (widget) {
      // intl puts a narrow no-break space before AM and PM.
      Text(:final data) => data?.replaceAll('\u202f', ' '),
      EditableText(:final controller) => controller.text,
      Checkbox(:final value) => value,
      _ => null,
    },
];

void main() {
  final matchesAda = <(FilterCriteria<dynamic>, List<Object>)>[
    (_filter<String>('name', ['Ada']), ['Ada']),
    (_filter<int>('count', [1]), ['1']),
    (_filter<double>('price', [1.5]), ['1.5']),
    (_filter<num>('score', [10]), ['10']),
    (_filter<bool>('active', [true]), [true]),
    (
      _filter<DateTime>('created', [
        DateTime(2025, 12, 31),
        DateTime(2026, 1, 2),
      ], Logic.between),
      ['12/31/2025 12:00 AM', '1/2/2026 12:00 AM'],
    ),
    (
      _filter<TimeOfDay>('opens', [const TimeOfDay(hour: 8, minute: 0)]),
      ['8:00 AM'],
    ),
    (
      _filter<Duration>('length', [
        const Duration(hours: -1, minutes: -2, microseconds: -3),
      ]),
      ['-62'],
    ),
    (
      _filter<Duration>('length', [
        const Duration(hours: -2),
        Duration.zero,
      ], Logic.between),
      ['-120', '0'],
    ),
    (_filter<int>('count', [2], Logic.lessThan), ['2']),
    (_filter<double>('price', [2.5], Logic.lessThan), ['2.5']),
    (_filter<num>('score', [15], Logic.lessThanOrEqualTo), ['15']),
    (
      _filter<TimeOfDay>('opens', [
        const TimeOfDay(hour: 9, minute: 0),
      ], Logic.lessThan),
      ['9:00 AM'],
    ),
    (_filter<Duration>('length', [], Logic.isNotNull), ['Is Not Null']),
    (_filter<_Level>('level', [_Level.low]), [true, false]),
  ];

  for (final (filter, shown) in matchesAda) {
    testWidgets(
      'restores a ${filter.fieldName} ${filter.logicalOperator.name} filter '
      'from JSON',
      (tester) async {
        final state = await _pump(tester);
        state.restoreState(_throughJson(filter));
        await tester.pumpAndSettle();

        expect(find.text('Ada'), findsOneWidget);
        expect(find.text('Zoe'), findsNothing);
        final column = state.widget.columns.firstWhere(
          (c) => c.fieldName == filter.fieldName,
        );
        expect(column.filterRules.criteria, filter);
        expect(state.criteria.filterBy, [filter]);

        await tester.tap(
          find.byKey(ValueKey('rdg-header-menu-${filter.fieldName}')),
        );
        await tester.pumpAndSettle();
        expect(_shownInMenu(tester), containsAllInOrder(shown));
        expect(_shownInMenu(tester), isNot(contains('null')));
      },
    );
  }

  testWidgets('initialState applies a filter from JSON', (tester) async {
    await _pump(tester, initialState: _throughJson(_filter<int>('count', [1])));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Zoe'), findsNothing);
  });

  testWidgets('updateFilterCriteria accepts a filter from JSON', (
    tester,
  ) async {
    final state = await _pump(tester);
    await state.updateFilterCriteria(
      _throughJson(_filter<int>('count', [1])).criteria.filterBy,
    );
    await tester.pumpAndSettle();
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Zoe'), findsNothing);
  });

  testWidgets('keeps the enum values that still exist', (tester) async {
    final state = await _pump(tester);
    state.restoreState(
      _throughJson(_filter<String>('level', ['low', 'retired'])),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Zoe'), findsNothing);
    expect(state.criteria.filterBy.single.values, [_Level.low]);
  });

  testWidgets('a saved enum value that no longer exists is not restored', (
    tester,
  ) async {
    final state = await _pump(tester);
    state.restoreState(_throughJson(_filter<String>('level', ['retired'])));
    await tester.pumpAndSettle();
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Zoe'), findsOneWidget);
    expect(state.criteria.filterBy, isEmpty);
  });

  testWidgets('sends a saved filter for a field without a column to loadData', (
    tester,
  ) async {
    final filter = _filter<String>('tenant', ['A']);
    final requests = <LoadCriteria>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Row>.serverSide(
            height: 600,
            pagingMode: PagingMode.pager,
            pageSize: 10,
            initialState: _throughJson(filter),
            loadData: (criteria) async {
              requests.add(criteria);
              return ListResponse<_Row>(
                totalCount: _rows.length,
                items: _rows,
                groups: [],
                aggregates: [],
              );
            },
            columns: _columns(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests.single.filterBy, [filter]);
  });
}
