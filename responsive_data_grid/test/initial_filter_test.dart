import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

FilterCriteria<String> _contains(String value, [String field = 'name']) =>
    FilterCriteria<String>(
      fieldName: field,
      op: Operators.and,
      logicalOperator: Logic.contains,
      values: [value],
    );

Widget _grid({
  List<FilterCriteria<dynamic>>? filters,
  String filter = 'ban',
  GridStateSnapshot? state,
  Future<ListResponse<String>?> Function(LoadCriteria)? load,
  List<String> fields = const ['name'],
}) {
  final columns = [
    for (final field in fields)
      StringColumn<String>(
        fieldName: field,
        header: ColumnHeader(text: field, showFilter: true),
        value: (item) => item,
        xsCols: 12 ~/ fields.length,
      ),
  ];
  final initial = LoadCriteria(filterBy: filters ?? [_contains(filter)]);
  return MaterialApp(
    home: Scaffold(
      body: load == null
          ? ResponsiveDataGrid<String>.clientSide(
              items: const ['apple', 'banana'],
              initialLoadCriteria: initial,
              initialState: state,
              columns: columns,
            )
          : ResponsiveDataGrid<String>.serverSide(
              loadData: load,
              initialLoadCriteria: initial,
              initialState: state,
              columns: columns,
            ),
    ),
  );
}

