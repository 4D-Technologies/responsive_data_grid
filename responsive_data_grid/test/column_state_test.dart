import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Row {
  final String name;
  final int age;

  const _Row(this.name, this.age);
}

const _rows = [_Row('Ada', 36), _Row('Grace', 45), _Row('Alan', 41)];

/// New objects every time, as an app that builds columns in `build` makes.
List<GridColumn<_Row, dynamic>> _columns({bool ageVisible = true}) => [
  StringColumn<_Row>(
    fieldName: 'name',
    header: const ColumnHeader(text: 'Name'),
    value: (row) => row.name,
    xsCols: 6,
  ),
  IntColumn<_Row>(
    fieldName: 'age',
    header: const ColumnHeader(text: 'Age', showFilter: true),
    value: (row) => row.age,
    visible: ageVisible,
    xsCols: 6,
  ),
];

void main() {
  final key = GlobalKey<ResponsiveDataGridState<_Row>>();
  late StateSetter rebuild;
  var ageVisible = true;
  List<GridColumn<_Row, dynamic>>? given;

  Future<List<GridColumn<_Row, dynamic>> Function()> pump(
    WidgetTester tester,
  ) async {
    ageVisible = true;
    given = null;
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late List<GridColumn<_Row, dynamic>> current;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              current = given ?? _columns(ageVisible: ageVisible);
              return ResponsiveDataGrid<_Row>.clientSide(
                key: key,
                items: _rows,
                height: 600,
                columns: current,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return () => current;
  }

  Future<void> rebuildParent(WidgetTester tester) async {
    rebuild(() {});
    await tester.pumpAndSettle();
  }

  testWidgets('column choices survive new column objects', (tester) async {
    final columns = await pump(tester);
    final grid = key.currentState!;
    grid.setColumnFrozen('name', true);
    grid.setColumnWidth('name', 123);
    grid.setColumnVisible('age', false);
    grid.setColumnSort(columns().first, OrderDirections.descending);
    await grid.setSearch('a');
    await tester.pumpAndSettle();

    await rebuildParent(tester);
    await rebuildParent(tester);

    final name = columns().first;
    expect(name.frozen, isTrue);
    expect(name.width, 123);
    expect(name.sortDirection, OrderDirections.descending);
    expect(name.filterRules.criteria?.values, ['a']);
    expect(columns().last.visible, isFalse);
    expect(find.text('Age'), findsNothing);

    // The kept choices feed the next load.
    await grid.refreshData();
    await tester.pumpAndSettle();
    expect(grid.criteria.orderBy.single.direction, OrderDirections.descending);
    expect(grid.criteria.filterBy.single.values, ['a']);
  });

  testWidgets('a value the parent changes wins', (tester) async {
    final columns = await pump(tester);
    key.currentState!.setColumnVisible('age', false);
    await tester.pumpAndSettle();

    rebuild(() => ageVisible = false);
    await tester.pumpAndSettle();
    expect(columns().last.visible, isFalse);

    rebuild(() => ageVisible = true);
    await tester.pumpAndSettle();
    expect(columns().last.visible, isTrue);
    expect(find.text('Age'), findsOneWidget);
  });

  testWidgets('sorting with a column from before a rebuild still sorts', (
    tester,
  ) async {
    final columns = await pump(tester);
    final stale = columns().first;
    await rebuildParent(tester);

    key.currentState!.setColumnSort(stale, OrderDirections.descending);
    await tester.pumpAndSettle();

    expect(columns().first.sortDirection, OrderDirections.descending);
    expect(key.currentState!.criteria.orderBy.single.fieldName, 'name');
  });

  testWidgets('a filter menu left open across a rebuild applies', (
    tester,
  ) async {
    final columns = await pump(tester);
    await tester.tap(find.byKey(const ValueKey('rdg-header-menu-age')));
    await tester.pumpAndSettle();
    await rebuildParent(tester);

    final menu = find.byKey(const ValueKey('rdg-column-menu'));
    final field = find.descendant(of: menu, matching: find.byType(TextField));
    await tester.tap(
      find.descendant(of: menu, matching: find.byType(DropdownButton<Logic?>)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Logic.equals.toString()).last);
    await tester.pumpAndSettle();
    await tester.enterText(field.first, '45');
    await tester.tap(find.text(LocalizedMessages.apply));
    await tester.pumpAndSettle();

    expect(columns().last.filterRules.criteria?.values, [45]);
    expect(find.text('Grace'), findsOneWidget);
    expect(find.text('Ada'), findsNothing);
  });

  testWidgets('sticky, max width and aggregations survive too', (tester) async {
    final columns = await pump(tester);
    const count = AggregateCriteria(
      fieldName: 'age',
      aggregation: Aggregations.count,
    );
    key.currentState!.setColumnWidth('age', 900, userResize: true);
    columns().last
      ..sticky = true
      ..maxWidth = 900
      ..aggregations = [count];

    await rebuildParent(tester);

    expect(columns().last.sticky, isTrue);
    expect(columns().last.maxWidth, 900);
    expect(columns().last.aggregations, [count]);
  });

  testWidgets('a filter, sort or width the parent changes wins', (
    tester,
  ) async {
    final columns = await pump(tester);
    key.currentState!.setColumnWidth('name', 123);
    key.currentState!.setColumnSort(columns().last, OrderDirections.ascending);
    await tester.pumpAndSettle();

    const count = AggregateCriteria(
      fieldName: 'name',
      aggregation: Aggregations.count,
    );
    final next = _columns();
    next.first
      ..aggregations = [count]
      ..width = 200
      ..sortDirection = OrderDirections.descending
      ..filterRules.criteria = FilterCriteria<String>(
        fieldName: 'name',
        op: Operators.and,
        logicalOperator: Logic.contains,
        values: ['G'],
      );
    rebuild(() => given = next);
    await tester.pumpAndSettle();

    expect(columns().first.aggregations, [count]);
    expect(columns().first.width, 200);
    expect(columns().first.sortDirection, OrderDirections.descending);
    expect(columns().first.filterRules.criteria?.values, ['G']);
    // One sort at a time.
    expect(columns().last.sortDirection, OrderDirections.notSet);
  });

  testWidgets('going back to earlier column objects keeps the newer choice', (
    tester,
  ) async {
    final first = _columns();
    final second = _columns();
    await pump(tester);
    rebuild(() => given = first);
    await tester.pumpAndSettle();
    key.currentState!.setColumnVisible('age', false);
    rebuild(() => given = second);
    await tester.pumpAndSettle();
    expect(second.last.visible, isFalse);
    key.currentState!.setColumnVisible('age', true);
    rebuild(() => given = first);
    await tester.pumpAndSettle();

    expect(first.last.visible, isTrue);
    expect(find.text('Age'), findsOneWidget);
  });

  testWidgets('restored column state survives a rebuild', (tester) async {
    final columns = await pump(tester);
    final grid = key.currentState!;
    grid.setColumnVisible('age', false);
    final hidden = grid.captureState();
    grid.setColumnVisible('age', true);
    grid.restoreState(hidden);
    await tester.pumpAndSettle();

    await rebuildParent(tester);

    expect(columns().last.visible, isFalse);
  });
}
