import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double columnWidth,
  GridLayoutMode mode = GridLayoutMode.fixed,
  double? parentHeight,
  double? minHeight,
  double width = 600,
  int columns = 4,
  int rows = 3,
  int? segments,
  double homeIndicator = 0,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.padding = FakeViewPadding(bottom: homeIndicator);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: parentHeight ?? 600,
            child: Directionality(
              textDirection: direction,
              child: ResponsiveDataGrid<int>.clientSide(
                minHeight: minHeight,
                title: parentHeight == null
                    ? null
                    : TitleDefinition(title: 'T'),
                items: [for (var r = 1; r <= rows; r++) r],
                layoutMode: mode,
                columns: [
                  for (var i = 0; i < columns; i++)
                    StringColumn<int>(
                      fieldName: 'c$i',
                      width: segments == null ? columnWidth : null,
                      xsCols: segments,
                      header: ColumnHeader(text: 'H$i'),
                      value: (row) => 'R${row}C$i',
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _bar => find.byKey(const ValueKey('rdg-horizontal-scrollbar'));

Finder get _scroller =>
    find.descendant(of: _bar, matching: find.byType(SingleChildScrollView));

void main() {
  testWidgets('overflowing columns show a scrollbar a mouse can drag', (
    tester,
  ) async {
    await _pump(tester, columnWidth: 300);

    expect(tester.widget<Scrollbar>(_bar).thumbVisibility, isTrue);
    final area = tester.getRect(_scroller);
    // Clear of the last row.
    expect(
      tester.getBottomLeft(find.text('R3C0')).dy,
      lessThanOrEqualTo(area.bottom - 12),
    );

    final before = tester.getTopLeft(find.text('H0')).dx;
    await tester.dragFrom(
      Offset(area.left + 40, area.bottom - 4),
      const Offset(100, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('H0')).dx, lessThan(before - 100));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('no scrollbar when the columns fit', (tester) async {
    await _pump(tester, columnWidth: 100);
    expect(tester.widget<Scrollbar>(_bar).thumbVisibility, isFalse);
  });

  testWidgets('no scrollbar in responsive mode', (tester) async {
    await _pump(tester, columnWidth: 300, mode: GridLayoutMode.responsive);
    expect(tester.widget<Scrollbar>(_bar).thumbVisibility, isFalse);
  });

  for (final width in [360.0, 1280.0]) {
    for (final mode in [GridLayoutMode.fixed, GridLayoutMode.responsive]) {
      testWidgets('$mode at ${width}px', (tester) async {
        // 1600px of columns: more than either width.
        await _pump(tester, columnWidth: 400, width: width, mode: mode);
        expect(
          tester.widget<Scrollbar>(_bar).thumbVisibility,
          mode == GridLayoutMode.fixed,
        );
        expect(find.text('R3C0'), findsOneWidget);
      });
    }
  }

  testWidgets('columns that fit by segments get no scrollbar', (tester) async {
    // Six 2-segment columns at this width add up to a hair over it.
    await _pump(tester, columnWidth: 0, width: 403, columns: 6, segments: 2);
    expect(tester.widget<Scrollbar>(_bar).thumbVisibility, isFalse);
  });

  for (final direction in TextDirection.values) {
    testWidgets(
      'the thumb stays under the rows beside a home indicator, $direction',
      (tester) async {
        await _pump(
          tester,
          columnWidth: 300,
          homeIndicator: 34,
          direction: direction,
        );
        final area = tester.getRect(_scroller);
        final rtl = direction == TextDirection.rtl;
        final before = tester.getTopLeft(find.text('H0')).dx;
        await tester.dragFrom(
          Offset(rtl ? area.right - 40 : area.left + 40, area.bottom - 4),
          Offset(rtl ? -100 : 100, 0),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();

        final moved = tester.getTopLeft(find.text('H0')).dx - before;
        expect(rtl ? moved : -moved, greaterThan(100));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );
  }

  testWidgets('a full page of rows ends above the scrollbar', (tester) async {
    // More rows than fit, so the body runs to the bottom of the table.
    await _pump(tester, columnWidth: 300, rows: 100);

    final scroller = tester.widget<SingleChildScrollView>(_scroller);
    expect(scroller.padding, const EdgeInsets.only(bottom: 12));
    expect(
      tester
          .getRect(
            find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .bottom,
      lessThanOrEqualTo(tester.getRect(_scroller).bottom - 12),
    );
  });

  Future<List<String>> layoutErrors(Future<void> Function() pump) async {
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exceptionAsString());
    try {
      await pump();
    } finally {
      FlutterError.onError = old;
    }
    return errors;
  }

  testWidgets('a parent too short for the scrollbar gains no layout error', (
    tester,
  ) async {
    // Shorter than the header and pager: the grid already overflows here with
    // columns that fit, and the scrollbar must add nothing to that.
    Future<List<String>> errorsWith(double columnWidth) async {
      await tester.pumpWidget(const SizedBox());
      return layoutErrors(
        () => _pump(
          tester,
          columnWidth: columnWidth,
          parentHeight: 56,
          minHeight: 20,
        ),
      );
    }

    final fitting = await errorsWith(100);
    final overflowing = await errorsWith(300);

    String headline(String error) => error.split('\n').first;
    expect(fitting.map(headline), [
      'A RenderFlex overflowed by 42 pixels on the bottom.',
    ]);
    expect(overflowing.map(headline), fitting.map(headline));
  });

  testWidgets('a short parent overflows no more with the scrollbar', (
    tester,
  ) async {
    // The smallest height the header and pager fit in without the scrollbar.
    final errors = await layoutErrors(
      () => _pump(tester, columnWidth: 300, parentHeight: 104),
    );
    expect(errors, isEmpty);
  });

  testWidgets('the height floor makes room for the scrollbar', (tester) async {
    double height() =>
        tester.getSize(find.byKey(const ValueKey('rdg-height'))).height;
    await _pump(tester, columnWidth: 100, parentHeight: 2000);
    final fits = tester
        .state<ResponsiveDataGridState<int>>(
          find.byType(ResponsiveDataGrid<int>),
        )
        .minimumHeight;
    await _pump(tester, columnWidth: 300, parentHeight: 2000);
    final overflows = tester
        .state<ResponsiveDataGridState<int>>(
          find.byType(ResponsiveDataGrid<int>),
        )
        .minimumHeight;

    expect(height(), greaterThan(0));
    expect(overflows, fits + 12);
  });
}
