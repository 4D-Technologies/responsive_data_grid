import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

typedef _Sale = ({int id, String region, int total});

const _sales = <_Sale>[
  (id: 1, region: 'North', total: 10),
  (id: 2, region: 'South', total: 20),
  (id: 3, region: 'East', total: 30),
];

List<GridColumn<_Sale, dynamic>> _columns({bool showId = true}) => [
  IntColumn<_Sale>(
    fieldName: 'id',
    header: const ColumnHeader(text: 'Id'),
    value: (row) => row.id,
    visible: showId,
    xsCols: 3,
  ),
  StringColumn<_Sale>(
    fieldName: 'region',
    header: const ColumnHeader(text: 'Region'),
    value: (row) => row.region,
    xsCols: 3,
  ),
  IntColumn<_Sale>(
    fieldName: 'total',
    header: const ColumnHeader(text: 'Total'),
    value: (row) => row.total,
    aggregations: [
      const AggregateCriteria(
        fieldName: 'total',
        aggregation: Aggregations.sum,
      ),
    ],
    xsCols: 6,
  ),
];

Future<void> _pump(WidgetTester tester, Widget grid) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: grid)));
  await tester.pumpAndSettle();
}

/// The view as each notification left it.
List<GridViewData<_Sale>> _record(
  ResponsiveDataGridController<_Sale> controller,
) {
  final seen = <GridViewData<_Sale>>[];
  controller.addListener(() {
    final data = controller.viewData;
    if (data != null) seen.add(data);
  });
  addTearDown(controller.dispose);
  return seen;
}

void main() {
  testWidgets('holds the rows, columns and totals of the view', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    expect(controller.viewData, isNull);

    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.clientSide(
        controller: controller,
        items: _sales,
        columns: _columns(),
        pageSize: 2,
        pagingMode: PagingMode.pager,
      ),
    );

    final data = seen.last;
    expect(data.items, _sales.take(2));
    expect(data.selectedItems, isEmpty);
    expect(data.currentCell, isNull);
    expect(
      [for (final c in data.columns) c.fieldName],
      ['id', 'region', 'total'],
    );
    expect(data.aggregates.single.fieldName, 'total');
    expect(data.aggregates.single.result, 60);
    expect(data.totalCount, 3);
    expect(() => data.items.add(_sales.last), throwsUnsupportedError);

    controller.setColumnVisible('region', false);
    expect([for (final c in seen.last.columns) c.fieldName], ['id', 'total']);
  });

  testWidgets('notifies when the pager changes page', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.clientSide(
        controller: controller,
        items: _sales,
        columns: _columns(),
        pageSize: 2,
        pagingMode: PagingMode.pager,
        height: 500,
      ),
    );
    seen.clear();

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();

    expect(seen.last.items, [_sales.last]);
  });

  testWidgets('notifies when infinite scroll loads more rows', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.clientSide(
        controller: controller,
        items: _sales,
        columns: _columns(),
        pageSize: 2,
        pagingMode: PagingMode.infiniteScroll,
        height: 500,
      ),
    );

    expect(seen.last.items, _sales);
  });

  testWidgets('notifies on a selection the host or the user sets', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    final columns = _columns();
    Widget grid(Set<_Sale> selected) => ResponsiveDataGrid<_Sale>.clientSide(
      controller: controller,
      items: _sales,
      columns: columns,
      selectionMode: GridSelectionMode.multiple,
      selectedItems: selected,
    );
    await _pump(tester, grid({}));
    seen.clear();

    await _pump(tester, grid({_sales.first}));

    expect(seen.last.selectedItems, {_sales.first});
  });

  testWidgets('notifies when the host hides a column', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    Widget grid({required bool showId}) => ResponsiveDataGrid<_Sale>.clientSide(
      controller: controller,
      items: _sales,
      columns: _columns(showId: showId),
    );
    await _pump(tester, grid(showId: true));
    seen.clear();

    await _pump(tester, grid(showId: false));

    expect(
      [for (final c in seen.last.columns) c.fieldName],
      ['region', 'total'],
    );
  });

  testWidgets('a failed load has no rows or totals', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    var fail = false;
    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.serverSide(
        controller: controller,
        loadData: (criteria) async => fail
            ? throw StateError('offline')
            : ListResponse(
                totalCount: 3,
                items: _sales,
                groups: const [],
                aggregates: const [],
              ),
        columns: _columns(),
      ),
    );
    expect(seen.last.items, _sales);

    fail = true;
    await controller.refresh();
    await tester.pumpAndSettle();

    expect(seen.last.items, isEmpty);
    expect(seen.last.totalCount, 0);
  });

  testWidgets('a listener can draw a chart from the view', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      Column(
        children: [
          Expanded(
            child: ResponsiveDataGrid<_Sale>.clientSide(
              controller: controller,
              items: _sales,
              columns: _columns(),
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Text(
              'bars: ${[for (final row in controller.viewData?.items ?? const <_Sale>[]) row.total].join(',')}',
            ),
          ),
        ],
      ),
    );

    expect(find.text('bars: 10,20,30'), findsOneWidget);
  });
}