void main() {
  testWidgets('a client grid applies the initial filter', (tester) async {
    await tester.pumpWidget(_grid(filter: 'ban'));
    await tester.pumpAndSettle();

    expect(find.text('banana'), findsOneWidget);
    expect(find.text('apple'), findsNothing);
  });

  testWidgets('loadData receives the initial filter and its changes', (
    tester,
  ) async {
    final requests = <List<FilterCriteria<dynamic>>>[];
    Future<ListResponse<String>?> load(LoadCriteria criteria) async {
      requests.add(List.of(criteria.filterBy));
      return ListResponse<String>(
        items: [],
        totalCount: 0,
        aggregates: [],
        groups: [],
      );
    }

    await tester.pumpWidget(_grid(filter: 'ban', load: load));
    await tester.pumpAndSettle();
    expect(requests.last.map((f) => f.values.single), ['ban']);

    await tester.pumpWidget(_grid(filter: 'app', load: load));
    await tester.pumpAndSettle();
    expect(requests.last.map((f) => f.values.single), ['app']);
  });

  ResponsiveDataGridState<String> grid(WidgetTester tester) =>
      tester.state(find.byType(ResponsiveDataGrid<String>));

  testWidgets('a rebuild keeps what the user did to an unchanged filter', (
    tester,
  ) async {
    await tester.pumpWidget(_grid());
    await tester.pumpAndSettle();

    await grid(tester).updateFilterCriteria([_contains('app')]);
    await tester.pumpWidget(_grid());
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(find.text('banana'), findsNothing);
  });

  testWidgets('removing the initial filter shows the rows again', (
    tester,
  ) async {
    await tester.pumpWidget(_grid());
    await tester.pumpAndSettle();

    await tester.pumpWidget(_grid(filters: []));
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(find.text('banana'), findsOneWidget);
  });

  testWidgets('a filter naming no column goes to every loadData call', (
    tester,
  ) async {
    final requests = <List<String>>[];
    Future<ListResponse<String>?> load(LoadCriteria criteria) async {
      requests.add([for (final f in criteria.filterBy) f.fieldName]);
      return ListResponse<String>(
        items: [],
        totalCount: 200,
        aggregates: [],
        groups: [],
      );
    }

    await tester.pumpWidget(
      _grid(filters: [_contains('a', 'tenant'), _contains('b')], load: load),
    );
    await tester.pumpAndSettle();
    await grid(tester).updateFilterCriteria([]);
    await tester.pumpAndSettle();
    await grid(tester).setPage(2);
    await tester.pumpAndSettle();

    expect(requests.length, greaterThan(2));
    expect(requests, everyElement(['name', 'tenant']));
  });

  testWidgets('a client grid ignores a filter naming no column', (
    tester,
  ) async {
    await tester.pumpWidget(_grid(filters: [_contains('a', 'tenant')]));
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  List<List<String>> sent = [];
  Future<ListResponse<String>?> record(LoadCriteria criteria) async {
    sent.add([
      for (final f in criteria.filterBy) '${f.fieldName}=${f.values.single}',
    ]);
    return ListResponse<String>(
      items: [],
      totalCount: 0,
      aggregates: [],
      groups: [],
    );
  }

  setUp(() => sent = []);

  GridStateSnapshot saved(List<FilterCriteria<dynamic>> filters) =>
      GridStateSnapshot(
        pageNumber: 1,
        pageSize: 50,
        criteria: LoadCriteria(filterBy: filters),
        columns: const [],
      );

  testWidgets('a saved or restored state cannot drop or replace a filter '
      'naming no column', (tester) async {
    await tester.pumpWidget(
      _grid(
        filters: [_contains('b', 'tenant')],
        state: saved([_contains('x'), _contains('a', 'tenant')]),
        load: record,
      ),
    );
    await tester.pumpAndSettle();
    grid(tester).restoreState(saved([]));
    await tester.pumpAndSettle();

    expect(sent, [
      ['name=x', 'tenant=b'],
      ['tenant=b'],
    ]);
  });

  testWidgets('a saved filter naming no column stays until the filters are '
      'cleared', (tester) async {
    await tester.pumpWidget(
      _grid(filters: [], state: saved([_contains('a', 'team')]), load: record),
    );
    await tester.pumpAndSettle();
    await grid(tester).updateFilterCriteria([]);
    await grid(tester).clearFilters();
    await tester.pumpAndSettle();

    expect(sent, [
      ['team=a'],
      ['team=a'],
      <String>[],
    ]);
  });

  testWidgets('an initial filter given later replaces the saved one, after '
      'any saved `or`', (tester) async {
    final or = _contains('y', 'team').copyWith(op: () => Operators.or);
    final state = saved([_contains('old', 'tenant'), or]);
    await tester.pumpWidget(_grid(filters: [], state: state, load: record));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _grid(filters: [_contains('new', 'tenant')], state: state, load: record),
    );
    await tester.pumpAndSettle();

    expect(sent.last, ['team=y', 'tenant=new']);
  });

  testWidgets('a saved filter does not come back over the user\'s edit when '
      'its column does', (tester) async {
    Widget build(List<String> fields) => _grid(
      filters: [],
      fields: fields,
      state: saved([_contains('x', 'city')]),
      load: record,
    );
    for (final late in [false, true]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        build(late ? const ['name'] : const ['name', 'city']),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(const ['name', 'city']));
      await tester.pumpAndSettle();
      await grid(tester).updateFilterCriteria([_contains('user', 'city')]);
      await tester.pumpWidget(build(const ['name']));
      await tester.pumpAndSettle();
      expect(sent.last, isEmpty);
      await tester.pumpWidget(build(const ['name', 'city']));
      await tester.pumpAndSettle();
      // The column brings back what the user last set.
      expect(sent.last, ['city=user']);
    }
  });

  testWidgets('removing an initial filter does not uncover a saved one', (
    tester,
  ) async {
    for (final value in ['1', 'other']) {
      final state = saved([_contains(value, 'tenant')]);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _grid(filters: [_contains('1', 'tenant')], state: state, load: record),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(_grid(filters: [], state: state, load: record));
      await tester.pumpAndSettle();

      expect(sent.last, isEmpty);
    }
  });

  testWidgets('an initial filter given and then removed takes the saved one '
      'with it', (tester) async {
    final state = saved([_contains('old', 'tenant')]);
    for (final filters in [
      <FilterCriteria<dynamic>>[],
      [_contains('new', 'tenant')],
      <FilterCriteria<dynamic>>[],
    ]) {
      await tester.pumpWidget(
        _grid(filters: filters, state: state, load: record),
      );
      await tester.pumpAndSettle();
    }

    expect(sent.last, isEmpty);
  });

  testWidgets('an `or` column filter cannot get around a filter naming no '
      'column', (tester) async {
    await tester.pumpWidget(
      _grid(filters: [_contains('b', 'tenant'), _contains('x')], load: record),
    );
    await tester.pumpAndSettle();

    expect(sent.last, ['name=x', 'tenant=b']);
  });

  testWidgets('changing one initial filter keeps the user\'s others', (
    tester,
  ) async {
    Widget build(String city) => _grid(
      filters: [_contains('a'), _contains(city, 'city')],
      fields: const ['name', 'city'],
      load: record,
    );
    await tester.pumpWidget(build('x'));
    await tester.pumpAndSettle();
    await grid(tester).updateFilterCriteria([_contains('user')]);
    await tester.pumpWidget(build('y'));
    await tester.pumpAndSettle();

    expect(sent.last, ['name=user', 'city=y']);
  });

  testWidgets('a column added later takes its initial filter', (tester) async {
    Widget build(List<String> fields) =>
        _grid(filters: [_contains('x', 'city')], fields: fields, load: record);
    await tester.pumpWidget(build(const ['name']));
    await tester.pumpAndSettle();
    await tester.pumpWidget(build(const ['name', 'city']));
    await tester.pumpAndSettle();

    expect(sent.last, ['city=x']);
  });

  testWidgets('clearing a search puts the column filter back', (tester) async {
    await tester.pumpWidget(_grid(filter: 'a', load: record));
    await tester.pumpAndSettle();
    await grid(tester).setSearch('z');
    await grid(tester).setSearch('zz');
    await grid(tester).setSearch('');
    await tester.pumpAndSettle();

    expect(sent.last, ['name=a']);
  });

  testWidgets('saved state wins over the initial filter', (tester) async {
    await tester.pumpWidget(
      _grid(
        state: GridStateSnapshot(
          pageNumber: 1,
          pageSize: 50,
          criteria: LoadCriteria(filterBy: [_contains('app')]),
          columns: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(find.text('banana'), findsNothing);
  });
}
