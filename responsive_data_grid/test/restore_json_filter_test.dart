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

List<GridColumn<_Row, dynamic>> _columns() => [
  StringColumn<_Row>(fieldName: 'name', value: (row) => row.name),
  IntColumn<_Row>(fieldName: 'count', value: (row) => row.count),
  DoubleColumn<_Row>(fieldName: 'price', value: (row) => row.price),
  NumColumn<_Row>(fieldName: 'score', value: (row) => row.score),
  BoolColumn<_Row>(fieldName: 'active', value: (row) => row.active),
  DateTimeColumn<_Row>(fieldName: 'created', value: (row) => row.created),
  TimeOfDayColumn<_Row>(fieldName: 'opens', value: (row) => row.opens),
  DurationColumn<_Row>(fieldName: 'length', value: (row) => row.length),
  EnumColumn<_Row, _Level>(
    fieldName: 'level',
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

void main() {
  final matchesAda = <FilterCriteria<dynamic>>[
    _filter<String>('name', ['Ada']),
    _filter<int>('count', [1]),
    _filter<double>('price', [1.5]),
    _filter<num>('score', [10]),
    _filter<bool>('active', [true]),
    _filter<DateTime>('created', [
      DateTime(2025, 12, 31),
      DateTime(2026, 1, 2),
    ], Logic.between),
    _filter<TimeOfDay>('opens', [const TimeOfDay(hour: 8, minute: 0)]),
    _filter<Duration>('length', [
      const Duration(hours: -1, minutes: -2, microseconds: -3),
    ]),
    _filter<Duration>('length', [], Logic.isNotNull),
    _filter<_Level>('level', [_Level.low]),
  ];

  for (final filter in matchesAda) {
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
      },
    );
  }

  testWidgets('initialState applies a filter from JSON', (tester) async {
    await _pump(
      tester,
      initialState: _throughJson(_filter<int>('count', [1])),
    );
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
