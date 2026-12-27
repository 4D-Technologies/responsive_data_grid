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
}) {
  final columns = [
    StringColumn<String>(
      fieldName: 'name',
      header: const ColumnHeader(text: 'Name', showFilter: true),
      value: (item) => item,
      xsCols: 12,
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
    expect(requests, everyElement(['tenant', 'name']));
  });

  testWidgets('a client grid ignores a filter naming no column', (
    tester,
  ) async {
    await tester.pumpWidget(_grid(filters: [_contains('a', 'tenant')]));
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
