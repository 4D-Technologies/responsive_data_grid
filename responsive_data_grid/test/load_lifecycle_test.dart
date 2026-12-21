import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Row {
  final String name;

  const _Row(this.name);
}

typedef _Load = Future<ListResponse<_Row>?> Function(LoadCriteria criteria);

final _columns = [
  StringColumn<_Row>(
    fieldName: 'name',
    header: const ColumnHeader(text: 'Name'),
    value: (row) => row.name,
    xsCols: 12,
  ),
];

ListResponse<_Row> _page(LoadCriteria criteria, {int total = 30}) {
  final skip = criteria.skip ?? 0;
  return ListResponse<_Row>(
    totalCount: total,
    items: [for (var i = skip; i < skip + 10 && i < total; i++) _Row('row $i')],
    groups: const [],
    aggregates: const [],
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Load load, {
  PagingMode mode = PagingMode.pager,
  GridStateSnapshot? snapshot,
  GlobalKey<ResponsiveDataGridState<_Row>>? gridKey,
  List<Object>? reported,
  bool grouped = false,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveDataGrid<_Row>.serverSide(
          key: gridKey,
          height: 600,
          pagingMode: mode,
          pageSize: 10,
          initialState: snapshot,
          initialLoadCriteria: grouped
              ? LoadCriteria(
                  groupBy: [
                    GroupCriteria(
                      fieldName: 'name',
                      direction: OrderDirections.ascending,
                      aggregates: const [],
                    ),
                  ],
                )
              : null,
          onLoadError: (error, _) => reported?.add(error),
          loadData: load,
          columns: _columns,
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _leave(WidgetTester tester) =>
    tester.pumpWidget(const MaterialApp(home: Scaffold()));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _snapshot = GridStateSnapshot(
  criteria: LoadCriteria(skip: 10, take: 10),
  pageNumber: 2,
  pageSize: 10,
  columns: [],
);

void main() {
  for (final fails in [false, true]) {
    final outcome = fails ? 'fails' : 'succeeds';
    for (final (name, mode, snapshot) in [
      ('pager', PagingMode.pager, null),
      ('infinite scroll', PagingMode.infiniteScroll, null),
      ('snapshot restore', PagingMode.pager, _snapshot),
    ]) {
      testWidgets('leaving a $name load that then $outcome is silent', (
        tester,
      ) async {
        final held = <Completer<ListResponse<_Row>?>>[];
        final criteria = <LoadCriteria>[];
        final reported = <Object>[];
        await _pump(
          tester,
          (c) {
            criteria.add(c);
            held.add(Completer());
            return held.last.future;
          },
          mode: mode,
          snapshot: snapshot,
          reported: reported,
        );
        await tester.pump(const Duration(milliseconds: 1));
        expect(held, isNotEmpty);

        await _leave(tester);
        for (var i = 0; i < held.length; i++) {
          fails
              ? held[i].completeError(StateError('down'))
              : held[i].complete(_page(criteria[i]));
        }
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(reported, isEmpty);
      });
    }
  }

  testWidgets('retry after a failed page loads that page', (tester) async {
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    final skips = <int?>[];
    var fail = false;
    await _pump(tester, (c) async {
      skips.add(c.skip);
      if (fail) throw StateError('down');
      return _page(c);
    }, gridKey: key);
    await _settle(tester);

    fail = true;
    await key.currentState!.setPage(2);
    await _settle(tester);
    fail = false;
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(skips.last, 10);
    expect(key.currentState!.pageNumber, 2);
    expect(find.text('row 10'), findsOneWidget);
    expect(find.text(LocalizedMessages.retry), findsNothing);
  });

  testWidgets('retry after a failed refresh reloads page 1', (tester) async {
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    var calls = 0;
    var fail = false;
    await _pump(tester, (c) async {
      calls++;
      if (fail) throw StateError('down');
      return _page(c);
    }, gridKey: key);
    await _settle(tester);
    await key.currentState!.setPage(2);
    await _settle(tester);

    fail = true;
    await key.currentState!.refreshData();
    await _settle(tester);
    final failed = calls;
    fail = false;
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(calls, failed + 1);
    expect(key.currentState!.pageNumber, 1);
    expect(find.text('row 0'), findsOneWidget);
  });

  testWidgets('a failed restore offers retry for the saved page', (
    tester,
  ) async {
    final skips = <int?>[];
    var fail = true;
    await _pump(tester, (c) async {
      skips.add(c.skip);
      if (fail) throw StateError('down');
      return _page(c);
    }, snapshot: _snapshot);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    fail = false;
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(skips.last, 10);
    expect(find.text('row 10'), findsOneWidget);
  });

  testWidgets('retry after overlapping refreshes reloads', (tester) async {
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    final held = <Completer<ListResponse<_Row>?>>[];
    final criteria = <LoadCriteria>[];
    var hold = false;
    await _pump(tester, (c) async {
      criteria.add(c);
      if (!hold) return _page(c);
      held.add(Completer());
      return held.last.future;
    }, gridKey: key);
    await _settle(tester);

    hold = true;
    final older = key.currentState!.setSearch('a');
    final newer = key.currentState!.setSearch('ab');
    held.first.complete(_page(criteria[1]));
    await older;
    held.last.completeError(StateError('down'));
    await newer;
    await _settle(tester);

    hold = false;
    final before = criteria.length;
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(criteria.length, before + 1);
    expect(find.text(LocalizedMessages.retry), findsNothing);
  });

  testWidgets('a failure from a replaced load shows nothing', (tester) async {
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    final held = <Completer<ListResponse<_Row>?>>[];
    final criteria = <LoadCriteria>[];
    var hold = false;
    await _pump(tester, (c) async {
      criteria.add(c);
      if (!hold) return _page(c);
      held.add(Completer());
      return held.last.future;
    }, gridKey: key);
    await _settle(tester);

    hold = true;
    final older = key.currentState!.setSearch('a');
    final newer = key.currentState!.setSearch('ab');
    held.last.complete(_page(criteria.last));
    await newer;
    held.first.completeError(StateError('down'));
    await older;
    await _settle(tester);

    expect(find.text(LocalizedMessages.retry), findsNothing);
    expect(find.text('row 0'), findsOneWidget);
  });

  testWidgets('a failed restoreState offers retry for the saved page', (
    tester,
  ) async {
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    final skips = <int?>[];
    var fail = false;
    await _pump(tester, (c) async {
      skips.add(c.skip);
      if (fail) throw StateError('down');
      return _page(c);
    }, gridKey: key);
    await _settle(tester);

    fail = true;
    key.currentState!.restoreState(_snapshot);
    await _settle(tester);
    expect(tester.takeException(), isNull);

    fail = false;
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(skips.last, 10);
    expect(find.text('row 10'), findsOneWidget);
  });

  testWidgets('grouped infinite scroll retry loads the failed page', (
    tester,
  ) async {
    var fail = true;
    var calls = 0;
    await _pump(
      tester,
      (c) async {
        calls++;
        if (fail) throw StateError('down');
        return ListResponse<_Row>(
          totalCount: 1,
          items: const [_Row('row 0')],
          groups: const [
            GroupResult(
              fieldName: 'name',
              value: 'row 0',
              aggregates: [],
              subGroups: [],
            ),
          ],
          aggregates: const [],
        );
      },
      mode: PagingMode.infiniteScroll,
      grouped: true,
    );
    await _settle(tester);
    expect(find.text(LocalizedMessages.retry), findsWidgets);

    fail = false;
    final before = calls;
    await tester.tap(find.text(LocalizedMessages.retry).last);
    await _settle(tester);

    expect(calls, greaterThan(before));
    expect(find.text(LocalizedMessages.retry), findsNothing);
    expect(find.textContaining('row 0'), findsWidgets);
  });

  testWidgets('infinite scroll retry loads the failed page', (tester) async {
    final skips = <int?>[];
    var fail = true;
    await _pump(tester, (c) async {
      skips.add(c.skip);
      if (fail && c.skip == 10) throw StateError('down');
      return _page(c);
    }, mode: PagingMode.infiniteScroll);
    await _settle(tester);
    // The second page does not fit until it is scrolled to.
    if (!skips.contains(10)) {
      await tester.drag(find.text('row 5'), const Offset(0, -2000));
      await _settle(tester);
    }
    expect(find.text(LocalizedMessages.retry), findsOneWidget);

    fail = false;
    skips.clear();
    await tester.tap(find.text(LocalizedMessages.retry));
    await _settle(tester);

    expect(skips.first, 10);
    expect(find.text(LocalizedMessages.retry), findsNothing);
  });
}
