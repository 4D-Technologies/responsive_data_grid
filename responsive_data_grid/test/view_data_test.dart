import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

typedef _Sale = ({int id, String region, int total});

const _sales = <_Sale>[
  (id: 1, region: 'North', total: 10),
  (id: 2, region: 'South', total: 20),
  (id: 3, region: 'East', total: 30),
];

ListResponse<_Sale> _response(List<_Sale> items, {int? total}) => ListResponse(
  totalCount: total ?? items.length,
  items: items,
  groups: const [],
  aggregates: const [
    AggregateResult(
      fieldName: 'total',
      aggregation: Aggregations.sum,
      result: 60,
    ),
  ],
);

List<GridColumn<_Sale, dynamic>> _columns({
  bool showId = true,
  bool freezeTotal = false,
}) => [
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
    editable: true,
    xsCols: 3,
  ),
  IntColumn<_Sale>(
    fieldName: 'total',
    header: const ColumnHeader(text: 'Total'),
    value: (row) => row.total,
    frozen: freezeTotal,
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

    seen.clear();
    await tester.tap(find.text('South'));
    await tester.pumpAndSettle();
    expect(seen, isNotEmpty);
    expect(seen.last.currentCell?.item, _sales[1]);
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

  testWidgets('keeps the old rows hidden while a failed load is retried', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    final columns = _columns();
    Widget grid(Future<ListResponse<_Sale>?> Function(LoadCriteria) load) =>
        ResponsiveDataGrid<_Sale>.serverSide(
          controller: controller,
          loadData: load,
          columns: columns,
          selectionMode: GridSelectionMode.single,
          pagingMode: PagingMode.pager,
        );
    await _pump(tester, grid((_) async => _response(_sales)));
    await tester.tap(find.text('South'));
    await tester.pumpAndSettle();

    final retry = Completer<ListResponse<_Sale>>();
    var calls = 0;
    await _pump(
      tester,
      grid((_) => calls++ == 0 ? throw StateError('offline') : retry.future),
    );
    unawaited(controller.refresh());
    await tester.pump();

    final data = controller.viewData!;
    expect(data.items, isEmpty);
    expect(data.selectedItems, isEmpty);
    expect(data.currentCell, isNull);
    expect(data.aggregates, isEmpty);
    expect(data.totalCount, 0);

    retry.complete(_response(_sales));
    await tester.pumpAndSettle();
    expect(seen.last.items, _sales);
  });

  testWidgets('leaves out the totals of a hidden column', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.clientSide(
        controller: controller,
        items: _sales,
        columns: _columns(),
      ),
    );

    controller.setColumnVisible('total', false);
    await tester.pumpAndSettle();

    expect(seen.last.aggregates, isEmpty);
  });

  testWidgets('notifies when the host freezes a column', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    Widget grid({required bool frozen}) => ResponsiveDataGrid<_Sale>.clientSide(
      controller: controller,
      items: _sales,
      columns: _columns(freezeTotal: frozen),
    );
    await _pump(tester, grid(frozen: false));
    seen.clear();

    await _pump(tester, grid(frozen: true));

    expect(
      [for (final c in seen.last.columns) c.fieldName],
      ['total', 'id', 'region'],
    );
  });

  for (final paging in [PagingMode.pager, PagingMode.infiniteScroll]) {
    testWidgets(
      'a refresh never shows old and new rows mixed (${paging.name})',
      (tester) async {
        final controller = ResponsiveDataGridController<_Sale>();
        final seen = _record(controller);
        var base = 0;
        await _pump(
          tester,
          ResponsiveDataGrid<_Sale>.serverSide(
            controller: controller,
            loadData: (criteria) async => _response([
              for (var i = criteria.skip!; i < criteria.skip! + 2 && i < 4; i++)
                (id: base + i, region: 'R${base + i}', total: i),
            ], total: 4),
            columns: _columns(),
            pageSize: 2,
            pagingMode: paging,
            height: 500,
          ),
        );
        seen.clear();

        base = 100;
        await controller.refresh();
        await tester.pumpAndSettle();

        expect(seen, isNotEmpty);
        for (final data in seen) {
          expect(data.items.where((row) => row.id < 100), isEmpty);
        }
      },
    );
  }

  testWidgets('notifies when grouped infinite scroll loads rows', (
    tester,
  ) async {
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
        initialLoadCriteria: LoadCriteria(
          groupBy: [
            GroupCriteria(
              fieldName: 'region',
              aggregates: [],
              direction: OrderDirections.ascending,
            ),
          ],
        ),
        height: 500,
      ),
    );

    expect(seen.last.items, unorderedEquals(_sales));
    expect([for (final c in seen.last.groupColumns) c.fieldName], ['region']);
  });

  testWidgets('notifies when a paste saves', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    final seen = _record(controller);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': 'West'}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    var saved = false;
    await _pump(
      tester,
      ResponsiveDataGrid<_Sale>.clientSide(
        controller: controller,
        items: _sales,
        columns: _columns(),
        selectionMode: GridSelectionMode.cell,
        editMode: GridEditMode.inCell,
        onCellCommit: (row, field, value) {
          saved = true;
          return null;
        },
      ),
    );
    await tester.tap(find.text('South'));
    await tester.pumpAndSettle();
    seen.clear();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(saved, isTrue);
    expect(seen, hasLength(1));
  });

  for (final (name, fail) in [('loads', false), ('fails', true)]) {
    testWidgets('notifies when a saved first page $name', (tester) async {
      final controller = ResponsiveDataGridController<_Sale>();
      final seen = _record(controller);
      await _pump(
        tester,
        ResponsiveDataGrid<_Sale>.serverSide(
          controller: controller,
          loadData: (_) async =>
              fail ? throw StateError('offline') : _response(_sales),
          columns: _columns(),
          // Infinite scroll would notify for the rows on its own.
          pagingMode: PagingMode.pager,
          initialState: GridStateSnapshot(
            pageNumber: 1,
            pageSize: 50,
            criteria: LoadCriteria(),
            columns: const [],
          ),
        ),
      );

      expect(seen, isNotEmpty);
      expect(seen.last.items, fail ? isEmpty : _sales);
    });
  }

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
