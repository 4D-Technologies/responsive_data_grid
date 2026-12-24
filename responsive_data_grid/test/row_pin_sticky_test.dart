import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Person {
  final int id;
  final String name;

  const _Person(this.id, this.name);

  @override
  bool operator ==(Object other) => other is _Person && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => name;
}

List<_Person> _people() => [for (var i = 0; i < 20; i++) _Person(i, 'Row$i')];

Future<ResponsiveDataGridState<_Person>> _pump(
  WidgetTester tester, {
  GridRowPin Function(_Person item)? rowPin,
  bool Function(_Person item)? isRowSticky,
}) async {
  tester.view.physicalSize = const Size(800, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final key = GlobalKey<ResponsiveDataGridState<_Person>>();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 800,
          height: 700,
          child: ResponsiveDataGrid<_Person>.clientSide(
            key: key,
            height: 320,
            pagingMode: PagingMode.pager,
            pageSize: 50,
            layoutMode: GridLayoutMode.fixed,
            rowPin: rowPin,
            isRowSticky: isRowSticky,
            items: _people(),
            columns: [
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
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return key.currentState!;
}

Finder _verticalScroll() {
  return find.byKey(const ValueKey('rdg-body-scroll'));
}

void main() {
  testWidgets('pinned top row stays visible after scrolling', (tester) async {
    final state = await _pump(tester);
    state.pinRow(const _Person(0, 'Row0'), position: GridRowPin.top);
    await tester.pump();

    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();

    expect(find.text('Row0'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Row0')).dy,
      lessThan(tester.getTopLeft(find.text('Id')).dy + 200),
    );
  });

  testWidgets('pinned bottom row stays visible after scrolling', (
    tester,
  ) async {
    final state = await _pump(tester);
    state.pinRow(const _Person(19, 'Row19'), position: GridRowPin.bottom);
    await tester.pump();

    expect(find.text('Row19'), findsOneWidget);
    final bottomY = tester.getTopLeft(find.text('Row19')).dy;
    expect(bottomY, greaterThan(200));

    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('Row19'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Row19')).dy, closeTo(bottomY, 8));
  });

  testWidgets('sticky row stays visible after scrolling past it', (
    tester,
  ) async {
    await _pump(tester, isRowSticky: (item) => item.id == 2);
    expect(find.text('Row2'), findsOneWidget);

    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();

    expect(find.text('Row2'), findsOneWidget);
    expect(find.text('Row0'), findsNothing);
  });

  testWidgets('pinning a middle row keeps it at the top while scrolling', (
    tester,
  ) async {
    final state = await _pump(tester);
    state.pinRow(const _Person(8, 'Row8'), position: GridRowPin.top);
    await tester.pump();

    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();

    expect(find.text('Row8'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Row8')).dy,
      lessThan(tester.getTopLeft(find.text('Id')).dy + 120),
    );
  });

  testWidgets('unpinRow overrides a rowPin selector', (tester) async {
    final state = await _pump(
      tester,
      rowPin: (item) => item.id == 0 ? GridRowPin.top : GridRowPin.none,
    );
    state.unpinRow(const _Person(0, 'Row0'));
    await tester.pump();

    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('Row0'), findsNothing);
  });

  testWidgets('rowPin selector pins without an API call', (tester) async {
    await _pump(
      tester,
      rowPin: (item) => item.id == 0 ? GridRowPin.top : GridRowPin.none,
    );
    await tester.drag(_verticalScroll(), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('Row0'), findsOneWidget);
  });

  for (final layoutMode in GridLayoutMode.values) {
    for (final width in [390.0, 1280.0]) {
      group('a sticky row in ${layoutMode.name} at $width', () {
        testWidgets('shows its whole detail', (tester) async {
          await _pumpTall(tester, width, layoutMode, detailHeight: 80);

          await tester.tap(
            find.byKey(const ValueKey('rdg-detail-toggle-Row0')),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('detail').hitTestable(), findsOneWidget);
          expect(
            tester.getBottomLeft(find.text('detail')).dy,
            lessThanOrEqualTo(tester.getTopLeft(find.text('Row1')).dy),
          );
        });

        testWidgets('keeps the edit bar within reach', (tester) async {
          final controller = await _pumpTall(tester, width, layoutMode);

          controller.startEdit(const _Person(0, 'Row0'), fieldName: 'name');
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
          await tester.pumpAndSettle();
          expect(controller.isEditing, isFalse);
        });

        testWidgets('keeps the in-cell edit bar within reach', (tester) async {
          final controller = await _pumpTall(
            tester,
            width,
            layoutMode,
            editMode: GridEditMode.inCell,
          );

          controller.startEdit(const _Person(0, 'Row0'), fieldName: 'name');
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
          await tester.pumpAndSettle();
          expect(controller.isEditing, isFalse);
        });

        testWidgets('expanded while stuck at the top stays in view', (
          tester,
        ) async {
          await _pumpTall(tester, width, layoutMode, detailHeight: 80);
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey('rdg-detail-toggle-Row0')),
          );
          await tester.pumpAndSettle();

          expect(find.text('detail').hitTestable(), findsOneWidget);
        });

        testWidgets('edited while stuck at the top stays in view', (
          tester,
        ) async {
          final controller = await _pumpTall(tester, width, layoutMode);
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();

          controller.startEdit(const _Person(0, 'Row0'), fieldName: 'name');
          await tester.pumpAndSettle();

          expect(controller.isEditing, isTrue);
          expect(
            find.byKey(const ValueKey('rdg-edit-save')).hitTestable(),
            findsOneWidget,
          );
          // Once saved it is pinned again.
          await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
          await tester.pumpAndSettle();
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          expect(find.text('Row0').hitTestable(), findsOneWidget);
        });

        testWidgets('open with another, both can be read', (tester) async {
          await _pumpTall(
            tester,
            width,
            layoutMode,
            detailHeight: 350,
            sticky: {0, 1},
          );

          for (final name in ['Row0', 'Row1']) {
            final toggle = find.byKey(ValueKey('rdg-detail-toggle-$name'));
            await tester.ensureVisible(toggle);
            await tester.pumpAndSettle();
            await tester.tap(toggle);
            await tester.pumpAndSettle();
          }
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final body = find.byKey(const ValueKey('rdg-body-scroll'));
          expect(
            tester
                .getBottomLeft(find.byKey(const ValueKey('detail-end')).last)
                .dy,
            lessThanOrEqualTo(tester.getBottomLeft(body).dy + 0.5),
          );
        });

        testWidgets('low on a short page can be reached', (tester) async {
          await _pumpTall(
            tester,
            width,
            layoutMode,
            detailHeight: 1000,
            sticky: {3},
            count: 5,
          );

          await tester.tap(
            find.byKey(const ValueKey('rdg-detail-toggle-Row3')),
          );
          await tester.pumpAndSettle();
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -2000),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('rdg-cell-name-Row4')).hitTestable(),
            findsOneWidget,
          );
        });

        testWidgets('taller than the body scrolls to its end', (tester) async {
          await _pumpTall(tester, width, layoutMode, detailHeight: 1000);

          await tester.tap(
            find.byKey(const ValueKey('rdg-detail-toggle-Row0')),
          );
          await tester.pumpAndSettle();
          await tester.drag(find.text('detail'), const Offset(0, -400));
          await tester.pumpAndSettle();
          await tester.drag(
            find.byKey(const ValueKey('rdg-body-scroll')),
            const Offset(0, -450),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final body = find.byKey(const ValueKey('rdg-body-scroll'));
          expect(
            tester.getBottomLeft(find.byKey(const ValueKey('detail-end'))).dy,
            lessThanOrEqualTo(tester.getBottomLeft(body).dy + 0.5),
          );
        });
      });
    }
  }

  testWidgets('opening a sticky row keeps the columns where they were', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ResponsiveDataGridController<_Person>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            sizing: GridSizing.fill,
            pagingMode: PagingMode.pager,
            layoutMode: GridLayoutMode.fixed,
            isRowSticky: (row) => row.id == 0,
            items: _people(),
            detailBuilder: (context, row) => const Text('detail'),
            editMode: GridEditMode.inCell,
            onCellCommit: (row, field, value) => null,
            columns: [
              for (var i = 0; i < 6; i++)
                StringColumn<_Person>(
                  fieldName: 'f$i',
                  header: ColumnHeader(text: 'F$i'),
                  value: (row) => row.name,
                  editable: true,
                  width: 200,
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Looked up each time: the grid may replace the position.
    ScrollPosition horizontal() => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((state) => state.position)
        .firstWhere(
          (position) =>
              position.axis == Axis.horizontal && position.maxScrollExtent > 0,
        );
    horizontal().jumpTo(500);
    await tester.pumpAndSettle();

    controller.startEdit(const _Person(0, 'Row0'), fieldName: 'f3');
    await tester.pumpAndSettle();
    expect(horizontal().pixels, 500);

    controller.cancelEdit();
    await tester.pumpAndSettle();
    horizontal().jumpTo(20);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rdg-detail-toggle-Row0')));
    await tester.pumpAndSettle();
    expect(horizontal().pixels, 20);
  });
}

Future<ResponsiveDataGridController<_Person>> _pumpTall(
  WidgetTester tester,
  double width,
  GridLayoutMode layoutMode, {
  double? detailHeight,
  Set<int> sticky = const {0},
  int count = 20,
  GridEditMode editMode = GridEditMode.inline,
}) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final controller = ResponsiveDataGridController<_Person>();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          sizing: GridSizing.fill,
          pagingMode: PagingMode.pager,
          pageSize: 50,
          layoutMode: layoutMode,
          isRowSticky: (row) => sticky.contains(row.id),
          items: _people().take(count).toList(),
          detailBuilder: detailHeight == null
              ? null
              : (context, row) => SizedBox(
                  height: detailHeight,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('detail'),
                      SizedBox(key: ValueKey('detail-end'), height: 4),
                    ],
                  ),
                ),
          editMode: editMode,
          onCellCommit: (row, field, value) => null,
          onRowEdit: (row, values) => null,
          columns: [
            StringColumn<_Person>(
              fieldName: 'name',
              header: const ColumnHeader(text: 'Name'),
              value: (row) => row.name,
              editable: true,
              xsCols: 12,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}
