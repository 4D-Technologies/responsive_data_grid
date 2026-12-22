import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

/// The row-leading controls are pinned inside the row, so a row has to be at
/// least as tall as they are.
class _Row {
  final int id;

  const _Row(this.id);

  @override
  String toString() => 'r$id';
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required GridLayoutMode layoutMode,
  GridSelectionMode selectionMode = GridSelectionMode.none,
  Widget Function(BuildContext, _Row)? detailBuilder,
  bool allowRowReorder = false,
  bool Function(_Row)? isRowSticky,
  GridRowPin Function(_Row)? rowPin,
  bool rowSpan = false,
  int count = 2,
  double? expandExtent,
  double? dragHandleHeight,
  GridSizing? sizing,
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final base = ThemeData(visualDensity: VisualDensity.compact);
  final gridTheme = ResponsiveDataGridTheme.fromTheme(base);

  await tester.pumpWidget(
    MaterialApp(
      theme: base.copyWith(
        extensions: [
          gridTheme.copyWith(
            body: gridTheme.body.copyWith(
              expandExtent: expandExtent,
              dragHandleHeight: dragHandleHeight,
            ),
          ),
        ],
      ),
      home: Scaffold(
        body: ResponsiveDataGrid<_Row>.clientSide(
          items: [for (var i = 1; i <= count; i++) _Row(i)],
          pagingMode: PagingMode.pager,
          pageSize: count,
          sizing: sizing ?? GridSizing.shrinkWrap,
          rowPin: rowPin,
          layoutMode: layoutMode,
          selectionMode: selectionMode,
          detailBuilder: detailBuilder,
          allowRowReorder: allowRowReorder,
          onRowReorder: allowRowReorder ? (from, to, row) {} : null,
          isRowSticky: isRowSticky,
          columns: [
            IntColumn<_Row>(
              fieldName: 'id',
              header: const ColumnHeader(text: 'Id'),
              value: (row) => row.id,
              rowspanFor: rowSpan
                  ? (_Row row, int index) => row.id == 1 ? 2 : 1
                  : null,
              xsCols: 12,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _cellHeight(WidgetTester tester) =>
    tester.getSize(find.byKey(const ValueKey('rdg-cell-id-r1'))).height;

void main() {
  for (final layoutMode in GridLayoutMode.values) {
    for (final width in [390.0, 1280.0]) {
      group('${layoutMode.name} at $width', () {
        testWidgets('a selection checkbox is not squeezed', (tester) async {
          await _pump(
            tester,
            width: width,
            layoutMode: layoutMode,
            selectionMode: GridSelectionMode.multiple,
          );

          expect(_cellHeight(tester), 32);
          final box = tester.getRect(
            find.byKey(const ValueKey('rdg-row-select-r1')),
          );
          final cell = tester.getRect(
            find.byKey(const ValueKey('rdg-cell-id-r1')),
          );
          // The checkbox at its own compact size, inside its row.
          expect(box.height, greaterThanOrEqualTo(14));
          expect(box.top, greaterThanOrEqualTo(cell.top));
          expect(box.bottom, lessThanOrEqualTo(cell.bottom));
          expect(tester.takeException(), isNull);
        });

        testWidgets('a detail toggle is not squeezed', (tester) async {
          await _pump(
            tester,
            width: width,
            layoutMode: layoutMode,
            detailBuilder: (context, row) => const Text('detail'),
          );

          final toggle = find.byKey(const ValueKey('rdg-detail-toggle-r1'));
          expect(tester.getSize(toggle).height, 32);
          expect(_cellHeight(tester), 32);
        });

        testWidgets('a drag handle is not squeezed', (tester) async {
          await _pump(
            tester,
            width: width,
            layoutMode: layoutMode,
            allowRowReorder: true,
          );

          final handle = find.byKey(const ValueKey('rdg-row-drag-0'));
          expect(tester.getSize(handle).height, 32);
          expect(_cellHeight(tester), 32);
        });

        testWidgets('a sticky row holds its checkbox', (tester) async {
          await _pump(
            tester,
            width: width,
            layoutMode: layoutMode,
            selectionMode: GridSelectionMode.multiple,
            isRowSticky: (row) => row.id == 1,
          );

          expect(_cellHeight(tester), 32);
          expect(tester.takeException(), isNull);
        });
      });
    }
  }

  testWidgets('a sticky row without controls keeps its extent', (tester) async {
    await _pump(
      tester,
      width: 1280,
      layoutMode: GridLayoutMode.responsive,
      isRowSticky: (row) => row.id == 1,
    );

    // 24 and the theme's vertical content padding, as before.
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('rdg-cell-id-r1')),
    );
    final next = tester.getTopLeft(
      find.byKey(const ValueKey('rdg-cell-id-r2')),
    );
    expect(next.dy - first.dy, lessThan(31));
  });

  testWidgets('a sticky row holds a tall drag handle', (tester) async {
    await _pump(
      tester,
      width: 1280,
      layoutMode: GridLayoutMode.responsive,
      allowRowReorder: true,
      rowPin: (row) => row.id == 2 ? GridRowPin.top : GridRowPin.none,
      isRowSticky: (row) => row.id == 1,
      dragHandleHeight: 48,
    );

    expect(_cellHeight(tester), 48);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a row covered by a rowspan keeps the height', (tester) async {
    await _pump(
      tester,
      width: 1280,
      layoutMode: GridLayoutMode.responsive,
      selectionMode: GridSelectionMode.multiple,
      rowSpan: true,
    );

    final first = tester.getRect(
      find.byKey(const ValueKey('rdg-row-select-r1')),
    );
    final covered = tester.getRect(
      find.byKey(const ValueKey('rdg-row-select-r2')),
    );
    expect(covered.center.dy - first.center.dy, greaterThanOrEqualTo(32));
  });

  testWidgets('fill sizing can reach the last of the taller rows', (
    tester,
  ) async {
    for (var count = 8; count <= 16; count++) {
      await _pump(
        tester,
        width: 1280,
        layoutMode: GridLayoutMode.responsive,
        selectionMode: GridSelectionMode.multiple,
        expandExtent: 48,
        sizing: GridSizing.fill,
        count: count,
      );

      final body = find.byKey(const ValueKey('rdg-body-scroll'));
      await tester.drag(body, const Offset(0, -2000));
      await tester.pumpAndSettle();

      final last = find.byKey(ValueKey('rdg-cell-id-r$count'));
      expect(last, findsOneWidget, reason: '$count rows');
      expect(
        tester.getRect(last).bottom,
        lessThanOrEqualTo(tester.getRect(body).bottom + 0.5),
        reason: '$count rows',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('rows without leading controls keep the theme density', (
    tester,
  ) async {
    await _pump(tester, width: 1280, layoutMode: GridLayoutMode.responsive);

    expect(_cellHeight(tester), lessThan(24));
  });
}
