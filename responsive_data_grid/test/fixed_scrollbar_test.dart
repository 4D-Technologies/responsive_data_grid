import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double columnWidth,
  GridLayoutMode mode = GridLayoutMode.fixed,
}) async {
  tester.view.physicalSize = const Size(600, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveDataGrid<int>.clientSide(
          items: const [1, 2, 3],
          layoutMode: mode,
          columns: [
            for (var i = 0; i < 4; i++)
              StringColumn<int>(
                fieldName: 'c$i',
                width: columnWidth,
                header: ColumnHeader(text: 'H$i'),
                value: (row) => 'R${row}C$i',
              ),
          ],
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
}
