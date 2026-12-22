import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Person {
  final int id;
  final String name;

  const _Person(this.id, this.name);
}

List<GridColumn<_Person, dynamic>> _columns() => [
  IntColumn<_Person>(
    fieldName: 'id',
    header: const ColumnHeader(text: 'Id', showOrderBy: true),
    value: (row) => row.id,
    xsCols: 4,
  ),
  StringColumn<_Person>(
    fieldName: 'name',
    header: const ColumnHeader(text: 'Name', showFilter: true),
    value: (row) => row.name,
    xsCols: 8,
  ),
];

Future<ResponsiveDataGridState<_Person>> _pump(
  WidgetTester tester, {
  GridStateSnapshot? initialState,
  void Function(GridStateSnapshot)? onStateChanged,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final key = GlobalKey<ResponsiveDataGridState<_Person>>();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 900,
          height: 600,
          child: ResponsiveDataGrid<_Person>.clientSide(
            key: key,
            height: 500,
            pagingMode: PagingMode.pager,
            pageSize: 10,
            initialState: initialState,
            onStateChanged: onStateChanged,
            items: const [_Person(2, 'Zoe'), _Person(1, 'Ada')],
            columns: _columns(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return key.currentState!;
}

/// Pages of one row each, out of [total], loaded when [gate] allows.
Future<List<int>> _pumpServer(
  WidgetTester tester, {
  required ResponsiveDataGridController<_Person> controller,
  Future<void> Function(int page)? gate,
  int total = 5,
}) async {
  final pages = <int>[];
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveDataGrid<_Person>.serverSide(
          controller: controller,
          onStateChanged: (state) => pages.add(state.pageNumber),
          height: 500,
          pagingMode: PagingMode.pager,
          pageSize: 1,
          loadData: (criteria) async {
            final page = criteria.skip! + 1;
            await gate?.call(page);
            return ListResponse(
              totalCount: total,
              items: [_Person(page, 'Person $page')],
              groups: const [],
              aggregates: const [],
            );
          },
          columns: _columns(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  pages.clear();
  return pages;
}

void main() {
  testWidgets('a failed page load reports only once it is retried', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    var fail = true;
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (page == 2 && fail) throw StateError('offline');
      },
    );

    await controller.setPage(2);
    await tester.pumpAndSettle();
    expect(pages, isEmpty);

    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(pages, [2]);
  });

  testWidgets('a page load overtaken by another is not reported', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final second = Completer<void>();
    final third = Completer<void>();
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (page == 2) await second.future;
        if (page == 3) await third.future;
      },
    );

    final toSecond = controller.setPage(2);
    await tester.pump();
    final toThird = controller.setPage(3);
    await tester.pump();
    second.complete();
    await toSecond;
    expect(pages, isEmpty);

    third.complete();
    await toThird;
    await tester.pumpAndSettle();
    expect(pages, [3]);
  });

  testWidgets('an older page failing does not silence the newer one', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final second = Completer<void>();
    final third = Completer<void>();
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (page == 2) await second.future;
        if (page == 3) await third.future;
      },
    );

    final toSecond = controller.setPage(2);
    await tester.pump();
    final toThird = controller.setPage(3);
    await tester.pump();
    second.completeError(StateError('offline'));
    await toSecond;
    third.complete();
    await toThird;
    await tester.pumpAndSettle();

    expect(pages, [3]);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('a page change during a refresh happens after it', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final first = Completer<void>();
    var hold = false;
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (page == 1 && hold) await first.future;
      },
    );

    hold = true;
    final refresh = controller.refresh();
    await tester.pump();
    final turn = controller.setPage(2);
    await tester.pump();
    first.complete();
    await refresh;
    await turn;
    await tester.pumpAndSettle();

    expect(pages.last, 2);
    expect(controller.viewData!.items.single.id, 2);
  });

  testWidgets('a turn waiting on a replaced refresh is dropped', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final slow = Completer<void>();
    var holdNext = false;
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (holdNext) {
          holdNext = false;
          await slow.future;
        }
      },
    );

    holdNext = true;
    final first = controller.refresh();
    await tester.pump();
    final turn = controller.setPage(2);
    await tester.pump();
    await controller.refresh();
    await tester.pumpAndSettle();
    await controller.setPage(4);
    await tester.pumpAndSettle();
    pages.clear();

    slow.complete();
    await first;
    await turn;
    await tester.pumpAndSettle();

    expect(controller.pageNumber, 4);
    expect(pages, isNot(contains(2)));
  });

  testWidgets('pages from before a failed refresh are not served again', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final first = Completer<void>();
    var hold = false;
    final loaded = <int>[];
    await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        loaded.add(page);
        if (page == 1 && hold) await first.future;
      },
    );

    hold = true;
    final refresh = controller.refresh();
    await tester.pump();
    final turn = controller.setPage(2);
    first.completeError(StateError('offline'));
    await refresh;
    await turn;
    await tester.pumpAndSettle();

    hold = false;
    loaded.clear();
    await controller.setPage(1);
    await tester.pumpAndSettle();

    expect(loaded, contains(1));
  });

  testWidgets('a page load overtaken by a refresh is not reported', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Person>();
    final second = Completer<void>();
    final pages = await _pumpServer(
      tester,
      controller: controller,
      gate: (page) async {
        if (page == 2) await second.future;
      },
    );

    final toSecond = controller.setPage(2);
    await tester.pump();
    await controller.refresh();
    second.complete();
    await toSecond;
    await tester.pumpAndSettle();
    expect(pages, [1]);
  });

  testWidgets('restoring a page past the end reports once', (tester) async {
    final controller = ResponsiveDataGridController<_Person>();
    final pages = await _pumpServer(tester, controller: controller);
    final state = controller.captureState()!;

    controller.restoreState(
      GridStateSnapshot(
        pageNumber: 9,
        pageSize: state.pageSize,
        criteria: state.criteria,
        columns: state.columns,
      ),
    );
    await tester.pumpAndSettle();

    expect(pages, [5]);
  });

  testWidgets('onStateChanged reports each page change once', (tester) async {
    final pages = <int>[];
    final controller = ResponsiveDataGridController<_Person>();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            onStateChanged: (state) => pages.add(state.pageNumber),
            height: 500,
            pagingMode: PagingMode.pager,
            pageSize: 1,
            items: const [_Person(2, 'Zoe'), _Person(1, 'Ada')],
            columns: _columns(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    pages.clear();

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(pages, [2]);

    pages.clear();
    await controller.setPage(1);
    await tester.pumpAndSettle();
    expect(pages, [1]);

    pages.clear();
    await controller.refresh();
    await tester.pumpAndSettle();
    expect(pages, [1]);
  });

  test('snapshot JSON round-trips column and page fields', () {
    final snapshot = GridStateSnapshot(
      pageNumber: 2,
      pageSize: 25,
      criteria: LoadCriteria(take: 25, skip: 25),
      columns: const [
        GridColumnSnapshot(
          fieldName: 'name',
          visible: false,
          frozen: true,
          sticky: true,
          width: 120,
        ),
      ],
    );
    final restored = GridStateSnapshot.fromJson(snapshot.toJson());
    expect(restored.pageNumber, 2);
    expect(restored.pageSize, 25);
    expect(restored.columns.single.visible, isFalse);
    expect(restored.columns.single.frozen, isTrue);
    expect(restored.columns.single.sticky, isTrue);
    expect(restored.columns.single.width, 120);
  });

  testWidgets('restore hides a column and keeps it hidden', (tester) async {
    final state = await _pump(tester);
    state.setColumnVisible('id', false);
    await tester.pump();
    expect(find.text('Id'), findsNothing);

    final snapshot = state.captureState();
    await _pump(tester, initialState: snapshot);
    expect(find.text('Id'), findsNothing);
    expect(find.text('Name'), findsOneWidget);
  });

  testWidgets('restore reapplies sort', (tester) async {
    final state = await _pump(tester);
    state.setColumnSort(
      state.widget.columns.firstWhere((c) => c.fieldName == 'name'),
      OrderDirections.ascending,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final snapshot = state.captureState();
    await _pump(tester, initialState: snapshot);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final ada = tester.getTopLeft(find.text('Ada').first);
    final zoe = tester.getTopLeft(find.text('Zoe').first);
    expect(ada.dy, lessThan(zoe.dy));
  });
}
