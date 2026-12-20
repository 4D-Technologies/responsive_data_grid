import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

const _sum = AggregateCriteria(
  fieldName: 'amount',
  aggregation: Aggregations.sum,
);

const _fields = ['article', 'type', 'entity', 'status', 'amount'];

StringColumn<int> _column(
  String name, {
  int? xs,
  int? sm,
  int? md,
  int? lg,
  int? xl,
  double? width,
  double? minWidth,
  double? maxWidth,
}) => StringColumn<int>(
  fieldName: name,
  header: ColumnHeader(text: name, showOrderBy: true),
  value: (row) => '$name $row',
  xsCols: xs,
  smallCols: sm,
  mediumCols: md,
  largeCols: lg,
  xlCols: xl,
  width: width,
  minWidth: minWidth,
  maxWidth: maxWidth,
);

List<GridColumn<int, dynamic>> _catalogColumns() => [
  _column('article', xs: 5, lg: 4, xl: 3),
  _column('type', xs: 3, lg: 2, xl: 2),
  _column('entity', xs: 4, lg: 3, xl: 2),
  _column('status', xs: 4, lg: 2, xl: 2),
  IntColumn<int>(
    fieldName: 'amount',
    header: const ColumnHeader(text: 'amount', showAggregations: true),
    value: (row) => row,
    aggregations: const [_sum],
    xsCols: 4,
    largeCols: 1,
    xlCols: 3,
  ),
];

