import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Person {
  final int id;
  final String name;

  const _Person(this.id, this.name);
}

List<GridColumn<_Person, dynamic>> _columns() {
  return [
    IntColumn<_Person>(
      fieldName: 'id',
      header: const ColumnHeader(text: 'Id'),
      value: (row) => row.id,
      xsCols: 4,
    ),
    StringColumn<_Person>(
      fieldName: 'name',
      header: const ColumnHeader(text: 'Name'),
      value: (row) => row.name,
      xsCols: 8,
    ),
  ];
}

Future<void> _pumpPagerGrid(
  WidgetTester tester, {
  required List<_Person> items,
  int pageSize = 10,
  List<int> pageSizeOptions = const [10, 25, 50, 100],
  Size size = const Size(900, 700),
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SizedBox(
          width: size.width,
          height: size.height,
          child: ResponsiveDataGrid<_Person>.clientSide(
            height: size.height - 24,
            pagingMode: PagingMode.pager,
            pageSize: pageSize,
            pageSizeOptions: pageSizeOptions,
            items: items,
            columns: _columns(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<_Person> _people(int count) {
  return [for (var i = 1; i <= count; i++) _Person(i, 'Person $i')];
}

int _pageButtonCount(WidgetTester tester) {
  return find
      .byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key as ValueKey<String>).value.startsWith(
              'rdg-pager-page-',
            ),
      )
      .evaluate()
      .length;
}

void main() {
  group('compactPagerPages', () {
    test('returns an empty list when there are no pages', () {
      expect(
        compactPagerPages(pageCount: 0, currentPage: 1, maxSlots: 7),
        isEmpty,
      );
    });

    test('returns every page when they fit', () {
      expect(compactPagerPages(pageCount: 5, currentPage: 3, maxSlots: 7), [
        1,
        2,
        3,
        4,
        5,
      ]);
    });

    test('keeps a window around the current page with ellipses', () {
      expect(compactPagerPages(pageCount: 20, currentPage: 10, maxSlots: 7), [
        1,
        null,
        9,
        10,
        11,
        null,
        20,
      ]);
    });

    test('does not ellipsize the start when current is near page 1', () {
      expect(compactPagerPages(pageCount: 20, currentPage: 1, maxSlots: 7), [
        1,
        2,
        3,
        4,
        5,
        null,
        20,
      ]);
    });

    test('does not ellipsize the end when current is near the last page', () {
      expect(compactPagerPages(pageCount: 20, currentPage: 20, maxSlots: 7), [
        1,
        null,
        16,
        17,
        18,
        19,
        20,
      ]);
    });

    test('never returns more items than maxSlots', () {
      expect(compactPagerPages(pageCount: 20, currentPage: 10, maxSlots: 1), [
        10,
      ]);
      expect(
        compactPagerPages(pageCount: 20, currentPage: 10, maxSlots: 3).length,
        lessThanOrEqualTo(3),
      );
      expect(
        compactPagerPages(pageCount: 20, currentPage: 10, maxSlots: 3),
        contains(10),
      );
    });
  });

  group('pagerRangeLabel', () {
    setUp(() => Intl.defaultLocale = 'en_US');
    tearDown(() => Intl.defaultLocale = null);

    test('describes an empty dataset without using page 0', () {
      expect(
        pagerRangeLabel(pageNumber: 1, pageSize: 50, totalCount: 0),
        '0–0 of 0',
      );
    });

    test('describes the current slice', () {
      expect(
        pagerRangeLabel(pageNumber: 1, pageSize: 50, totalCount: 1234),
        '1–50 of 1,234',
      );
      expect(
        pagerRangeLabel(pageNumber: 25, pageSize: 50, totalCount: 1234),
        '1,201–1,234 of 1,234',
      );
    });
  });

  testWidgets('shows range text and numbered pages', (tester) async {
    await _pumpPagerGrid(tester, items: _people(95), pageSize: 10);

    expect(find.text('1–10 of 95'), findsOneWidget);
    expect(find.byKey(const ValueKey('rdg-pager-page-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('rdg-pager-page-2')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rdg-pager-page-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('11–20 of 95'), findsOneWidget);
    expect(find.text('Person 11'), findsOneWidget);
    expect(find.text('Person 1'), findsNothing);
  });

  testWidgets('disables first/prev on page 1 and next/last on the last page', (
    tester,
  ) async {
    await _pumpPagerGrid(tester, items: _people(15), pageSize: 10);

    await tester.tap(find.byTooltip('First page'));
    await tester.pump();
    expect(find.text('1–10 of 15'), findsOneWidget);

    await tester.tap(find.byTooltip('Last page'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('11–15 of 15'), findsOneWidget);

    await tester.tap(find.byTooltip('Last page'));
    await tester.pump();
    expect(find.text('11–15 of 15'), findsOneWidget);
  });

  testWidgets('empty dataset shows no pager', (tester) async {
    await _pumpPagerGrid(tester, items: const []);

    expect(find.byKey(const ValueKey('rdg-pager')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page-size selector reloads the first page', (tester) async {
    await _pumpPagerGrid(tester, items: _people(95), pageSize: 10);

    await tester.tap(find.byKey(const ValueKey('rdg-pager-page-size')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('1–25 of 95'), findsOneWidget);
    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('Person 11'), findsOneWidget);
  });

  testWidgets('a long grouped range fits a narrow pager', (tester) async {
    Intl.defaultLocale = 'en_US';
    addTearDown(() => Intl.defaultLocale = null);
    tester.view.physicalSize = const Size(360, 200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => PagerWidget(
              pageNumber: 400,
              totalCount: 98186,
              pageSize: 200,
              setPage: (_) {},
              setPageSize: (_) {},
              theme: Theme.of(context),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('79,801–80,000 of 98,186'), findsOneWidget);
  });

  for (final (rows, range) in [(0, null), (10, null), (11, '1–11 of 11')]) {
    testWidgets('one page of $rows rows', (tester) async {
      await _pumpPagerGrid(tester, items: _people(rows), pageSize: 100);
      await tester.pumpAndSettle();

      expect(find.byTooltip(GridLocalizations.en.nextPage), findsNothing);
      expect(find.byTooltip(GridLocalizations.en.firstPage), findsNothing);
      expect(find.byKey(const ValueKey('rdg-pager-page-1')), findsNothing);
      expect(
        find.byKey(const ValueKey('rdg-pager')),
        range == null ? findsNothing : findsOneWidget,
      );
      if (range != null) {
        expect(find.text(range), findsOneWidget);
        expect(
          find.byKey(const ValueKey('rdg-pager-page-size')),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.text(range)).right,
          greaterThan(700),
          reason: 'the range stays at the end',
        );
      }
    });
  }

  for (final total in [0, 5]) {
    testWidgets('page 3 of $total rows keeps the way back', (tester) async {
      final asked = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => PagerWidget(
                pageNumber: 3,
                totalCount: total,
                pageSize: 10,
                pageSizeOptions: const [2, 10],
                setPage: asked.add,
                theme: Theme.of(context),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip(GridLocalizations.en.nextPage));
      await tester.tap(find.byTooltip(GridLocalizations.en.lastPage));
      expect(asked, isEmpty);
      await tester.tap(find.byTooltip(GridLocalizations.en.firstPage));
      await tester.tap(find.byTooltip(GridLocalizations.en.previousPage));
      expect(asked, [1, 1]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a one-page pager leaves keys alone', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => PagerWidget(
              pageNumber: 1,
              totalCount: 11,
              pageSize: 100,
              pageSizeOptions: const [10, 100],
              setPage: (_) {},
              theme: Theme.of(context),
            ),
          ),
        ),
      ),
    );
    final pager = tester.widget<Focus>(find.byKey(const ValueKey('rdg-pager')));
    final result = pager.onKeyEvent!(
      FocusNode(),
      const KeyDownEvent(
        physicalKey: PhysicalKeyboardKey.arrowLeft,
        logicalKey: LogicalKeyboardKey.arrowLeft,
        timeStamp: Duration.zero,
      ),
    );
    expect(result, KeyEventResult.ignored);
  });

  testWidgets('no size options and one page shows no pager', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => PagerWidget(
              pageNumber: 1,
              totalCount: 60,
              pageSize: 100,
              pageSizeOptions: const [],
              setPage: (_) {},
              theme: Theme.of(context),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('rdg-pager')), findsNothing);
  });

  testWidgets('the pager stays while a new page size loads and if it fails', (
    tester,
  ) async {
    final held = <Completer<ListResponse<_Person>?>>[];
    final people = _people(60);
    ListResponse<_Person> page() => ListResponse<_Person>(
      totalCount: 60,
      items: people.take(10).toList(),
      groups: const [],
      aggregates: const [],
    );
    var hold = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Person>.serverSide(
            height: 500,
            pagingMode: PagingMode.pager,
            pageSize: 10,
            pageSizeOptions: const [10, 100],
            loadData: (criteria) async {
              if (!hold) return page();
              held.add(Completer());
              return held.last.future;
            },
            columns: _columns(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    hold = true;
    await tester.tap(find.byKey(const ValueKey('rdg-pager-page-size')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100').last);
    await tester.pump(const Duration(milliseconds: 500));

    expect(held, hasLength(1));
    expect(find.byKey(const ValueKey('rdg-pager')), findsOneWidget);
    held.single.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rdg-pager')), findsOneWidget);
  });

  testWidgets('the page size picker has a dropdown arrow and fits a phone', (
    tester,
  ) async {
    // Buttons and text get different colours, so the arrow has to pick one.
    final base = ThemeData();
    final grid = ResponsiveDataGridTheme.fromTheme(base);
    await _pumpPagerGrid(
      tester,
      items: _people(2000),
      pageSize: 100,
      size: const Size(320, 640),
      theme: base.copyWith(
        extensions: <ThemeExtension<dynamic>>[
          grid.copyWith(
            pager: grid.pager.copyWith(iconColor: const Color(0xFF00FF00)),
          ),
        ],
      ),
    );

    Finder inPicker(Finder matching) => find.descendant(
      of: find.byKey(const ValueKey('rdg-pager-page-size')),
      matching: matching,
    );
    final arrow = inPicker(find.byIcon(Icons.arrow_drop_down));
    expect(arrow, findsOneWidget);
    expect(
      tester.widget<Icon>(arrow).color,
      tester.widget<Text>(inPicker(find.text('100'))).style!.color,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the arrow adds no width to a narrow pager with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpPagerGrid(
      tester,
      items: _people(20000),
      pageSize: 100,
      size: const Size(288, 640),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone pager keeps previous, next and the whole range', (
    tester,
  ) async {
    await _pumpPagerGrid(
      tester,
      items: _people(20000),
      size: const Size(320, 640),
    );

    expect(find.byTooltip('Previous page'), findsOneWidget);
    expect(find.byTooltip('Next page'), findsOneWidget);
    expect(find.byTooltip('First page'), findsNothing);
    expect(find.byTooltip('Last page'), findsNothing);
    expect(find.byKey(const ValueKey('rdg-pager-page-1')), findsNothing);
    final range = tester.renderObject<RenderParagraph>(
      find.textContaining('1–10'),
    );
    expect(range.didExceedMaxLines, isFalse);
    expect(
      find.byKey(const ValueKey('rdg-pager-page-size')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide pager keeps every control', (tester) async {
    await _pumpPagerGrid(tester, items: _people(20000));

    expect(find.byTooltip('First page'), findsOneWidget);
    expect(find.byTooltip('Last page'), findsOneWidget);
    expect(_pageButtonCount(tester), greaterThan(1));
  });

  testWidgets('page number buttons are never shrunk to fit', (tester) async {
    for (var width = 500.0; width <= 1200; width += 50) {
      await tester.pumpWidget(const SizedBox());
      await _pumpPagerGrid(
        tester,
        items: _people(20000),
        size: Size(width, 700),
      );

      final current = find.byKey(const ValueKey('rdg-pager-page-1'));
      if (current.evaluate().isEmpty) continue;
      expect(tester.getRect(current).width, 36, reason: 'at $width');
    }
  });

  testWidgets('narrow width shows fewer page number buttons', (tester) async {
    await _pumpPagerGrid(
      tester,
      items: _people(200),
      pageSize: 10,
      size: const Size(900, 700),
    );
    final wideCount = _pageButtonCount(tester);

    await _pumpPagerGrid(
      tester,
      items: _people(200),
      pageSize: 10,
      size: const Size(360, 700),
    );
    final narrowCount = _pageButtonCount(tester);

    expect(wideCount, greaterThan(narrowCount));
    expect(narrowCount, greaterThan(0));
  });

  testWidgets('arrow keys move the page when the pager is focused', (
    tester,
  ) async {
    await _pumpPagerGrid(tester, items: _people(30), pageSize: 10);

    final pagerChild = tester.element(
      find
          .descendant(
            of: find.byKey(const ValueKey('rdg-pager')),
            matching: find.byType(Row),
          )
          .first,
    );
    Focus.of(pagerChild).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('11–20 of 30'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('1–10 of 30'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('21–30 of 30'), findsOneWidget);
  });
}
