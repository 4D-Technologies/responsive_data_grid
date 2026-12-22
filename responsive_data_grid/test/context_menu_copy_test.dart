import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Row {
  final int id;
  final String name;
  final int count;
  final double price;
  final num delta;
  final String notes;

  const _Row({
    required this.id,
    required this.name,
    required this.count,
    required this.price,
    required this.delta,
    this.notes = '',
  });

  @override
  bool operator ==(Object other) => other is _Row && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Row($id)';
}

const _sampleRows = [
  _Row(id: 1, name: 'Alpha', count: -5, price: -12.5, delta: -7, notes: 'ok'),
  _Row(
    id: 2,
    name: 'Beta\tTwo\nLine',
    count: 10,
    price: 3.25,
    delta: 4,
    notes: '=SUM(A1:A2)',
  ),
  _Row(id: 3, name: '+cmd', count: 0, price: 0, delta: 0, notes: '-danger'),
  _Row(id: 4, name: '@at', count: 2, price: 1.0, delta: 1, notes: '\n=LEAD()'),
];

List<GridColumn<_Row, dynamic>> _columns({
  bool editable = false,
  bool includeWidgetAndCommand = false,
  bool hideNotesOnPhone = false,
}) => [
  StringColumn<_Row>(
    fieldName: 'name',
    header: ColumnHeader(text: 'Name', showOrderBy: true),
    value: (row) => row.name,
    editable: editable,
    width: 140,
    xsCols: 4,
    mediumCols: 3,
  ),
  IntColumn<_Row>(
    fieldName: 'count',
    header: ColumnHeader(text: 'Count', showOrderBy: true),
    value: (row) => row.count,
    editable: editable,
    width: 100,
    xsCols: 4,
    mediumCols: 2,
  ),
  DoubleColumn<_Row>(
    fieldName: 'price',
    header: ColumnHeader(text: 'Price'),
    value: (row) => row.price,
    width: 100,
    xsCols: 4,
    mediumCols: 2,
  ),
  NumColumn<_Row>(
    fieldName: 'delta',
    header: ColumnHeader(text: 'Delta'),
    value: (row) => row.delta,
    width: 100,
    xsCols: 4,
    mediumCols: 2,
  ),
  StringColumn<_Row>(
    fieldName: 'notes',
    header: ColumnHeader(text: 'Notes'),
    value: (row) => row.notes,
    width: 160,
    xsCols: hideNotesOnPhone ? 0 : 4,
    mediumCols: 3,
  ),
  if (includeWidgetAndCommand) ...[
    WidgetColumn<_Row>(
      fieldName: 'badge',
      header: WidgetColumnHeader(text: 'Badge'),
      widget: (row) => Text('#${row.id}'),
      width: 80,
      xsCols: 2,
      mediumCols: 2,
    ),
    CommandColumn<_Row>(
      fieldName: 'actions',
      header: CommandColumnHeader(text: 'Actions'),
      builder: (context, row) =>
          TextButton(onPressed: () {}, child: const Text('Act')),
      width: 80,
      xsCols: 2,
      mediumCols: 2,
    ),
  ],
];

List<String> _installClipboardMock(WidgetTester tester) {
  final writes = <String>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      final args = call.arguments as Map<dynamic, dynamic>;
      writes.add(args['text'] as String);
    } else if (call.method == 'Clipboard.getData') {
      return <String, dynamic>{'text': writes.isEmpty ? null : writes.last};
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return writes;
}

