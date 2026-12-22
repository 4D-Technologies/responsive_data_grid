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
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(visualDensity: VisualDensity.compact),
      home: Scaffold(
        body: ResponsiveDataGrid<_Row>.clientSide(
          items: const [_Row(1), _Row(2)],
          pagingMode: PagingMode.pager,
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
          expect(
            tester.getSize(find.byKey(const ValueKey('rdg-row-select-r1'))),
            tester.getSize(find.byKey(const ValueKey('rdg-row-select-r2'))),
          );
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

  testWidgets('rows without leading controls keep the theme density', (
    tester,
  ) async {
    await _pump(tester, width: 1280, layoutMode: GridLayoutMode.responsive);

    expect(_cellHeight(tester), lessThan(24));
  });
}
