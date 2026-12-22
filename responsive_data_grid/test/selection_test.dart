import 'dart:ui' show Tristate;

import 'package:client_filtering/client_filtering.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Person {
  final int id;
  final String name;
  final String team;
  final int score;

  const _Person(this.id, this.name, this.team, {this.score = 10});

  @override
  String toString() => 'P$id';
}

List<GridColumn<_Person, dynamic>> _basicColumns({bool showFilter = false}) => [
  IntColumn<_Person>(
    fieldName: 'id',
    header: ColumnHeader(text: 'ID', showFilter: showFilter),
    value: (row) => row.id,
    xsCols: 3,
  ),
  StringColumn<_Person>(
    fieldName: 'name',
    header: ColumnHeader(text: 'Name', showFilter: showFilter),
    value: (row) => row.name,
    xsCols: 5,
  ),
  StringColumn<_Person>(
    fieldName: 'team',
    header: ColumnHeader(text: 'Team', showFilter: showFilter),
    value: (row) => row.team,
    xsCols: 4,
  ),
];

List<_Person> _sampleRows([int count = 5]) => [
  for (var i = 0; i < count; i++)
    _Person(i + 1, 'Person ${i + 1}', i < 2 ? 'Alpha' : 'Beta', score: (i + 1) * 10),
];