Future<void> _pumpGrid(
  WidgetTester tester, {
  Size size = const Size(1200, 800),
  List<_Row> items = _sampleRows,
  List<GridColumn<_Row, dynamic>>? columns,
  GridLayoutMode layoutMode = GridLayoutMode.fixed,
  GridSelectionMode selectionMode = GridSelectionMode.none,
  GridEditMode editMode = GridEditMode.none,
  GridCellCommit<_Row>? onCellCommit,
  bool allowContextMenu = false,
  GridContextMenuBuilder<_Row>? contextMenuBuilder,
  double menuSheetBreakpoint = 576,
  ResponsiveDataGridController<_Row>? controller,
  ThemeData? theme,
  Locale? locale,
  bool useCupertino = false,
  Future<ListResponse<_Row>?> Function(LoadCriteria criteria)? loadData,
  Widget? headerWidget,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final grid = loadData != null
      ? ResponsiveDataGrid<_Row>.serverSide(
          loadData: loadData,
          columns: columns ?? _columns(),
          layoutMode: layoutMode,
          selectionMode: selectionMode,
          editMode: editMode,
          onCellCommit: onCellCommit,
          allowContextMenu: allowContextMenu,
          contextMenuBuilder: contextMenuBuilder,
          menuSheetBreakpoint: menuSheetBreakpoint,
          controller: controller,
        )
      : ResponsiveDataGrid<_Row>.clientSide(
          items: items,
          columns: columns ?? _columns(),
          layoutMode: layoutMode,
          selectionMode: selectionMode,
          editMode: editMode,
          onCellCommit: onCellCommit,
          allowContextMenu: allowContextMenu,
          contextMenuBuilder: contextMenuBuilder,
          menuSheetBreakpoint: menuSheetBreakpoint,
          controller: controller,
        );

  final content = headerWidget == null
      ? grid
      : Column(
          children: [
            headerWidget,
            Expanded(child: grid),
          ],
        );

  if (useCupertino) {
    await tester.pumpWidget(
      cupertino.CupertinoApp(
        locale: locale,
        localizationsDelegates: const [GridLocalizations.delegate],
        supportedLocales: GridLocalizations.supportedLocales,
        home: cupertino.CupertinoPageScaffold(child: content),
      ),
    );
  } else {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: locale,
        localizationsDelegates: [
          GridLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: GridLocalizations.supportedLocales,
        home: Scaffold(body: content),
      ),
    );
  }
  await tester.pumpAndSettle();
}

Future<void> _rightClick(WidgetTester tester, Finder finder) async {
  final center = tester.getCenter(finder);
  await tester.tapAt(center, buttons: kSecondaryMouseButton);
  await tester.pumpAndSettle();
}