Future<ResponsiveDataGridState<int>> _pump(
  WidgetTester tester,
  double width, {
  required List<GridColumn<int, dynamic>> columns,
  double? gridWidth,
  PagingMode pagingMode = PagingMode.pager,
  bool grouped = false,
  bool detail = false,
  bool reorder = false,
  TextDirection direction = TextDirection.ltr,
  List<GridHeaderGroup>? headerGroups,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final key = GlobalKey<ResponsiveDataGridState<int>>();
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: gridWidth ?? width,
              child: ResponsiveDataGrid<int>.clientSide(
                key: key,
                height: 800,
                layoutMode: GridLayoutMode.responsive,
                filterable: FilterableMode.row,
                pagingMode: pagingMode,
                allowAggregations: true,
                allowGrouping: grouped,
                detailBuilder: detail ? (context, row) => Text('$row') : null,
                initialLoadCriteria: LoadCriteria(
                  aggregates: const [_sum],
                  groupBy: grouped
                      ? [
                          GroupCriteria(
                            fieldName: 'type',
                            aggregates: const [_sum],
                            direction: OrderDirections.ascending,
                          ),
                        ]
                      : null,
                ),
                allowRowReorder: reorder,
                headerGroups: headerGroups,
                items: const [1, 2, 3],
                columns: columns,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  return key.currentState!;
}

Finder _header(String field) => find.byKey(ValueKey('rdg-header-cell-$field'));

double _width(WidgetTester tester, String field) =>
    tester.getSize(_header(field)).width;

double _scrollExtent(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byWidgetPredicate(
              (w) =>
                  w is SingleChildScrollView &&
                  w.scrollDirection == Axis.horizontal,
            ),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .maxScrollExtent;

void main() {
  final spansByWidth = <double, List<int>>{
    320: [5, 3, 4, 4, 4],
    600: [5, 3, 4, 4, 4],
    800: [5, 3, 4, 4, 4],
    1000: [4, 2, 3, 2, 1],
    1300: [3, 2, 2, 2, 3],
    1700: [3, 2, 2, 2, 3],
  };

  for (final MapEntry(key: width, value: spans) in spansByWidth.entries) {
    for (final pagingMode in [PagingMode.pager, PagingMode.infiniteScroll]) {
      testWidgets('$width $pagingMode: one line, scaled to the width', (
        tester,
      ) async {
        await _pump(
          tester,
          width,
          columns: _catalogColumns(),
          pagingMode: pagingMode,
        );

        final total = spans.reduce((a, b) => a + b);
        var left = tester.getRect(_header('article')).left;
        final top = tester.getRect(_header('article')).top;
        var sum = 0.0;
        for (var i = 0; i < _fields.length; i++) {
          final header = tester.getRect(_header(_fields[i]));
          final filter = tester.getRect(
            find.byKey(ValueKey('rdg-filter-row-cell-${_fields[i]}')),
          );
          final cell = tester.getRect(
            find.byKey(ValueKey('rdg-cell-${_fields[i]}-1')),
          );
          expect(header.top, top, reason: '${_fields[i]} is on another line');
          expect(header.left, closeTo(left, 0.01));
          for (final rect in [filter, cell]) {
            expect(rect.left, closeTo(header.left, 0.01));
            expect(rect.width, closeTo(header.width, 0.01));
          }
          left = header.right;
          sum += header.width;
        }
        for (var i = 0; i < _fields.length; i++) {
          expect(
            _width(tester, _fields[i]),
            closeTo(sum * spans[i] / total, 0.01),
          );
        }
        expect(
          sum,
          closeTo(tester.getSize(find.byType(GridFooter<int>)).width, 0.01),
        );
        expect(_scrollExtent(tester), 0);
      });
    }
  }

  testWidgets('the breakpoint follows the screen, the widths follow the grid', (
    tester,
  ) async {
    await _pump(tester, 1300, columns: _catalogColumns(), gridWidth: 600);
    expect(
      _width(tester, 'article') / _width(tester, 'type'),
      closeTo(3 / 2, 0.001),
    );
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('group footers and footer line up with their column', (
    tester,
  ) async {
    await _pump(tester, 400, columns: _catalogColumns(), grouped: true);
    final header = tester.getRect(_header('amount'));
    final sums = find.textContaining(RegExp('sum:', caseSensitive: false));
    expect(sums, findsNWidgets(4));
    for (final element in sums.evaluate()) {
      final column = tester.getRect(
        find
            .ancestor(
              of: find.byElementPredicate((e) => e == element),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(column.left, greaterThanOrEqualTo(header.left - 0.01));
      expect(column.right, lessThanOrEqualTo(header.right + 0.01));
    }
  });

  testWidgets('a column sized 0 at a breakpoint is only shown at the others', (
    tester,
  ) async {
    List<GridColumn<int, dynamic>> columns({double? width}) => [
      _column('a', xs: 6),
      _column('b', xs: 0, md: 6, width: width),
    ];
    await _pump(tester, 400, columns: columns());
    expect(_header('b'), findsNothing);
    final full = _width(tester, 'a');

    await _pump(tester, 800, columns: columns());
    expect(_header('b'), findsOneWidget);
    expect(_width(tester, 'a'), closeTo(_width(tester, 'b'), 0.01));
    expect(full, greaterThan(350));

    await _pump(tester, 400, columns: columns(width: 80));
    expect(_header('b'), findsNothing);
  });

  testWidgets('a pixel width is kept and the others take the rest', (
    tester,
  ) async {
    await _pump(
      tester,
      1000,
      columns: [
        _column('a', xs: 8),
        _column('b', xs: 4),
        _column('c', width: 60),
      ],
    );
    expect(_width(tester, 'c'), closeTo(60, 0.01));
    expect(_width(tester, 'a') / _width(tester, 'b'), closeTo(2, 0.001));
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('pixel widths scale down when they do not fit', (tester) async {
    await _pump(
      tester,
      400,
      columns: [
        _column('a', width: 300),
        _column('b', width: 300),
        _column('c', xs: 6),
      ],
    );
    expect(_width(tester, 'a'), closeTo(_width(tester, 'b'), 0.01));
    expect(_width(tester, 'c'), greaterThan(40));
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('minWidth that cannot fit still does not scroll', (tester) async {
    await _pump(
      tester,
      400,
      columns: [
        _column('a', xs: 6, minWidth: 300),
        _column('b', xs: 6, minWidth: 300),
      ],
    );
    expect(_width(tester, 'a'), closeTo(_width(tester, 'b'), 0.01));
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('maxWidth hands its space to the other columns', (tester) async {
    await _pump(
      tester,
      1000,
      columns: [_column('a', xs: 6, maxWidth: 200), _column('b', xs: 6)],
    );
    expect(_width(tester, 'a'), closeTo(200, 0.01));
    expect(_width(tester, 'b'), greaterThan(700));
  });

  testWidgets('dragging a column edge follows the pointer', (tester) async {
    await _pump(
      tester,
      1000,
      columns: [_column('a', xs: 4), _column('b', xs: 4), _column('c', xs: 4)],
    );
    final before = _width(tester, 'a');
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('rdg-header-resize-a'))),
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_width(tester, 'a'), closeTo(before + 100, 0.01));
    expect(_width(tester, 'b'), closeTo(_width(tester, 'c'), 0.01));
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('the detail gutter comes out of the width', (tester) async {
    await _pump(tester, 400, columns: _catalogColumns(), detail: true);
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('detail and reorder gutters together still fit', (tester) async {
    final state = await _pump(
      tester,
      400,
      columns: _catalogColumns(),
      detail: true,
      reorder: true,
    );
    expect(state.canReorderRows, isTrue);
    expect(_scrollExtent(tester), 0);

    state.autoFitColumnsToGrid();
    await tester.pumpAndSettle();
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('fixed mode does not scroll by the gutter when columns fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<int>.clientSide(
            height: 400,
            pagingMode: PagingMode.pager,
            allowRowReorder: true,
            detailBuilder: (context, row) => Text('$row'),
            items: const [1, 2],
            columns: [_column('a', xs: 6), _column('b', xs: 6)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('right to left mirrors the columns and fills the width', (
    tester,
  ) async {
    await _pump(
      tester,
      800,
      columns: _catalogColumns(),
      direction: TextDirection.rtl,
    );
    final pad = 800 - tester.getRect(_header('article')).right;
    expect(tester.getRect(_header('amount')).left, closeTo(pad, 0.01));
    expect(
      tester.getRect(_header('type')).right,
      closeTo(tester.getRect(_header('article')).left, 0.01),
    );
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('frozen and sticky columns do not make it scroll', (
    tester,
  ) async {
    await _pump(
      tester,
      400,
      columns: [
        StringColumn<int>(
          fieldName: 'a',
          header: const ColumnHeader(text: 'a'),
          value: (row) => '$row',
          xsCols: 4,
          frozen: true,
        ),
        _column('b', xs: 4),
        StringColumn<int>(
          fieldName: 'c',
          header: const ColumnHeader(text: 'c'),
          value: (row) => '$row',
          xsCols: 4,
          sticky: true,
        ),
      ],
    );
    expect(
      tester.getSize(_header('a').first).width,
      closeTo(tester.getSize(_header('c').first).width, 0.01),
    );
    expect(_scrollExtent(tester), 0);
  });

  testWidgets('a header group spans only its shown columns', (tester) async {
    await _pump(
      tester,
      400,
      columns: [
        _column('a', xs: 4),
        _column('b', xs: 4),
        _column('c', xs: 0, md: 4),
      ],
      headerGroups: const [
        GridHeaderGroup(title: 'Group', fieldNames: ['b', 'c']),
      ],
    );
    expect(_header('c'), findsNothing);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('rdg-header-group-Group-b')))
          .width,
      closeTo(_width(tester, 'b'), 0.01),
    );
    expect(_scrollExtent(tester), 0);
  });

  test('widths always fill, even when maxWidth or segments say less', () {
    List<double> widths(List<GridColumn<int, dynamic>> columns) =>
        gridColumnPixelWidths<int>(
          columns: columns,
          contentWidth: 1000,
          totalSegments: 12,
          screenWidth: 400,
          layoutMode: GridLayoutMode.responsive,
        );
    expect(
      widths([
        _column('a', xs: 6, maxWidth: 100),
        _column('b', xs: 6, maxWidth: 100),
      ]),
      [500, 500],
    );
    expect(widths([_column('a', xs: 0), _column('b', xs: 0)]), [500, 500]);
    expect(widths([_column('a', width: 100), _column('b', width: 300)]), [
      250,
      750,
    ]);
  });

  test('widths are never negative', () {
    final widths = gridColumnPixelWidths<int>(
      columns: _catalogColumns(),
      contentWidth: 0,
      totalSegments: 12,
      screenWidth: 400,
      layoutMode: GridLayoutMode.responsive,
    );
    expect(widths, everyElement(0));
  });

  test('the old mode names still work', () {
    // ignore: deprecated_member_use_from_same_package
    expect(GridLayoutMode.table, GridLayoutMode.fixed);
    // ignore: deprecated_member_use_from_same_package
    expect(GridLayoutMode.reflow, GridLayoutMode.responsive);
  });
}