Future<void> _pumpGrid(
  WidgetTester tester, {
  required Widget grid,
  Size size = const Size(900, 700),
  TextDirection textDirection = TextDirection.ltr,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: SizedBox(
            width: size.width,
            height: size.height,
            child: grid,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('GridCell', () {
    test('supports value equality and hashCode', () {
      const a = _Person(1, 'Alice', 'Alpha');
      const b = _Person(2, 'Bob', 'Beta');
      expect(const GridCell(a, 'name'), const GridCell(a, 'name'));
      expect(
        const GridCell(a, 'name').hashCode,
        const GridCell(a, 'name').hashCode,
      );
      expect(const GridCell(a, 'name'), isNot(const GridCell(a, 'id')));
      expect(const GridCell(a, 'name'), isNot(const GridCell(b, 'name')));
    });
  });

  group('GridBodyTheme tokens', () {
    test('provides Material and Cupertino defaults, copyWith, and lerp', () {
      final material = ResponsiveDataGridTheme.fromTheme(
        ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
      ).body;
      expect(material.selectedColor.a, greaterThan(0));
      expect(material.currentCellBorderWidth, greaterThan(0));

      final cupertinoBody = ResponsiveDataGridTheme.fromCupertino(
        const cupertino.CupertinoThemeData(
          primaryColor: cupertino.CupertinoColors.activeBlue,
        ),
      ).body;
      expect(cupertinoBody.selectedColor,
          cupertino.CupertinoColors.activeBlue.withValues(alpha: 0.14));
      expect(cupertinoBody.currentCellBorderColor,
          cupertino.CupertinoColors.activeBlue);

      final custom = material.copyWith(
        selectedColor: const Color(0xFF112233),
        currentCellBorderColor: const Color(0xFF445566),
        currentCellBorderWidth: 4,
      );
      expect(custom.selectedColor, const Color(0xFF112233));
      expect(custom.currentCellBorderColor, const Color(0xFF445566));
      expect(custom.currentCellBorderWidth, 4);

      final mid = GridBodyTheme.lerp(material, custom, 0.5);
      expect(mid.currentCellBorderWidth,
          closeTo((material.currentCellBorderWidth + 4) / 2, 0.001));
      expect(mid.currentCellBorderColor,
          Color.lerp(material.currentCellBorderColor, custom.currentCellBorderColor, 0.5));
      expect(mid.selectedColor,
          Color.lerp(material.selectedColor, custom.selectedColor, 0.5));
    });
  });

  group('GridSelectionMode.none', () {
    testWidgets('preserves existing behavior with no checkboxes or cursor', (
      tester,
    ) async {
      final rows = _sampleRows(3);
      final tapped = <_Person>[];
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);
      GridCell<_Person>? lastCell;
      Set<_Person>? lastSelection;

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 400,
          pagingMode: PagingMode.pager,
          itemTapped: tapped.add,
          onSelectionChanged: (s) => lastSelection = s,
          onCurrentCellChanged: (c) => lastCell = c,
        ),
      );

      expect(find.byType(Checkbox), findsNothing);
      expect(
        find.descendant(
          of: find.byType(DataGridRowWidget<_Person>),
          matching: find.byType(FocusableActionDetector),
        ),
        findsNWidgets(3),
      );

      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();

      expect(tapped, [rows[1]]);
      expect(lastSelection, isNull);
      expect(lastCell, isNull);
      expect(controller.selectedItems, isEmpty);
      expect(controller.currentCell, isNull);

      controller.selectItems({rows[0]});
      await tester.pumpAndSettle();
      expect(controller.selectedItems, isEmpty);

      final semantics = tester.getSemantics(find.byKey(ObjectKey(rows[1])));
      expect(semantics.flagsCollection.isSelected, isNot(Tristate.isTrue));
    });
  });

  group('Single selection and controller', () {
    testWidgets('click replaces selection, fires itemTapped, updates semantics', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        final rows = _sampleRows(4);
        final tapped = <_Person>[];
        final selections = <Set<_Person>>[];
        final cells = <GridCell<_Person>?>[];
        final controller = ResponsiveDataGridController<_Person>();
        addTearDown(controller.dispose);

        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            items: rows,
            columns: _basicColumns(),
            height: 400,
            pagingMode: PagingMode.pager,
            selectionMode: GridSelectionMode.single,
            itemTapped: tapped.add,
            onSelectionChanged: selections.add,
            onCurrentCellChanged: cells.add,
            detailBuilder: (context, item) => Text('Detail ${item.id}'),
          ),
        );

        await tester.tap(find.text('Person 1'));
        await tester.pumpAndSettle();

        expect(controller.selectedItems, {rows[0]});
        expect(controller.currentCell, GridCell(rows[0], 'name'));
        expect(tapped, [rows[0]]);
        expect(
          tester
              .getSemantics(find.byKey(ObjectKey(rows[0])))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        expect(
          tester
              .getSemantics(find.byKey(ObjectKey(rows[1])))
              .flagsCollection
              .isSelected,
          Tristate.isFalse,
        );

        // Clicking expand toggle still expands without replacing selection.
        await tester.tap(find.byKey(ValueKey('rdg-detail-toggle-${rows[1]}')));
        await tester.pumpAndSettle();
        expect(find.text('Detail 2'), findsOneWidget);
        expect(controller.selectedItems, {rows[0]});

        // Clicking another cell replaces selection.
        await tester.tap(find.byKey(ValueKey('rdg-cell-team-${rows[2]}')));
        await tester.pumpAndSettle();
        expect(controller.selectedItems, {rows[2]});
        expect(controller.currentCell, GridCell(rows[2], 'team'));

        // Controller API.
        controller.selectItems({rows[0], rows[3]});
        await tester.pumpAndSettle();
        expect(controller.selectedItems, {rows[3]});

        controller.clearSelection();
        await tester.pumpAndSettle();
        expect(controller.selectedItems, isEmpty);
        expect(selections.last, isEmpty);
        expect(cells.last, GridCell(rows[2], 'team'));
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('controlled selectedItems delegates state to parent', (
      tester,
    ) async {
      final rows = _sampleRows(3);
      Set<_Person> controlled = {rows[0]};
      late StateSetter rebuild;

      await _pumpGrid(
        tester,
        grid: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return ResponsiveDataGrid<_Person>.clientSide(
              items: rows,
              columns: _basicColumns(),
              height: 400,
              pagingMode: PagingMode.pager,
              selectionMode: GridSelectionMode.single,
              selectedItems: controlled,
              onSelectionChanged: (next) => setState(() => controlled = next),
            );
          },
        ),
      );

      await tester.tap(find.text('Person 3'));
      await tester.pumpAndSettle();
      expect(controlled, {rows[2]});

      rebuild(() => controlled = {rows[1]});
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(ObjectKey(rows[1]))),
        isSemantics(isSelected: true),
      );
    });
  });

  group('Multiple selection and gutter alignment', () {
    testWidgets('supports click, ctrl/cmd toggle, shift range, header checkbox, and ctrl+A', (
      tester,
    ) async {
      final rows = _sampleRows(5);
      final tapped = <_Person>[];
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 500,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.multiple,
          itemTapped: tapped.add,
        ),
      );

      // Plain click selects row 1 as anchor.
      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[1]});
      expect(tapped, [rows[1]]);

      // Ctrl+click toggles row 4 into selection.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(find.text('Person 4'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[1], rows[3]});

      // Cmd+click toggles row 4 back out.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.tap(find.text('Person 4'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[1]});

      // Shift+click selects range from the latest anchor (Person 4) to Person 5.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('Person 5'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[3], rows[4]});

      // Plain click row 2 sets anchor, then shift+click row 5 selects 2..5.
      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('Person 5'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[1], rows[2], rows[3], rows[4]});

      // Header checkbox is tristate null when partially selected.
      final selectAllFinder = find.byKey(const ValueKey('rdg-select-all'));
      expect(tester.widget<Checkbox>(selectAllFinder).value, isNull);

      // Tapping header checkbox selects all loaded rows.
      await tester.tap(selectAllFinder);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, rows.toSet());
      expect(tester.widget<Checkbox>(selectAllFinder).value, isTrue);

      // Tapping again clears all loaded rows.
      await tester.tap(selectAllFinder);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, isEmpty);
      expect(tester.widget<Checkbox>(selectAllFinder).value, isFalse);

      // Row checkbox toggles without firing itemTapped.
      final tapsBefore = tapped.length;
      await tester.tap(find.byKey(ValueKey('rdg-row-select-${rows[0]}')));
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0]});
      expect(tapped.length, tapsBefore);

      // Ctrl+A selects all loaded rows.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, rows.toSet());
    });

    for (final mode in GridLayoutMode.values) {
      for (final width in [360.0, 900.0]) {
        testWidgets(
          'checkbox gutter aligns header, filter row, body, and footer ($mode @ ${width.toInt()}px)',
          (tester) async {
            final rows = _sampleRows(3);
            final columns = <GridColumn<_Person, dynamic>>[
              IntColumn<_Person>(
                fieldName: 'id',
                header: const ColumnHeader(text: 'ID', showFilter: true),
                value: (row) => row.id,
                width: 80,
                xsCols: 4,
                aggregations: [
                  AggregateCriteria(
                    fieldName: 'id',
                    aggregation: Aggregations.count,
                  ),
                ],
              ),
              StringColumn<_Person>(
                fieldName: 'name',
                header: const ColumnHeader(text: 'Name', showFilter: true),
                value: (row) => row.name,
                width: 140,
                xsCols: 4,
              ),
              StringColumn<_Person>(
                fieldName: 'team',
                header: const ColumnHeader(text: 'Team', showFilter: true),
                value: (row) => row.team,
                width: 120,
                xsCols: 4,
              ),
            ];

            await _pumpGrid(
              tester,
              size: Size(width, 600),
              grid: ResponsiveDataGrid<_Person>.clientSide(
                items: rows,
                columns: columns,
                height: 500,
                layoutMode: mode,
                pagingMode: PagingMode.pager,
                filterable: FilterableMode.row,
                selectionMode: GridSelectionMode.multiple,
                detailBuilder: (context, item) => Text('Detail ${item.id}'),
                isRowExpandable: (item) => item.id == 1,
              ),
            );

            final headerName = tester.getRect(
              find.byKey(const ValueKey('rdg-header-cell-name')),
            );
            final filterName = tester.getRect(
              find.byKey(const ValueKey('rdg-filter-row-cell-name')),
            );
            final bodyRow1Name = tester.getRect(
              find.byKey(ValueKey('rdg-cell-name-${rows[0]}')),
            );
            final bodyRow2Name = tester.getRect(
              find.byKey(ValueKey('rdg-cell-name-${rows[1]}')),
            );
            final footerCount = tester.getRect(find.textContaining('Count:'));

            expect(filterName.left, closeTo(headerName.left, 0.5));
            expect(bodyRow1Name.left, closeTo(headerName.left, 0.5));
            expect(bodyRow2Name.left, closeTo(headerName.left, 0.5));
            expect(footerCount.right, lessThanOrEqualTo(headerName.left + 0.5));

            // Header checkbox and row checkboxes align even with mixed expandability.
            final selectAllRect = tester.getRect(
              find.byKey(const ValueKey('rdg-select-all')),
            );
            final row1CheckRect = tester.getRect(
              find.byKey(ValueKey('rdg-row-select-${rows[0]}')),
            );
            final row2CheckRect = tester.getRect(
              find.byKey(ValueKey('rdg-row-select-${rows[1]}')),
            );
            expect(row1CheckRect.left, closeTo(selectAllRect.left, 0.5));
            expect(row2CheckRect.left, closeTo(selectAllRect.left, 0.5));

            // Columns stay on one line.
            final headerId = tester.getRect(
              find.byKey(const ValueKey('rdg-header-cell-id')),
            );
            expect(headerName.top, closeTo(headerId.top, 0.5));
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Cell selection', () {
    testWidgets('current cell is the selection and reports cell semantics', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        final rows = _sampleRows(3);
        final controller = ResponsiveDataGridController<_Person>();
        addTearDown(controller.dispose);
        final cells = <GridCell<_Person>?>[];

        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            items: rows,
            columns: _basicColumns(),
            height: 400,
            pagingMode: PagingMode.pager,
            selectionMode: GridSelectionMode.cell,
            onCurrentCellChanged: cells.add,
          ),
        );

        await tester.tap(find.byKey(ValueKey('rdg-cell-name-${rows[1]}')));
        await tester.pumpAndSettle();

        expect(controller.currentCell, GridCell(rows[1], 'name'));
        expect(controller.selectedItems, isEmpty);
        expect(cells, [GridCell(rows[1], 'name')]);
        expect(
          tester
              .getSemantics(find.byKey(ValueKey('rdg-cell-name-${rows[1]}')))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        expect(
          tester
              .getSemantics(find.byKey(ValueKey('rdg-cell-team-${rows[1]}')))
              .flagsCollection
              .isSelected,
          Tristate.isFalse,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(controller.currentCell, GridCell(rows[1], 'team'));

        controller.clearSelection();
        await tester.pumpAndSettle();
        expect(controller.currentCell, isNull);
      } finally {
        semanticsHandle.dispose();
      }
    });
  });

  group('Keyboard navigation (ARIA grid pattern)', () {
    testWidgets('body is a single focus stop and supports arrows, Space, Enter', (
      tester,
    ) async {
      final rows = _sampleRows(4);
      final tapped = <_Person>[];
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 400,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.multiple,
          itemTapped: tapped.add,
        ),
      );

      // Grid body has exactly one focus stop (not one per row or checkbox).
      final bodyFocus = tester.widget<Focus>(
        find
            .ancestor(
              of: find.byType(GridBody<_Person>),
              matching: find.byWidgetPredicate(
                (w) => w is Focus && w.focusNode?.debugLabel == 'rdg-body',
              ),
            )
            .first,
      );
      final focusStops = <FocusNode>[];
      void collectStops(FocusNode node) {
        if (node.canRequestFocus && !node.skipTraversal) {
          focusStops.add(node);
        }
        for (final child in node.children) {
          collectStops(child);
        }
      }
      collectStops(bodyFocus.focusNode!);
      expect(focusStops, [bodyFocus.focusNode]);

      // Clicking a cell focuses the body once.
      await tester.tap(find.byKey(ValueKey('rdg-cell-id-${rows[0]}')));
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'id'));
      expect(tapped, [rows[0]]);

      // Down/Right move cursor without changing tapped items.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[1], 'name'));

      // Space toggles current row in multiple mode.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0], rows[1]});

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0]});

      // Enter triggers itemTapped.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tapped, [rows[0], rows[1]]);
    });

    testWidgets('Left and Right respect RTL direction', (tester) async {
      final rows = _sampleRows(2);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        textDirection: TextDirection.rtl,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 400,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.cell,
        ),
      );

      await tester.tap(find.byKey(ValueKey('rdg-cell-id-${rows[0]}')));
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'id'));

      // In RTL, ArrowLeft advances toward the end (next column).
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'name'));

      // ArrowRight moves back toward the start (previous column).
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'id'));
    });

    testWidgets('arrow keys in filter row text field do not move grid cursor', (
      tester,
    ) async {
      final rows = _sampleRows(3);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(showFilter: true),
          height: 400,
          pagingMode: PagingMode.pager,
          filterable: FilterableMode.row,
          selectionMode: GridSelectionMode.single,
        ),
      );

      await tester.tap(find.byKey(ValueKey('rdg-cell-name-${rows[0]}')));
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'name'));

      // Focus the filter row text field and send arrow keys.
      final filterField = find.descendant(
        of: find.byKey(const ValueKey('rdg-filter-row-cell-name')),
        matching: find.byType(TextField),
      );
      await tester.tap(filterField);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();

      expect(controller.currentCell, GridCell(rows[0], 'name'));
    });
  });

  group('Scrolling to current cell', () {
    testWidgets('fixed mode scrolls horizontally to unbuilt columns and past frozen columns', (
      tester,
    ) async {
      final rows = _sampleRows(2);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      final columns = [
        StringColumn<_Person>(
          fieldName: 'c0',
          header: const ColumnHeader(text: 'C0'),
          value: (row) => 'R${row.id}-C0',
          width: 120,
          frozen: true,
        ),
        for (var i = 1; i <= 7; i++)
          StringColumn<_Person>(
            fieldName: 'c$i',
            header: ColumnHeader(text: 'C$i'),
            value: (row) => 'R${row.id}-C$i',
            width: 150,
          ),
      ];

      await _pumpGrid(
        tester,
        size: const Size(420, 400),
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: columns,
          height: 360,
          layoutMode: GridLayoutMode.fixed,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.cell,
        ),
      );

      // Far column c7 is initially virtualized out.
      expect(find.byKey(ValueKey('rdg-cell-c7-${rows[0]}')), findsNothing);

      await tester.tap(find.byKey(ValueKey('rdg-cell-c0-${rows[0]}')));
      await tester.pumpAndSettle();

      for (var i = 0; i < 7; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(controller.currentCell, GridCell(rows[0], 'c7'));
      final c7Finder = find.byKey(ValueKey('rdg-cell-c7-${rows[0]}'));
      expect(c7Finder, findsOneWidget);

      final c0Rect = tester.getRect(find.byKey(ValueKey('rdg-cell-c0-${rows[0]}')));
      final c7Rect = tester.getRect(c7Finder);
      expect(c7Rect.left, greaterThanOrEqualTo(c0Rect.right - 0.5));
      expect(c7Rect.right, lessThanOrEqualTo(420));

      // Now move back to c1 and verify it is NOT hidden behind frozen c0.
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(controller.currentCell, GridCell(rows[0], 'c1'));
      final c1Rect = tester.getRect(find.byKey(ValueKey('rdg-cell-c1-${rows[0]}')));
      expect(c1Rect.left, greaterThanOrEqualTo(c0Rect.right - 0.5));
    });

    testWidgets('scrolls vertically when moving down through many rows', (
      tester,
    ) async {
      final rows = _sampleRows(25);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        size: const Size(600, 320),
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 300,
          pageSize: 25,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.single,
        ),
      );

      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 15; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(controller.currentCell, GridCell(rows[15], 'name'));
      expect(find.text('Person 16'), findsOneWidget);
    });
  });

  group('Revealing the current cell', () {
    Finder cell(int id) => find.byKey(ValueKey('rdg-cell-name-P$id'));

    Future<void> arrow(
      WidgetTester tester,
      LogicalKeyboardKey key, [
      int times = 1,
    ]) async {
      for (var i = 0; i < times; i++) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }
    }

    void expectInside(WidgetTester tester, Finder child, Rect bounds) {
      final rect = tester.getRect(child);
      expect(rect.top, greaterThanOrEqualTo(bounds.top - 0.5));
      expect(rect.bottom, lessThanOrEqualTo(bounds.bottom + 0.5));
    }

    Rect body(WidgetTester tester) => tester.getRect(
      find.byKey(const ValueKey('rdg-body-scroll')),
    );

    testWidgets('below expanded detail rows', (tester) async {
      final rows = _sampleRows(30);
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: rows,
          columns: _basicColumns(),
          height: 350,
          pageSize: 30,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.cell,
          expandedItems: {rows[0], rows[1]},
          detailBuilder: (context, item) => const SizedBox(height: 90),
        ),
      );

      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();
      for (var id = 2; id <= 12; id++) {
        await arrow(tester, LogicalKeyboardKey.arrowDown);
        expectInside(tester, cell(id), body(tester));
      }
    });

    testWidgets('after the row was scrolled away', (tester) async {
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: _sampleRows(100),
          columns: _basicColumns(),
          height: 350,
          pageSize: 100,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.cell,
        ),
      );

      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('rdg-body-scroll')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(cell(2), findsNothing);

      await arrow(tester, LogicalKeyboardKey.arrowDown);
      expectInside(tester, cell(3), body(tester));
    });

    testWidgets('in a shrink-wrapped grid inside a page', (tester) async {
      await _pumpGrid(
        tester,
        size: const Size(600, 300),
        grid: SingleChildScrollView(
          key: const ValueKey('page'),
          child: ResponsiveDataGrid<_Person>.clientSide(
            items: _sampleRows(30),
            columns: _basicColumns(),
            sizing: GridSizing.shrinkWrap,
            pageSize: 30,
            pagingMode: PagingMode.pager,
            selectionMode: GridSelectionMode.cell,
          ),
        ),
      );
      final page = tester.getRect(find.byKey(const ValueKey('page')));

      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();
      await arrow(tester, LogicalKeyboardKey.arrowDown, 20);
      expectInside(tester, cell(21), page);
      await arrow(tester, LogicalKeyboardKey.arrowUp, 20);
      expectInside(tester, cell(1), page);
    });

    testWidgets('below a stuck group header when moving up', (tester) async {
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: _sampleRows(40),
          columns: _basicColumns(),
          height: 350,
          pageSize: 40,
          pagingMode: PagingMode.pager,
          allowGrouping: true,
          selectionMode: GridSelectionMode.cell,
          initialLoadCriteria: LoadCriteria(
            skip: 0,
            take: 40,
            aggregates: [],
            groupBy: [GroupCriteria(fieldName: 'team', aggregates: [])],
          ),
        ),
      );

      await tester.tap(find.text('Person 3'));
      await tester.pumpAndSettle();
      await arrow(tester, LogicalKeyboardKey.arrowDown, 25);
      await arrow(tester, LogicalKeyboardKey.arrowUp, 20);

      final header = tester.getRect(find.textContaining('Beta').first);
      expect(
        tester.getRect(cell(8)).top,
        greaterThanOrEqualTo(header.bottom - 0.5),
      );
      expectInside(tester, cell(8), body(tester));
    });
  });

  for (final filterable in [FilterableMode.menu, FilterableMode.row]) {
    testWidgets('the pinned gutter keeps the header border ($filterable)', (
      tester,
    ) async {
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: _sampleRows(),
          columns: _basicColumns(showFilter: true),
          height: 400,
          filterable: filterable,
          selectionMode: GridSelectionMode.multiple,
        ),
      );

      final rows = tester
          .widgetList<GridTableRow>(
            find.descendant(
              of: find.byType(ResponsiveDataGridHeaderRowWidget<_Person>),
              matching: find.byType(GridTableRow),
            ),
          )
          .toList();
      // Only the last header row draws it, under the gutter too.
      expect(
        [for (final row in rows) row.frozenDecoration != null],
        filterable == FilterableMode.row ? [false, true] : [true],
      );
    });
  }

  group('Selection lifecycle', () {
    late ResponsiveDataGridController<_Person> controller;
    late List<Set<_Person>> changes;
    setUp(() {
      controller = ResponsiveDataGridController<_Person>();
      changes = [];
    });
    tearDown(() => controller.dispose());

    Widget grid(
      List<_Person> rows, {
      GridSelectionMode mode = GridSelectionMode.multiple,
      void Function(_Person)? tapped,
      int pageSize = 10,
    }) => ResponsiveDataGrid<_Person>.clientSide(
      controller: controller,
      items: rows,
      columns: _basicColumns(),
      height: 450,
      pageSize: pageSize,
      pagingMode: PagingMode.pager,
      selectionMode: mode,
      itemTapped: tapped,
      onSelectionChanged: changes.add,
    );

    testWidgets('rows removed from items leave the selection', (tester) async {
      final rows = _sampleRows(3);
      await _pumpGrid(tester, grid: grid(rows));
      controller.selectItems({rows[0], rows[1]});
      await tester.pumpAndSettle();

      await _pumpGrid(tester, grid: grid([rows[0], rows[2]]));
      expect(controller.selectedItems, {rows[0]});
      expect(changes.last, {rows[0]});
    });

    testWidgets('a removed current row clears the cursor', (tester) async {
      final rows = _sampleRows(3);
      final cells = <GridCell<_Person>?>[];
      Widget cellGrid(List<_Person> items) => ResponsiveDataGrid<_Person>.clientSide(
        controller: controller,
        items: items,
        columns: _basicColumns(),
        height: 450,
        selectionMode: GridSelectionMode.cell,
        onCurrentCellChanged: cells.add,
      );
      await _pumpGrid(tester, grid: cellGrid(rows));
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();

      await _pumpGrid(tester, grid: cellGrid([rows[1], rows[2]]));
      expect(controller.currentCell, isNull);
      expect(cells.last, isNull);
    });

    testWidgets('a row removed in place leaves on refresh', (tester) async {
      final rows = _sampleRows(3);
      await _pumpGrid(tester, grid: grid(rows));
      controller.selectItems({rows[0], rows[1]});
      await tester.pumpAndSettle();

      final kept = rows[1];
      rows.removeAt(0);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {kept});
      expect(changes.last, {kept});
    });

    testWidgets('switching to none reports the cleared cell', (tester) async {
      final rows = _sampleRows(3);
      final cells = <GridCell<_Person>?>[];
      Widget of(GridSelectionMode mode) =>
          ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            items: rows,
            columns: _basicColumns(),
            height: 450,
            selectionMode: mode,
            selectedItems: const {},
            onCurrentCellChanged: cells.add,
          );
      await _pumpGrid(tester, grid: of(GridSelectionMode.cell));
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();

      await _pumpGrid(tester, grid: of(GridSelectionMode.none));
      expect(cells.last, isNull);
    });

    testWidgets('a refresh keeps the shift anchor of a controlled selection', (
      tester,
    ) async {
      final rows = _sampleRows(5);
      var selected = <_Person>{};
      await _pumpGrid(
        tester,
        grid: StatefulBuilder(
          builder: (context, setState) =>
              ResponsiveDataGrid<_Person>.clientSide(
                controller: controller,
                items: rows,
                columns: _basicColumns(),
                height: 450,
                selectionMode: GridSelectionMode.multiple,
                selectedItems: selected,
                onSelectionChanged: (s) => setState(() => selected = s),
              ),
        ),
      );
      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      await controller.refresh();
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('Person 4'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(selected, {rows[1], rows[2], rows[3]});
    });

    testWidgets('a refresh from a cursor move does not throw', (tester) async {
      await _pumpGrid(
        tester,
        size: const Size(600, 300),
        grid: SingleChildScrollView(
          child: ResponsiveDataGrid<_Person>.clientSide(
            controller: controller,
            items: _sampleRows(30),
            columns: _basicColumns(),
            sizing: GridSizing.shrinkWrap,
            pageSize: 30,
            selectionMode: GridSelectionMode.cell,
            onCurrentCellChanged: (_) => controller.refresh(),
          ),
        ),
      );
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a checkbox tap does not scroll the grid sideways', (
      tester,
    ) async {
      await _pumpGrid(
        tester,
        size: const Size(420, 500),
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: _sampleRows(3),
          columns: [
            for (var i = 0; i < 6; i++)
              StringColumn<_Person>(
                fieldName: 'c$i',
                header: ColumnHeader(text: 'C$i'),
                value: (row) => row.name,
                width: 180,
              ),
          ],
          height: 400,
          selectionMode: GridSelectionMode.multiple,
        ),
      );
      final sideways = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .firstWhere((s) => s.position.axis == Axis.horizontal)
          .position;
      sideways.jumpTo(600);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Checkbox).at(2));
      await tester.pumpAndSettle();
      expect(sideways.pixels, 600);
    });

    testWidgets('a mode change keeps only what the mode allows', (
      tester,
    ) async {
      final rows = _sampleRows(3);
      await _pumpGrid(tester, grid: grid(rows));
      controller.selectItems({rows[0], rows[1]});
      await tester.pumpAndSettle();

      await _pumpGrid(
        tester,
        grid: grid(rows, mode: GridSelectionMode.single),
      );
      expect(controller.selectedItems, {rows[1]});
      expect(changes.last, {rows[1]});

      await _pumpGrid(tester, grid: grid(rows, mode: GridSelectionMode.cell));
      expect(controller.selectedItems, isEmpty);
      expect(changes.last, isEmpty);

      await _pumpGrid(tester, grid: grid(rows));
      expect(controller.selectedItems, isEmpty);
    });

    testWidgets('ctrl+A keeps rows selected on other pages', (tester) async {
      final rows = _sampleRows(4);
      await _pumpGrid(tester, grid: grid(rows, pageSize: 2));
      controller.selectItems({rows[3]});
      await tester.pumpAndSettle();
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();
      controller.selectItems({rows[3]});
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0], rows[1], rows[3]});
    });

    testWidgets('modified clicks select without opening the row', (
      tester,
    ) async {
      final rows = _sampleRows(3);
      final tapped = <_Person>[];
      await _pumpGrid(tester, grid: grid(rows, tapped: tapped.add));
      await tester.tap(find.text('Person 1'));
      for (final key in [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.shiftLeft,
      ]) {
        await tester.sendKeyDownEvent(key);
        await tester.tap(find.text('Person 3'));
        await tester.sendKeyUpEvent(key);
        await tester.pumpAndSettle();
      }
      expect(tapped, [rows[0]]);
    });

    testWidgets('modified arrows are left to the platform', (tester) async {
      final rows = _sampleRows(3);
      await _pumpGrid(tester, grid: grid(rows));
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(controller.currentCell?.item, rows[0]);
    });

    testWidgets('taking focus shows the first cell', (tester) async {
      final rows = _sampleRows(3);
      await _pumpGrid(tester, grid: grid(rows));
      expect(controller.currentCell, isNull);

      final body = tester
          .widgetList<Focus>(find.byType(Focus))
          .firstWhere((f) => f.focusNode?.debugLabel == 'rdg-body');
      body.focusNode!.requestFocus();
      await tester.pumpAndSettle();
      expect(controller.currentCell, GridCell(rows[0], 'id'));
      expect(controller.selectedItems, isEmpty);
    });

    testWidgets('keys do nothing while a load has failed', (tester) async {
      final rows = _sampleRows(3);
      var fail = false;
      final tapped = <_Person>[];
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.serverSide(
          controller: controller,
          columns: _basicColumns(),
          height: 450,
          selectionMode: GridSelectionMode.multiple,
          itemTapped: tapped.add,
          loadData: (criteria) async {
            if (fail) throw StateError('offline');
            return ListResponse(
              totalCount: rows.length,
              items: rows,
              groups: [],
              aggregates: [],
            );
          },
        ),
      );
      await tester.tap(find.text('Person 1'));
      await tester.pumpAndSettle();
      tapped.clear();
      fail = true;
      await controller.refresh();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(tapped, isEmpty);
      expect(controller.selectedItems, {rows[0]});
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0]});
      final focused = FocusManager.instance.primaryFocus;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, focused);
    });

    testWidgets('selection does not take the primary scroll controller', (
      tester,
    ) async {
      for (final mode in GridSelectionMode.values) {
        await _pumpGrid(tester, grid: grid(_sampleRows(3), mode: mode));
        final body = tester.widget<ScrollView>(
          find.byKey(const ValueKey('rdg-body-scroll')),
        );
        expect(body.controller, isNull);
      }
    });

    for (final mode in [GridSelectionMode.multiple, GridSelectionMode.cell]) {
      testWidgets('the theme colours the selection ($mode)', (tester) async {
        final rows = _sampleRows(3);
        const selected = Color(0x8000FF00);
        const border = Color(0xFFFF0000);
        final base = ThemeData();
        final gridTheme = ResponsiveDataGridTheme.fromTheme(base);
        await _pumpGrid(
          tester,
          theme: base.copyWith(
            extensions: [
              gridTheme.copyWith(
                body: gridTheme.body.copyWith(
                  selectedColor: selected,
                  currentCellBorderColor: border,
                  currentCellBorderWidth: 3,
                ),
              ),
            ],
          ),
          grid: grid(rows, mode: mode),
        );
        await tester.tap(find.text('Person 1'));
        await tester.pumpAndSettle();

        List<BoxDecoration> boxes(Finder of) => [
          for (final box in tester.widgetList<DecoratedBox>(
            find.descendant(of: of, matching: find.byType(DecoratedBox)),
          ))
            box.decoration as BoxDecoration,
        ];
        final current = boxes(
          find.byKey(ValueKey('rdg-cell-name-${rows[0]}')),
        );
        expect(
          current.map((d) => (d.border as Border?)?.top),
          contains(const BorderSide(color: border, width: 3)),
        );
        expect(
          current.map((d) => d.color),
          mode == GridSelectionMode.cell
              ? contains(selected)
              : isNot(contains(selected)),
        );
        final selectedFill = Color.alphaBlend(
          selected,
          gridTheme.body.fillForIndex(0),
        );
        for (final (row, matcher) in [
          (
            rows[0],
            mode == GridSelectionMode.multiple
                ? contains(selectedFill)
                : isNot(contains(selectedFill)),
          ),
          (rows[1], isNot(contains(selectedFill))),
        ]) {
          expect(
            boxes(find.byKey(ObjectKey(row))).map((d) => d.color),
            matcher,
          );
        }
      });
    }
  });

  group('Scrolling to a row that is not built', () {
    for (final pin in GridRowPin.values) {
      testWidgets('with a row pinned $pin', (tester) async {
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Person>.clientSide(
            items: _sampleRows(100),
            columns: _basicColumns(),
            height: 350,
            pageSize: 100,
            pagingMode: PagingMode.pager,
            selectionMode: GridSelectionMode.cell,
            rowPin: (item) => item.id == 100 ? pin : GridRowPin.none,
          ),
        );
        await tester.tap(find.text('Person 4'));
        await tester.pumpAndSettle();
        final body = find.byKey(const ValueKey('rdg-body-scroll'));
        await tester.drag(body, const Offset(0, -2500));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('rdg-cell-name-P5')),
          findsOneWidget,
        );
      });
    }

    testWidgets('after a tap handler took focus elsewhere', (tester) async {
      final other = FocusNode();
      addTearDown(other.dispose);
      await _pumpGrid(
        tester,
        grid: Column(
          children: [
            Focus(focusNode: other, child: const SizedBox(height: 10)),
            ResponsiveDataGrid<_Person>.clientSide(
              items: _sampleRows(100),
              columns: _basicColumns(),
              height: 350,
              pageSize: 100,
              pagingMode: PagingMode.pager,
              selectionMode: GridSelectionMode.cell,
              itemTapped: (_) => other.requestFocus(),
            ),
          ],
        ),
      );
      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('rdg-body-scroll')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();

      tester
          .widgetList<Focus>(find.byType(Focus))
          .firstWhere((f) => f.focusNode?.debugLabel == 'rdg-body')
          .focusNode!
          .requestFocus();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-cell-name-P2')), findsOneWidget);
    });

    testWidgets('when focus returns to the body', (tester) async {
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          items: _sampleRows(100),
          columns: _basicColumns(),
          height: 350,
          pageSize: 100,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.cell,
        ),
      );
      await tester.tap(find.text('Person 2'));
      await tester.pumpAndSettle();
      final node = tester
          .widgetList<Focus>(find.byType(Focus))
          .firstWhere((f) => f.focusNode?.debugLabel == 'rdg-body')
          .focusNode!;
      node.unfocus();
      await tester.drag(
        find.byKey(const ValueKey('rdg-body-scroll')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();

      node.requestFocus();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-cell-name-P2')), findsOneWidget);
    });
  });

  group('Grouped range selection and collapsed groups', () {
    testWidgets('shift+click and arrows follow visible grouped order', (
      tester,
    ) async {
      final rows = [
        const _Person(1, 'A1', 'Alpha'),
        const _Person(2, 'A2', 'Alpha'),
        const _Person(3, 'B1', 'Beta'),
        const _Person(4, 'B2', 'Beta'),
      ];
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 600,
          pagingMode: PagingMode.pager,
          allowGrouping: true,
          selectionMode: GridSelectionMode.multiple,
          initialLoadCriteria: LoadCriteria(
            skip: 0,
            take: 50,
            aggregates: [],
            groupBy: [GroupCriteria(fieldName: 'team', aggregates: [])],
          ),
        ),
      );

      // Anchor on A1, shift+click B1 across group boundary.
      await tester.tap(find.text('A1'));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('B1'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[0], rows[1], rows[2]});

      // Collapse Alpha group; arrows skip A1/A2 and start at B1.
      final collapseButtons = find.byTooltip('Collapse group');
      await tester.tap(collapseButtons.first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('B1'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(controller.currentCell?.item, rows[2]);
    });
  });

  group('Infinite scroll and pinned rows', () {
    testWidgets('pinned rows stay selectable in displayed order', (tester) async {
      final rows = _sampleRows(4);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 450,
          pagingMode: PagingMode.pager,
          selectionMode: GridSelectionMode.multiple,
          rowPin: (item) =>
              item.id == 4 ? GridRowPin.top : GridRowPin.none,
        ),
      );

      // Displayed order is P4 (pinned top), P1, P2, P3.
      await tester.tap(find.text('Person 4'));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('Person 2'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedItems, {rows[3], rows[0], rows[1]});
    });

    testWidgets('infinite scroll supports selection and header select-all', (
      tester,
    ) async {
      final rows = _sampleRows(6);
      final controller = ResponsiveDataGridController<_Person>();
      addTearDown(controller.dispose);

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Person>.clientSide(
          controller: controller,
          items: rows,
          columns: _basicColumns(),
          height: 450,
          pageSize: 10,
          pagingMode: PagingMode.infiniteScroll,
          selectionMode: GridSelectionMode.multiple,
        ),
      );

      await tester.tap(find.byKey(const ValueKey('rdg-select-all')));
      await tester.pumpAndSettle();
      expect(controller.selectedItems, rows.toSet());
    });
  });
}