Future<void> _pressChord(
  WidgetTester tester, {
  required LogicalKeyboardKey key,
  LogicalKeyboardKey? modifier,
  bool settle = true,
}) async {
  if (modifier != null) {
    await tester.sendKeyDownEvent(modifier);
  }
  await tester.sendKeyEvent(key);
  if (modifier != null) {
    await tester.sendKeyUpEvent(modifier);
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('context menu is off by default and long-press still edits', (
    tester,
  ) async {
    await _pumpGrid(
      tester,
      columns: _columns(editable: true),
      editMode: GridEditMode.inCell,
      onCellCommit: (item, field, value) => null,
    );

    final cell = find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}'));
    await _rightClick(tester, cell);
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);

    await tester.longPress(cell);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
    expect(find.byKey(const ValueKey('rdg-edit-save')), findsOneWidget);
  });

  for (final mode in GridLayoutMode.values) {
    testWidgets('${mode.name}: right-click opens anchored menu on desktop', (
      tester,
    ) async {
      final writes = _installClipboardMock(tester);
      await _pumpGrid(
        tester,
        layoutMode: mode,
        allowContextMenu: true,
        selectionMode: GridSelectionMode.single,
      );

      final cell = find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}'));
      await _rightClick(tester, cell);

      expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Copy cell'), findsOneWidget);
      expect(find.text('Copy row'), findsOneWidget);
      expect(find.text('Copy selection'), findsOneWidget);

      await tester.tap(find.text('Copy cell'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
      expect(writes, ['Alpha']);
    });

    testWidgets(
      '${mode.name}: long-press opens bottom sheet on 390px phone and offers Edit',
      (tester) async {
        final controller = ResponsiveDataGridController<_Row>();
        await _pumpGrid(
          tester,
          size: const Size(390, 800),
          layoutMode: mode,
          columns: _columns(editable: true),
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) => null,
          allowContextMenu: true,
          controller: controller,
        );

        final cell = find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}'));
        await tester.longPress(cell);
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);
        expect(controller.isEditing, isFalse);
        expect(find.text('Edit'), findsOneWidget);

        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
        expect(controller.isEditing, isTrue);
      },
    );
  }

  testWidgets('double-tap still edits when allowContextMenu is true', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Row>();
    await _pumpGrid(
      tester,
      columns: _columns(editable: true),
      editMode: GridEditMode.inCell,
      onCellCommit: (item, field, value) => null,
      allowContextMenu: true,
      controller: controller,
    );

    final cell = find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}'));
    await tester.tap(cell);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(cell);
    await tester.pumpAndSettle();

    expect(controller.isEditing, isTrue);
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
  });

  testWidgets(
    'contextMenuBuilder can add destructive Delete, replace, or suppress',
    (tester) async {
      _Row? deleted;
      await _pumpGrid(
        tester,
        allowContextMenu: true,
        contextMenuBuilder: (context, item, column, defaults) => [
          ...defaults,
          GridContextMenuItem(
            label: 'Delete',
            icon: Icons.delete_outline,
            destructive: true,
            onPressed: () => deleted = item,
          ),
        ],
      );

      await _rightClick(
        tester,
        find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
      );
      expect(find.text('Copy cell'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, _sampleRows.first);

      // Replace items.
      await _pumpGrid(
        tester,
        allowContextMenu: true,
        contextMenuBuilder: (context, item, column, defaults) => [
          GridContextMenuItem(label: 'Custom only', onPressed: () {}),
        ],
      );
      await _rightClick(
        tester,
        find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
      );
      expect(find.text('Copy cell'), findsNothing);
      expect(find.text('Custom only'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      // Suppress menu with empty list.
      await _pumpGrid(
        tester,
        allowContextMenu: true,
        contextMenuBuilder: (context, item, column, defaults) => const [],
      );
      await _rightClick(
        tester,
        find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
      );
      expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
    },
  );

  testWidgets(
    'TSV sanitizes breaks and formula prefixes, leaves numbers alone, and omits widget/command columns',
    (tester) async {
      final writes = _installClipboardMock(tester);
      final controller = ResponsiveDataGridController<_Row>();
      await _pumpGrid(
        tester,
        columns: _columns(includeWidgetAndCommand: true),
        selectionMode: GridSelectionMode.multiple,
        allowContextMenu: true,
        controller: controller,
      );

      controller.selectItems(_sampleRows.toSet());
      await tester.pumpAndSettle();

      // Right-click a selected row: keeps multi-selection.
      await _rightClick(
        tester,
        find.byKey(ValueKey('rdg-cell-name-${_sampleRows[1]}')),
      );
      await tester.tap(find.text('Copy selection'));
      await tester.pumpAndSettle();

      expect(writes.length, 1);
      final lines = writes.last.split('\n');
      expect(lines, [
        'Alpha\t-5\t-12.5\t-7\tok',
        "Beta Two Line\t10\t3.25\t4\t'=SUM(A1:A2)",
        "'+cmd\t0\t0\t0\t'-danger",
        "'@at\t2\t1\t1\t' =LEAD()",
      ]);

      // Widget and command cells do not offer Copy cell.
      await _rightClick(
        tester,
        find.byKey(ValueKey('rdg-cell-badge-${_sampleRows.first}')),
      );
      expect(find.text('Copy cell'), findsNothing);
      expect(find.text('Copy row'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('TSV respects breakpoint visibility and column reorder', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    final key = GlobalKey<ResponsiveDataGridState<_Row>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Row>.clientSide(
            key: key,
            items: _sampleRows.take(1).toList(),
            columns: _columns(hideNotesOnPhone: true),
            layoutMode: GridLayoutMode.responsive,
            selectionMode: GridSelectionMode.single,
            allowContextMenu: true,
          ),
        ),
      ),
    );
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();

    // Reorder count before name.
    key.currentState!.reorderColumnByField('count', 'name');
    await tester.pumpAndSettle();

    await tester.longPress(
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy row'));
    await tester.pumpAndSettle();

    // count moved before name, and notes (xsCols: 0) is omitted on 390px.
    expect(writes, ['-5\tAlpha\t-12.5\t-7']);
  });

  testWidgets(
    'Ctrl+C and Cmd+C copy current cell or selected rows and never steal from text editors',
    (tester) async {
      final writes = _installClipboardMock(tester);
      final externalController = TextEditingController(text: 'hello');
      final externalFocus = FocusNode();
      addTearDown(externalController.dispose);
      addTearDown(externalFocus.dispose);

      // Cell mode.
      await _pumpGrid(
        tester,
        selectionMode: GridSelectionMode.cell,
        headerWidget: TextField(
          key: const ValueKey('external-input'),
          controller: externalController,
          focusNode: externalFocus,
        ),
      );

      await tester.tap(
        find.byKey(ValueKey('rdg-cell-notes-${_sampleRows[1]}')),
      );
      await tester.pumpAndSettle();
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(writes, ["'=SUM(A1:A2)"]);

      // Move to name with Cmd+C.
      await tester.tap(find.byKey(ValueKey('rdg-cell-name-${_sampleRows[0]}')));
      await tester.pumpAndSettle();
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.metaLeft,
      );
      expect(writes.last, 'Alpha');

      // Focus external TextField: Ctrl+C must not write grid data.
      externalFocus.requestFocus();
      await tester.pumpAndSettle();
      final countBefore = writes.length;
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(writes.length, countBefore);

      // Multiple mode with focused cell editor must not steal Ctrl+C.
      final gridController = ResponsiveDataGridController<_Row>();
      await _pumpGrid(
        tester,
        columns: _columns(editable: true),
        selectionMode: GridSelectionMode.multiple,
        editMode: GridEditMode.inCell,
        onCellCommit: (item, field, value) => null,
        controller: gridController,
      );
      await tester.tap(find.byKey(ValueKey('rdg-cell-name-${_sampleRows[0]}')));
      await tester.pumpAndSettle();
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(writes.last, 'Alpha\t-5\t-12.5\t-7\tok');

      gridController.startEdit(_sampleRows[0], fieldName: 'name');
      await tester.pumpAndSettle();
      final countBeforeEdit = writes.length;
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.controlLeft,
      );
      expect(writes.length, countBeforeEdit);
    },
  );

  testWidgets('Shift+F10, context menu key, arrows, Enter, and Escape work', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    await _pumpGrid(
      tester,
      selectionMode: GridSelectionMode.single,
      allowContextMenu: true,
    );

    await tester.tap(
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    await tester.pumpAndSettle();

    // Open with Shift+F10 and dismiss with Escape.
    await _pressChord(
      tester,
      key: LogicalKeyboardKey.f10,
      modifier: LogicalKeyboardKey.shiftLeft,
    );
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);

    // Open with context menu key, arrow down to Copy row, press Enter.
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
    expect(writes, ['Alpha\t-5\t-12.5\t-7\tok']);
  });

  testWidgets(
    'header right-click, long-press, and Shift+F10 open existing ColumnMenu with Copy column values',
    (tester) async {
      final writes = _installClipboardMock(tester);
      await _pumpGrid(tester, columns: _columns(includeWidgetAndCommand: true));

      // Right-click desktop header.
      await _rightClick(
        tester,
        find.byKey(const ValueKey('rdg-header-cell-notes')),
      );
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsOneWidget);
      expect(find.text('Copy column values'), findsOneWidget);
      await tester.tap(find.text('Copy column values'));
      await tester.pumpAndSettle();
      expect(writes, ["ok\n'=SUM(A1:A2)\n'-danger\n' =LEAD()"]);

      // Widget column menu omits Copy column values.
      await _rightClick(
        tester,
        find.byKey(const ValueKey('rdg-header-cell-badge')),
      );
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsOneWidget);
      expect(find.text('Copy column values'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsNothing);

      // Shift+F10 on a focused header opens ColumnMenu and Escape closes it.
      Focus.of(
        tester.element(
          find
              .descendant(
                of: find.byKey(const ValueKey('rdg-header-cell-notes')),
                matching: find.byType(GestureDetector),
              )
              .first,
        ),
      ).requestFocus();
      await tester.pumpAndSettle();
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.f10,
        modifier: LogicalKeyboardKey.shiftLeft,
      );
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsNothing);

      // Long-press on phone opens ColumnMenu bottom sheet.
      await _pumpGrid(tester, size: const Size(390, 800));
      await tester.longPress(find.text('Count'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsOneWidget);
      await tester.tap(find.text('Copy column values'));
      await tester.pumpAndSettle();
      expect(writes.last, '-5\n10\n0\n2');
    },
  );

  testWidgets('dismissing a right-click menu leaves the keyboard on the cell', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    await _pumpGrid(
      tester,
      allowContextMenu: true,
      selectionMode: GridSelectionMode.cell,
    );

    await _rightClick(
      tester,
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await _pressChord(
      tester,
      key: LogicalKeyboardKey.keyC,
      modifier: LogicalKeyboardKey.controlLeft,
    );
    expect(writes, ['Alpha']);

    await _pressChord(
      tester,
      key: LogicalKeyboardKey.f10,
      modifier: LogicalKeyboardKey.shiftLeft,
    );
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);
  });

  testWidgets('phone sheets keep their last row above the home indicator', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    await _pumpGrid(tester, size: const Size(390, 800), allowContextMenu: true);

    await tester.longPress(
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(TextButton).last).dy,
      lessThanOrEqualTo(800 - 34),
    );
  });

  Finder cellOf(String field, int row) =>
      find.byKey(ValueKey('rdg-cell-$field-${_sampleRows[row]}'));

  Future<void> ctrlC(WidgetTester tester) => _pressChord(
    tester,
    key: LogicalKeyboardKey.keyC,
    modifier: LogicalKeyboardKey.controlLeft,
  );

  testWidgets('nothing is copied from rows left behind by a failed reload', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    var fail = false;
    final controller = ResponsiveDataGridController<_Row>();
    await _pumpGrid(
      tester,
      allowContextMenu: true,
      controller: controller,
      loadData: (criteria) async => fail
          ? throw StateError('forbidden')
          : ListResponse<_Row>(
              items: _sampleRows,
              totalCount: 4,
              groups: const [],
              aggregates: const [],
            ),
    );

    await _rightClick(tester, cellOf('name', 0));
    fail = true;
    unawaited(controller.refresh());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy row'));
    await tester.pumpAndSettle();

    await _rightClick(tester, find.text('Count'));
    await tester.ensureVisible(find.text('Copy column values'));
    await tester.tap(find.text('Copy column values'));
    await tester.pumpAndSettle();

    expect(writes, isEmpty);
  });

  for (final mode in [GridSelectionMode.cell, GridSelectionMode.multiple]) {
    testWidgets('${mode.name}: Ctrl+C never copies a replaced source', (
      tester,
    ) async {
      final writes = _installClipboardMock(tester);
      Future<ListResponse<_Row>?> first(LoadCriteria criteria) async =>
          ListResponse<_Row>(
            items: [_sampleRows[0]],
            totalCount: 1,
            groups: const [],
            aggregates: const [],
          );
      Future<ListResponse<_Row>?> second(LoadCriteria criteria) async =>
          ListResponse<_Row>(
            items: [_sampleRows[2]],
            totalCount: 1,
            groups: const [],
            aggregates: const [],
          );

      await _pumpGrid(tester, selectionMode: mode, loadData: first);
      await tester.tap(cellOf('name', 0));
      await tester.pumpAndSettle();
      await _pumpGrid(tester, selectionMode: mode, loadData: second);
      await ctrlC(tester);

      expect(writes, isEmpty);
    });
  }

  testWidgets('Ctrl+C skips a current cell hidden by the breakpoint', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    final columns = _columns(hideNotesOnPhone: true);
    await _pumpGrid(
      tester,
      layoutMode: GridLayoutMode.responsive,
      columns: columns,
      selectionMode: GridSelectionMode.cell,
    );
    await tester.tap(cellOf('notes', 0));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    await ctrlC(tester);

    expect(writes, isEmpty);
  });

  testWidgets('quote and full-width formula leads are neutralised', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    await _pumpGrid(
      tester,
      allowContextMenu: true,
      items: const [
        _Row(
          id: 1,
          name: '"=1+1"',
          count: 1,
          price: 1,
          delta: 1,
          notes: '＝1+1',
        ),
      ],
    );
    await _rightClick(tester, find.text('"=1+1"'));
    await tester.tap(find.text('Copy row'));
    await tester.pumpAndSettle();

    final cells = writes.single.split('\t');
    expect(cells.first, '\'"=1+1"');
    expect(cells.last, '\'＝1+1');
  });

  testWidgets('a column that is not copyable stays off the clipboard', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    await _pumpGrid(
      tester,
      allowContextMenu: true,
      columns: [
        StringColumn<_Row>(
          fieldName: 'name',
          header: ColumnHeader(text: 'Name'),
          value: (row) => row.name,
          xsCols: 6,
        ),
        StringColumn<_Row>(
          fieldName: 'notes',
          header: ColumnHeader(text: 'Notes'),
          value: (row) => row.notes,
          copyable: false,
          xsCols: 6,
        ),
      ],
    );

    await _rightClick(tester, cellOf('notes', 0));
    expect(find.text('Copy cell'), findsNothing);
    await tester.tap(find.text('Copy row'));
    await tester.pumpAndSettle();
    expect(writes, ['Alpha']);

    await _rightClick(tester, find.text('Notes'));
    expect(find.text('Copy column values'), findsNothing);
  });

  testWidgets('Ctrl+C copies the current cell when no row is selected', (
    tester,
  ) async {
    final writes = _installClipboardMock(tester);
    await _pumpGrid(tester, selectionMode: GridSelectionMode.multiple);
    await tester.tap(cellOf('name', 0));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    await ctrlC(tester);

    expect(writes, ['Alpha']);
  });

  for (final mode in GridLayoutMode.values) {
    testWidgets('${mode.name}: the menu opens at the pointer or the cell', (
      tester,
    ) async {
      await _pumpGrid(
        tester,
        layoutMode: mode,
        allowContextMenu: true,
        selectionMode: GridSelectionMode.cell,
      );
      final menu = find.byKey(const ValueKey('rdg-context-menu'));
      final cell = cellOf('name', 0);

      final click = tester.getCenter(cell);
      await _rightClick(tester, cell);
      expect(tester.getTopLeft(menu), click);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await _pressChord(
        tester,
        key: LogicalKeyboardKey.f10,
        modifier: LogicalKeyboardKey.shiftLeft,
      );
      final anchored = tester.getTopLeft(menu);
      expect(anchored.dy, greaterThan(tester.getTopLeft(cell).dy));
      expect(anchored.dy, lessThan(tester.getCenter(cellOf('name', 2)).dy));
    });

    testWidgets('${mode.name}: the menu flips to stay on screen', (
      tester,
    ) async {
      await _pumpGrid(
        tester,
        size: const Size(700, 220),
        layoutMode: mode,
        allowContextMenu: true,
      );
      final click = tester.getCenter(cellOf('notes', 3));
      await tester.tapAt(click, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();

      final menu = tester.getRect(
        find.byKey(const ValueKey('rdg-context-menu')),
      );
      expect(menu.right, click.dx);
      expect(menu.bottom, click.dy);
    });
  }

  testWidgets('a screen reader long-press opens menus beside their target', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpGrid(tester, allowContextMenu: true);
    final cell = tester.getRect(cellOf('count', 2));

    tester
        .widget<GestureDetector>(
          find
              .descendant(
                of: cellOf('count', 2),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onLongPressStart!(const LongPressStartDetails());
    await tester.pumpAndSettle();

    final menu = tester.getTopLeft(
      find.byKey(const ValueKey('rdg-context-menu')),
    );
    expect(menu.dx, closeTo(cell.left, 16));
    expect(menu.dy, greaterThan(cell.top));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Price'));
    tester
        .widget<GestureDetector>(
          find
              .ancestor(
                of: find.text('Price'),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onLongPressStart!(const LongPressStartDetails());
    await tester.pumpAndSettle();

    final columnMenu = tester.getTopLeft(find.text('Copy column values'));
    expect(columnMenu.dy, greaterThan(title.top));
    expect(columnMenu.dx, greaterThan(100));
    semantics.dispose();
  });

  testWidgets(
    'header reorder and resize still work with header long-press bound',
    (tester) async {
      final key = GlobalKey<ResponsiveDataGridState<_Row>>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ResponsiveDataGrid<_Row>.clientSide(
              key: key,
              items: _sampleRows,
              columns: _columns(),
              layoutMode: GridLayoutMode.fixed,
            ),
          ),
        ),
      );
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();

      // Drag-resize count column.
      final beforeWidth = key.currentState!.layoutColumns[1].width!;
      final resizeHandle = find.byKey(
        const ValueKey('rdg-header-resize-count'),
      );
      await tester.drag(resizeHandle, const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(
        key.currentState!.layoutColumns[1].width,
        greaterThan(beforeWidth),
      );
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsNothing);

      // Drag-reorder count onto name header.
      final countHeader = find.byKey(const ValueKey('rdg-header-cell-count'));
      final nameHeader = find.byKey(const ValueKey('rdg-header-cell-name'));
      final dragDelta =
          tester.getCenter(nameHeader) - tester.getCenter(countHeader);
      await tester.drag(countHeader, dragDelta);
      await tester.pumpAndSettle();
      expect(key.currentState!.layoutColumns.first.fieldName, 'count');
      expect(find.byKey(const ValueKey('rdg-column-menu')), findsNothing);
    },
  );

  testWidgets('applies GridMenuTheme colors and Spanish localization', (
    tester,
  ) async {
    final base = ThemeData(useMaterial3: true);
    final gridTheme = ResponsiveDataGridTheme.fromTheme(base);
    const customFg = Color(0xFF123456);
    const customDestructive = Color(0xFFABCDEF);
    final themed = base.copyWith(
      extensions: [
        gridTheme.copyWith(
          menu: gridTheme.menu.copyWith(
            itemForeground: customFg,
            destructiveForeground: customDestructive,
          ),
        ),
      ],
    );

    await _pumpGrid(
      tester,
      theme: themed,
      locale: const Locale('es'),
      selectionMode: GridSelectionMode.single,
      allowContextMenu: true,
      contextMenuBuilder: (context, item, column, defaults) => [
        ...defaults,
        GridContextMenuItem(
          label: 'Eliminar',
          icon: Icons.delete_outline,
          destructive: true,
          onPressed: () {},
        ),
      ],
    );

    await _rightClick(
      tester,
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    expect(find.text('Copiar celda'), findsOneWidget);
    expect(find.text('Copiar fila'), findsOneWidget);
    expect(find.text('Copiar selección'), findsOneWidget);
    expect(find.text('Eliminar'), findsOneWidget);

    final copyButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Copiar celda'),
        matching: find.byType(TextButton),
      ),
    );
    final deleteButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Eliminar'),
        matching: find.byType(TextButton),
      ),
    );
    expect(copyButton.style?.foregroundColor?.resolve({}), customFg);
    expect(deleteButton.style?.foregroundColor?.resolve({}), customDestructive);
  });

  testWidgets('works inside CupertinoApp on phone and desktop', (tester) async {
    final writes = _installClipboardMock(tester);

    // Phone bottom sheet for cell context menu and column menu.
    await _pumpGrid(
      tester,
      size: const Size(390, 800),
      useCupertino: true,
      allowContextMenu: true,
      selectionMode: GridSelectionMode.single,
    );
    await tester.longPress(
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.text('Copy cell'));
    await tester.pumpAndSettle();
    expect(writes, ['Alpha']);

    await tester.longPress(find.byKey(const ValueKey('rdg-header-cell-name')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rdg-column-menu')), findsOneWidget);
    await tester.tap(find.text('Copy column values'));
    await tester.pumpAndSettle();
    expect(writes.last, startsWith('Alpha\n'));

    // Desktop anchored menu.
    await _pumpGrid(
      tester,
      size: const Size(1200, 800),
      useCupertino: true,
      allowContextMenu: true,
      selectionMode: GridSelectionMode.single,
    );
    await _rightClick(
      tester,
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'loading state consumes Ctrl+C and Shift+F10 without copying stale data',
    (tester) async {
      final writes = _installClipboardMock(tester);
      final pending = Completer<ListResponse<_Row>?>();
      var loads = 0;

      await _pumpGrid(
        tester,
        selectionMode: GridSelectionMode.single,
        allowContextMenu: true,
        loadData: (criteria) async {
          loads++;
          if (loads == 1) {
            return ListResponse<_Row>(
              items: _sampleRows,
              totalCount: 4,
              groups: const [],
              aggregates: const [],
            );
          }
          return pending.future;
        },
      );

      final state = tester.state<ResponsiveDataGridState<_Row>>(
        find.byType(ResponsiveDataGrid<_Row>),
      );
      await tester.tap(
        find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
      );
      await tester.pumpAndSettle();

      state.refreshData();
      await tester.pump();
      expect(state.isLoading, isTrue);

      await _pressChord(
        tester,
        key: LogicalKeyboardKey.keyC,
        modifier: LogicalKeyboardKey.controlLeft,
        settle: false,
      );
      await _pressChord(
        tester,
        key: LogicalKeyboardKey.f10,
        modifier: LogicalKeyboardKey.shiftLeft,
        settle: false,
      );

      expect(writes, isEmpty);
      expect(find.byKey(const ValueKey('rdg-context-menu')), findsNothing);
      pending.complete(
        ListResponse<_Row>(
          items: _sampleRows,
          totalCount: 4,
          groups: const [],
          aggregates: const [],
        ),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('disposing the grid while context menu is open does not throw', (
    tester,
  ) async {
    await _pumpGrid(tester, allowContextMenu: true);
    await _rightClick(
      tester,
      find.byKey(ValueKey('rdg-cell-name-${_sampleRows.first}')),
    );
    expect(find.byKey(const ValueKey('rdg-context-menu')), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
