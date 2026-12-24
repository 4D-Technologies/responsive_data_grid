import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart' show CustomSemanticsAction, SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

enum _Status { open, pending, closed }

class _Loaded {
  final String name;
  _Loaded(this.name);
}

class _Record {
  final int id;
  String name;
  int? count;
  double? price;
  num? rating;
  bool? active;
  DateTime? dueDate;
  TimeOfDay? startTime;
  Duration? elapsed;
  _Status? status;
  String group;

  _Record({
    required this.id,
    required this.name,
    this.count,
    this.price,
    this.rating,
    this.active,
    this.dueDate,
    this.startTime,
    this.elapsed,
    this.status,
    this.group = 'Alpha',
  });

  @override
  bool operator ==(Object other) => other is _Record && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'R$id';
}

List<_Record> _sampleRecords([int count = 4]) => [
  for (var i = 0; i < count; i++)
    _Record(
      id: i + 1,
      name: 'Item ${i + 1}',
      count: (i + 1) * 10,
      price: (i + 1) * 1.5,
      rating: i + 0.5,
      active: i.isEven,
      dueDate: DateTime(2026, 1, 10 + i),
      startTime: TimeOfDay(hour: 9 + i, minute: 15),
      elapsed: Duration(hours: 1, minutes: 30 + i),
      status: _Status.values[i % _Status.values.length],
      group: i < 2 ? 'Alpha' : 'Beta',
    ),
];

List<GridColumn<_Record, dynamic>> _typedColumns({
  bool editable = true,
  bool includeNonData = false,
  bool freezeId = false,
}) => [
  IntColumn<_Record>(
    fieldName: 'id',
    header: ColumnHeader(text: 'ID'),
    value: (r) => r.id,
    frozen: freezeId,
    width: 60,
    xsCols: 1,
  ),
  StringColumn<_Record>(
    fieldName: 'name',
    header: ColumnHeader(text: 'Name'),
    value: (r) => r.name,
    editable: editable,
    width: 140,
    xsCols: 3,
  ),
  IntColumn<_Record>(
    fieldName: 'count',
    header: ColumnHeader(text: 'Count'),
    value: (r) => r.count,
    editable: editable,
    width: 90,
    xsCols: 2,
  ),
  DoubleColumn<_Record>(
    fieldName: 'price',
    header: ColumnHeader(text: 'Price'),
    value: (r) => r.price,
    editable: editable,
    width: 90,
    xsCols: 2,
  ),
  NumColumn<_Record>(
    fieldName: 'rating',
    header: ColumnHeader(text: 'Rating'),
    value: (r) => r.rating,
    editable: editable,
    width: 90,
    xsCols: 2,
  ),
  BoolColumn<_Record>(
    fieldName: 'active',
    header: ColumnHeader(text: 'Active'),
    value: (r) => r.active,
    editable: editable,
    width: 80,
    xsCols: 1,
  ),
  DateTimeColumn<_Record>(
    fieldName: 'dueDate',
    header: ColumnHeader(text: 'Due'),
    value: (r) => r.dueDate,
    editable: editable,
    width: 140,
    xsCols: 2,
  ),
  TimeOfDayColumn<_Record>(
    fieldName: 'startTime',
    header: ColumnHeader(text: 'Time'),
    value: (r) => r.startTime,
    editable: editable,
    width: 110,
    xsCols: 2,
  ),
  DurationColumn<_Record>(
    fieldName: 'elapsed',
    header: ColumnHeader(text: 'Elapsed'),
    value: (r) => r.elapsed,
    editable: editable,
    width: 120,
    xsCols: 2,
  ),
  EnumColumn<_Record, _Status>(
    fieldName: 'status',
    header: ColumnHeader(text: 'Status'),
    values: _Status.values,
    valueText: (s) => s.name,
    value: (r) => r.status,
    editable: editable,
    width: 120,
    xsCols: 2,
  ),
  if (includeNonData) ...[
    WidgetColumn<_Record>(
      fieldName: 'badge',
      header: WidgetColumnHeader(text: 'Badge'),
      widget: (r) => Text('B${r.id}'),
      width: 60,
      xsCols: 1,
    ),
    CommandColumn<_Record>(
      fieldName: 'actions',
      header: CommandColumnHeader(text: 'Actions'),
      builder: (context, r) => const Icon(Icons.more_horiz, size: 16),
      width: 60,
      xsCols: 1,
    ),
  ],
];

List<GridColumn<_Record, dynamic>> _phoneColumns({
  bool editable = true,
  bool includeBool = true,
}) => [
  IntColumn<_Record>(
    fieldName: 'id',
    header: ColumnHeader(text: 'ID'),
    value: (r) => r.id,
    xsCols: 2,
  ),
  StringColumn<_Record>(
    fieldName: 'name',
    header: ColumnHeader(text: 'Name'),
    value: (r) => r.name,
    editable: editable,
    xsCols: 5,
  ),
  IntColumn<_Record>(
    fieldName: 'count',
    header: ColumnHeader(text: 'Qty'),
    value: (r) => r.count,
    editable: editable,
    xsCols: 3,
  ),
  if (includeBool)
    BoolColumn<_Record>(
      fieldName: 'active',
      header: ColumnHeader(text: 'On'),
      value: (r) => r.active,
      editable: editable,
      xsCols: 2,
    ),
];

Future<void> _pumpGrid(
  WidgetTester tester, {
  required Widget grid,
  Size size = const Size(1200, 700),
  GridLocalizations? l10n,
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
        body: l10n == null
            ? SizedBox(width: size.width, height: size.height, child: grid)
            : Builder(
                builder: (context) => Localizations.override(
                  context: context,
                  delegates: [_FixedGridLocalizationsDelegate(l10n)],
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: grid,
                  ),
                ),
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FixedGridLocalizationsDelegate
    extends LocalizationsDelegate<GridLocalizations> {
  final GridLocalizations value;
  const _FixedGridLocalizationsDelegate(this.value);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<GridLocalizations> load(Locale locale) async => value;

  @override
  bool shouldReload(covariant _FixedGridLocalizationsDelegate old) =>
      old.value != value;
}

void main() {
  group('Opt-in and read-only rules', () {
    testWidgets(
      'editMode none ignores double tap, keys, and controller start',
      (tester) async {
        final rows = _sampleRecords(2);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true),
            controller: controller,
            selectionMode: GridSelectionMode.cell,
          ),
        );

        final cell = find.byKey(ValueKey('rdg-cell-name-${rows.first}'));
        await tester.tap(cell);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(cell);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.f2);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);

        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
      },
    );

    testWidgets('missing commit callback keeps columns read-only', (
      tester,
    ) async {
      final rows = _sampleRecords(2);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _phoneColumns(editable: true),
          controller: controller,
          editMode: GridEditMode.inCell,
        ),
      );

      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
      expect(find.byKey(const ValueKey('rdg-editor-name')), findsNothing);
    });

    testWidgets(
      'non-editable, WidgetColumn, and CommandColumn stay read-only',
      (tester) async {
        final rows = _sampleRecords(2);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _typedColumns(editable: true, includeNonData: true),
            controller: controller,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) => null,
          ),
        );

        controller.startEdit(rows.first);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('rdg-editor-id')), findsNothing);
        expect(find.byKey(const ValueKey('rdg-editor-badge')), findsNothing);
        expect(find.byKey(const ValueKey('rdg-editor-actions')), findsNothing);
        expect(find.byKey(const ValueKey('rdg-editor-name')), findsOneWidget);
        expect(find.text('B1'), findsOneWidget);
        expect(find.byIcon(Icons.more_horiz), findsWidgets);
      },
    );
  });

  group('In-cell editing and typed editors', () {
    testWidgets(
      'edits string, int, double, num, bool, enum, date, time, duration',
      (tester) async {
        final rows = _sampleRecords(2);
        final commits = <(int, String, dynamic)>[];
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          size: const Size(1400, 700),
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _typedColumns(editable: true),
            controller: controller,
            layoutMode: GridLayoutMode.fixed,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) {
              commits.add((item.id, field, value));
              switch (field) {
                case 'name':
                  item.name = value as String;
                case 'count':
                  item.count = value as int?;
                case 'price':
                  item.price = value as double?;
                case 'rating':
                  item.rating = value as num?;
                case 'active':
                  item.active = value as bool?;
                case 'dueDate':
                  item.dueDate = value as DateTime?;
                case 'startTime':
                  item.startTime = value as TimeOfDay?;
                case 'elapsed':
                  item.elapsed = value as Duration?;
                case 'status':
                  item.status = value as _Status?;
              }
              return null;
            },
          ),
        );

        // String
        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Renamed',
        );
        expect(controller.hasUncommittedChanges, isTrue);
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.name, 'Renamed');

        // Int (negative)
        controller.startEdit(rows.first, fieldName: 'count');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '-7',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.count, -7);

        // Double
        controller.startEdit(rows.first, fieldName: 'price');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-price')),
          '19.75',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.price, 19.75);

        // Num
        controller.startEdit(rows.first, fieldName: 'rating');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-rating')),
          '4.5',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.rating, 4.5);

        // Bool
        controller.startEdit(rows.first, fieldName: 'active');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('rdg-editor-active')));
        await tester.pumpAndSettle();
        expect(controller.hasUncommittedChanges, isTrue);
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.active, isFalse);

        // DateTime
        controller.startEdit(rows.first, fieldName: 'dueDate');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-dueDate')),
          '2026-06-15',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.dueDate, DateTime(2026, 6, 15));

        // TimeOfDay
        controller.startEdit(rows.first, fieldName: 'startTime');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-startTime')),
          '2:45 PM',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.startTime, const TimeOfDay(hour: 14, minute: 45));

        // Duration (h:mm:ss and minutes)
        controller.startEdit(rows.first, fieldName: 'elapsed');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-elapsed')),
          '2:05:10',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(
          rows.first.elapsed,
          const Duration(hours: 2, minutes: 5, seconds: 10),
        );

        controller.startEdit(rows.first, fieldName: 'elapsed');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-elapsed')),
          '90',
        );
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.elapsed, const Duration(minutes: 90));

        // Enum
        controller.startEdit(rows.first, fieldName: 'status');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('rdg-editor-status')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('closed').last);
        await tester.pumpAndSettle();
        expect(controller.hasUncommittedChanges, isTrue);
        expect(await controller.commitEdit(), isTrue);
        await tester.pumpAndSettle();
        expect(rows.first.status, _Status.closed);

        expect(commits.length, 10);
      },
    );

    testWidgets(
      'empty numeric/date clears to null; nullable string keeps null',
      (tester) async {
        final rows = [_Record(id: 1, name: 'A', count: 5, active: null)];
        final received = <String, dynamic>{};
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true),
            controller: controller,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) {
              received[field] = value;
              return null;
            },
          ),
        );

        controller.startEdit(rows.first, fieldName: 'count');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '',
        );
        expect(await controller.commitEdit(), isTrue);
        expect(received.containsKey('count'), isTrue);
        expect(received['count'], isNull);

        // Nullable bool tristate cycles null -> false in Flutter Checkbox.
        controller.startEdit(rows.first, fieldName: 'active');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('rdg-editor-active')));
        await tester.pumpAndSettle();
        expect(await controller.commitEdit(), isTrue);
        expect(received['active'], isFalse);
      },
    );

    testWidgets('unchanged edit closes without calling commit callback', (
      tester,
    ) async {
      var calls = 0;
      final rows = _sampleRecords(1);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _phoneColumns(editable: true),
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            calls++;
            return null;
          },
        ),
      );

      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      expect(controller.hasUncommittedChanges, isFalse);
      expect(await controller.commitEdit(), isTrue);
      expect(controller.isEditing, isFalse);
      expect(calls, 0);
    });
  });

  group('Validation, rejection, async errors, and localization', () {
    testWidgets('parse errors keep editor open with localized messages', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        l10n: GridLocalizations.es,
        size: const Size(1400, 700),
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(editable: true),
          controller: controller,
          layoutMode: GridLayoutMode.fixed,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) => null,
        ),
      );

      Future<void> expectParseError(
        String field,
        String bad,
        String expectedMessage,
      ) async {
        controller.startEdit(rows.first, fieldName: field);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(ValueKey('rdg-editor-$field')), bad);
        expect(await controller.commitEdit(), isFalse);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isTrue);
        expect(find.text(expectedMessage), findsOneWidget);
        controller.cancelEdit();
        await tester.pumpAndSettle();
      }

      await expectParseError(
        'count',
        '1.5',
        GridLocalizations.es.invalidInteger,
      );
      await expectParseError(
        'price',
        'NaN',
        GridLocalizations.es.invalidNumber,
      );
      await expectParseError(
        'rating',
        'abc',
        GridLocalizations.es.invalidNumber,
      );
      await expectParseError(
        'dueDate',
        '2026-02-31',
        GridLocalizations.es.invalidDate,
      );
      await expectParseError(
        'startTime',
        '25:00',
        GridLocalizations.es.invalidTime,
      );
      await expectParseError(
        'elapsed',
        '1:75:00',
        GridLocalizations.es.invalidDuration,
      );
    });

    testWidgets('async rejection and thrown errors keep editor open', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      final controller = ResponsiveDataGridController<_Record>();
      var throwNext = false;
      Completer<String?>? pending;

      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _phoneColumns(editable: true),
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            if (pending != null) return pending.future;
            if (throwNext) {
              throw StateError('secret internal error');
            }
            return 'Must not be empty';
          },
        ),
      );

      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('rdg-editor-name')),
        'X',
      );
      expect(await controller.commitEdit(), isFalse);
      await tester.pumpAndSettle();
      expect(controller.isEditing, isTrue);
      expect(find.text('Must not be empty'), findsOneWidget);

      // Typing clears the error.
      await tester.enterText(
        find.byKey(const ValueKey('rdg-editor-name')),
        'Y',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-edit-error')), findsNothing);

      // Thrown exception displays localized fallback, never raw internals.
      throwNext = true;
      expect(await controller.commitEdit(), isFalse);
      expect(tester.takeException(), isA<StateError>());
      await tester.pumpAndSettle();
      expect(controller.isEditing, isTrue);
      expect(find.text(GridLocalizations.en.editFailed), findsOneWidget);
      expect(find.textContaining('secret internal'), findsNothing);

      // In-flight commit ignores duplicate commit and stale completion after cancel.
      throwNext = false;
      pending = Completer<String?>();
      final firstCommit = controller.commitEdit();
      await tester.pump();
      expect(await controller.commitEdit(), isFalse);
      controller.cancelEdit();
      await tester.pumpAndSettle();
      pending.complete('late error');
      expect(await firstCommit, isFalse);
      expect(controller.isEditing, isFalse);
      expect(find.text('late error'), findsNothing);
    });
  });

  group('Mouse click', () {
    for (final layoutMode in GridLayoutMode.values) {
      for (final width in [390.0, 1200.0]) {
        testWidgets('starts an in-cell edit, ${layoutMode.name} at $width', (
          tester,
        ) async {
          final rows = _sampleRecords(2);
          final controller = ResponsiveDataGridController<_Record>();
          final opened = <_Record>[];
          await _pumpGrid(
            tester,
            size: Size(width, 700),
            grid: ResponsiveDataGrid<_Record>.clientSide(
              items: rows,
              columns: _phoneColumns(editable: true),
              controller: controller,
              layoutMode: layoutMode,
              itemTapped: opened.add,
              editMode: GridEditMode.inCell,
              onCellCommit: (item, field, value) => null,
            ),
          );

          await tester.tap(
            find.byKey(ValueKey('rdg-cell-name-${rows.first}')),
            kind: PointerDeviceKind.mouse,
          );
          await tester.pumpAndSettle();

          expect(controller.editingItem, rows.first);
          expect(controller.editingFieldName, 'name');
          // A click that edits does not also open the row.
          expect(opened, isEmpty);
          expect(tester.takeException(), isNull);
        });
      }
    }

    Future<ResponsiveDataGridController<_Record>> pump(
      WidgetTester tester,
      List<_Record> rows, {
      GridEditMode editMode = GridEditMode.inCell,
      bool allowContextMenu = false,
    }) async {
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(),
          controller: controller,
          selectionMode: GridSelectionMode.multiple,
          editMode: editMode,
          allowContextMenu: allowContextMenu,
          onCellCommit: (item, field, value) => null,
          onRowEdit: (item, values) => null,
        ),
      );
      return controller;
    }

    testWidgets('with Shift or Ctrl held only selects', (tester) async {
      final rows = _sampleRecords(3);
      final controller = await pump(tester, rows);

      // Shift selects the row, then Ctrl takes it out again.
      for (final (key, selected) in [
        (LogicalKeyboardKey.shiftLeft, {rows[1]}),
        (LogicalKeyboardKey.controlLeft, <_Record>{}),
      ]) {
        await tester.sendKeyDownEvent(key);
        await tester.tap(find.text('Item 2'), kind: PointerDeviceKind.mouse);
        await tester.sendKeyUpEvent(key);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(controller.selectedItems, selected);
      }
    });

    testWidgets('selects only the row it edits', (tester) async {
      final rows = _sampleRecords(3);
      final controller = await pump(tester, rows);
      controller.selectItems(rows.toSet());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Item 2'), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();

      expect(controller.editingItem, rows[1]);
      expect(controller.selectedItems, {rows[1]});
    });

    testWidgets('on a read-only cell still opens the row', (tester) async {
      final rows = _sampleRecords(2);
      final controller = ResponsiveDataGridController<_Record>();
      final opened = <_Record>[];
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _phoneColumns(editable: false),
          controller: controller,
          selectionMode: GridSelectionMode.single,
          itemTapped: opened.add,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) => null,
        ),
      );

      await tester.tap(
        find.byKey(ValueKey('rdg-cell-name-${rows.first}')),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      expect(opened, [rows.first]);
      expect(controller.isEditing, isFalse);
    });

    testWidgets('is what a screen reader activation counts as', (tester) async {
      final semantics = tester.ensureSemantics();
      final rows = _sampleRecords(2);
      final controller = await pump(tester, rows);

      tester.semantics.tap(find.semantics.byLabel(RegExp('^Item 2')));
      await tester.pumpAndSettle();

      expect(controller.editingItem, rows[1]);
      semantics.dispose();
    });

    testWidgets('has a screen reader Edit action for inline rows', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final rows = _sampleRecords(2);
      final controller = await pump(
        tester,
        rows,
        editMode: GridEditMode.inline,
      );

      tester.semantics.customAction(
        find.semantics.byLabel(RegExp('^Item 2')),
        const CustomSemanticsAction(label: 'Edit'),
      );
      await tester.pumpAndSettle();

      expect(controller.editingItem, rows[1]);
      semantics.dispose();
    });

    testWidgets('a long touch press without a menu does nothing', (
      tester,
    ) async {
      final rows = _sampleRecords(3);
      final controller = await pump(tester, rows);
      controller.selectItems({rows[0], rows[1]});
      await tester.pumpAndSettle();

      final semantics = tester.ensureSemantics();
      expect(
        tester
            .getSemantics(find.text('Item 2'))
            .getSemanticsData()
            .hasAction(SemanticsAction.longPress),
        isFalse,
      );
      semantics.dispose();

      await tester.longPress(find.text('Item 2'));
      await tester.pumpAndSettle(const Duration(milliseconds: 10));
      expect(controller.selectedItems, {rows[0], rows[1]});

      // Nor is it the first of a double tap.
      await tester.tap(find.text('Item 2'));
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
    });

    testWidgets('selects first, and needs two for inline editing', (
      tester,
    ) async {
      final rows = _sampleRecords(3);
      final controller = await pump(
        tester,
        rows,
        editMode: GridEditMode.inline,
      );

      await tester.tap(find.text('Item 2'), kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.isEditing, isFalse);
      expect(controller.selectedItems, {rows[1]});

      await tester.tap(find.text('Item 2'), kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Item 2'), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(controller.editingItem, rows[1]);
    });

    testWidgets('a long press opens the menu without editing', (tester) async {
      final rows = _sampleRecords(2);
      final controller = await pump(tester, rows, allowContextMenu: true);

      await tester.longPress(find.text('Item 2'));
      await tester.pumpAndSettle();

      expect(find.text('Edit'), findsOneWidget);
      expect(controller.isEditing, isFalse);
    });
  });

  group('Keyboard and touch triggers', () {
    testWidgets(
      'a touch double tap starts an edit, a long press does not',
      (tester) async {
        final rows = _sampleRecords(2);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true),
            controller: controller,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) => null,
          ),
        );

        final cell = find.byKey(ValueKey('rdg-cell-name-${rows.first}'));
        await tester.tap(cell);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(cell);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isTrue);
        expect(controller.editingItem, rows.first);
        expect(controller.editingFieldName, 'name');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);

        await tester.longPress(cell);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
      },
    );

    testWidgets(
      'Enter/F2 start edit; Enter commits, Escape cancels, Tab/Shift+Tab move across editable cells',
      (tester) async {
        final rows = _sampleRecords(2);
        final commits = <(int, String, dynamic)>[];
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true, includeBool: false),
            controller: controller,
            selectionMode: GridSelectionMode.cell,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) {
              commits.add((item.id, field, value));
              if (field == 'name') item.name = value as String;
              if (field == 'count') item.count = value as int?;
              return null;
            },
          ),
        );

        // Select read-only 'id' cell on row 0; Enter should not open editor.
        await tester.tap(find.byKey(ValueKey('rdg-cell-id-${rows.first}')));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);

        // Move right to 'name' and press F2.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.f2);
        await tester.pumpAndSettle();
        expect(controller.editingItem, rows.first);
        expect(controller.editingFieldName, 'name');

        // Type and Tab -> commits name, moves to count on row 0.
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'First Edited',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(rows.first.name, 'First Edited');
        expect(controller.editingItem, rows.first);
        expect(controller.editingFieldName, 'count');

        // Invalid count blocks Tab advancement and stays open with error.
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          'bad',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(controller.editingItem, rows.first);
        expect(controller.editingFieldName, 'count');
        expect(find.byKey(const ValueKey('rdg-edit-error')), findsOneWidget);

        // Fix count and Tab -> wraps to row 1 'name' (skips read-only 'id').
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '42',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(rows.first.count, 42);
        expect(controller.editingItem, rows[1]);
        expect(controller.editingFieldName, 'name');

        // Shift+Tab wraps back to row 0 'count'.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        expect(controller.editingItem, rows.first);
        expect(controller.editingFieldName, 'count');

        // Enter commits and closes.
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '99',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(rows.first.count, 99);
        expect(commits.length, 3);
      },
    );
  });

  group('Inline row editing', () {
    testWidgets(
      'commits all changed fields together and cancels all on Cancel',
      (tester) async {
        final rows = _sampleRecords(2);
        Map<String, dynamic>? saved;
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          size: const Size(390, 700),
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true),
            controller: controller,
            layoutMode: GridLayoutMode.responsive,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) {
              saved = Map.of(values);
              if (values.containsKey('name')) {
                item.name = values['name'] as String;
              }
              if (values.containsKey('count')) {
                item.count = values['count'] as int?;
              }
              return null;
            },
          ),
        );

        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('rdg-edit-save')), findsOneWidget);
        expect(find.byKey(const ValueKey('rdg-edit-cancel')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Draft',
        );
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '123',
        );
        expect(controller.hasUncommittedChanges, isTrue);

        // Cancel discards all drafts.
        await tester.tap(find.byKey(const ValueKey('rdg-edit-cancel')));
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(controller.hasUncommittedChanges, isFalse);
        expect(rows.first.name, 'Item 1');
        expect(rows.first.count, 10);
        expect(saved, isNull);

        // Edit again and Save commits both fields together.
        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Saved',
        );
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '55',
        );
        await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(saved, {'name': 'Saved', 'count': 55});
        expect(rows.first.name, 'Saved');
        expect(rows.first.count, 55);
      },
    );

    testWidgets(
      'inline edit keeps row open on parse error, rejection, and thrown exception',
      (tester) async {
        final rows = _sampleRecords(2);
        var throwNext = false;
        var rejectNext = true;
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true, includeBool: false),
            controller: controller,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) async {
              if (throwNext) throw StateError('boom');
              if (rejectNext) return 'Row rejected';
              return null;
            },
          ),
        );

        controller.startEdit(rows.first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          'nope',
        );
        expect(await controller.commitEdit(), isFalse);
        await tester.pumpAndSettle();
        expect(find.text(GridLocalizations.en.invalidInteger), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-count')),
          '12',
        );
        expect(await controller.commitEdit(), isFalse);
        await tester.pumpAndSettle();
        expect(find.text('Row rejected'), findsOneWidget);

        throwNext = true;
        expect(await controller.commitEdit(), isFalse);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isA<StateError>());
        expect(find.text(GridLocalizations.en.editFailed), findsOneWidget);

        throwNext = false;
        rejectNext = false;
        expect(await controller.commitEdit(), isTrue);
        expect(controller.isEditing, isFalse);
      },
    );

    testWidgets(
      'date/time pickers update draft and column removal prunes edit',
      (tester) async {
        final rows = [
          _Record(
            id: 1,
            name: 'A',
            count: 1,
            price: 2.0,
            rating: 3,
            active: true,
            dueDate: DateTime(2026, 6, 15, 10, 30),
            startTime: const TimeOfDay(hour: 8, minute: 15),
            elapsed: const Duration(hours: -1, minutes: 5),
            status: _Status.open,
          ),
        ];
        final controller = ResponsiveDataGridController<_Record>();
        final columnsNotifier =
            ValueNotifier<List<GridColumn<_Record, dynamic>>>(
              _typedColumns(editable: true),
            );
        await _pumpGrid(
          tester,
          size: const Size(1400, 700),
          grid: ValueListenableBuilder<List<GridColumn<_Record, dynamic>>>(
            valueListenable: columnsNotifier,
            builder: (context, columns, _) =>
                ResponsiveDataGrid<_Record>.clientSide(
                  items: rows,
                  columns: columns,
                  controller: controller,
                  layoutMode: GridLayoutMode.fixed,
                  editMode: GridEditMode.inline,
                  onRowEdit: (item, values) {
                    if (values.containsKey('dueDate')) {
                      item.dueDate = values['dueDate'] as DateTime?;
                    }
                    if (values.containsKey('startTime')) {
                      item.startTime = values['startTime'] as TimeOfDay?;
                    }
                    return null;
                  },
                ),
          ),
        );

        controller.startEdit(rows.first, fieldName: 'dueDate');
        await tester.pumpAndSettle();

        // Open date picker and confirm OK.
        await tester.tap(
          find.byKey(const ValueKey('rdg-editor-picker-dueDate')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Open time picker and confirm OK.
        await tester.tap(
          find.byKey(const ValueKey('rdg-editor-picker-startTime')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        // Make a dirty change so column change exercises draft pruning instead
        // of closing a clean edit on reload.
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Keep Me',
        );
        expect(controller.hasUncommittedChanges, isTrue);

        // Removing one editable column keeps the inline edit open for the rest.
        columnsNotifier.value = [
          for (final col in _typedColumns(editable: true))
            if (col.fieldName != 'rating') col,
        ];
        await tester.pumpAndSettle();
        expect(controller.isEditing, isTrue);
        expect(controller.hasUncommittedChanges, isTrue);

        // Removing all editable columns cancels the inline edit.
        columnsNotifier.value = _typedColumns(editable: false);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);

        // AM time and negative duration parse cleanly.
        columnsNotifier.value = _typedColumns(editable: true);
        await tester.pumpAndSettle();
        controller.startEdit(rows.first, fieldName: 'startTime');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-startTime')),
          '12:30 AM',
        );
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-elapsed')),
          '-0:45:00',
        );
        expect(await controller.commitEdit(), isTrue);
      },
    );

    testWidgets(
      'fixed mode at 390px keeps editors on one line and save/cancel visible when scrolled',
      (tester) async {
        final rows = _sampleRecords(2);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          size: const Size(390, 700),
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _typedColumns(editable: true, freezeId: true),
            controller: controller,
            layoutMode: GridLayoutMode.fixed,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) => null,
          ),
        );

        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final nameRect = tester.getRect(
          find.byKey(const ValueKey('rdg-editor-name')),
        );
        final countRect = tester.getRect(
          find.byKey(const ValueKey('rdg-editor-count')),
        );
        // Columns stay on one line.
        expect((nameRect.center.dy - countRect.center.dy).abs(), lessThan(2));

        // Scroll horizontally and confirm Save/Cancel remain inside 390px viewport.
        final horizontal = find.byKey(
          const ValueKey('rdg-horizontal-scrollbar'),
        );
        await tester.drag(horizontal, const Offset(-300, 0));
        await tester.pumpAndSettle();
        final saveRect = tester.getRect(
          find.byKey(const ValueKey('rdg-edit-save')),
        );
        expect(saveRect.right, lessThanOrEqualTo(390));
        expect(saveRect.left, greaterThanOrEqualTo(0));
      },
    );

    testWidgets('Tab keeps the whole editing cell in view in fixed mode', (
      tester,
    ) async {
      final rows = _sampleRecords(2);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        size: const Size(390, 700),
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(editable: true, freezeId: true),
          controller: controller,
          layoutMode: GridLayoutMode.fixed,
          editMode: GridEditMode.inline,
          onRowEdit: (item, values) => null,
        ),
      );
      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();

      // Forward off the right edge, then back under the pinned column.
      for (final (field, back) in [
        ('count', false),
        ('price', false),
        ('rating', false),
        ('price', true),
        ('count', true),
        ('name', true),
      ]) {
        if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        final cell = tester.getRect(
          find
              .ancestor(
                of: find.byKey(ValueKey('rdg-editor-$field')),
                matching: find.byType(DecoratedBox),
              )
              .at(1),
        );
        expect(cell.right, lessThanOrEqualTo(390), reason: field);
        expect(cell.left, greaterThanOrEqualTo(60), reason: field);
      }
    });

    testWidgets('a double tap selects the row it edits', (tester) async {
      final rows = _sampleRecords(3);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(),
          controller: controller,
          selectionMode: GridSelectionMode.multiple,
          editMode: GridEditMode.inline,
          onRowEdit: (item, values) => null,
        ),
      );
      Future<void> doubleTap(String text) async {
        await tester.tap(find.text(text));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      controller.selectItems({rows[0], rows[1]});
      await tester.pumpAndSettle();
      await doubleTap('Item 3');
      expect(controller.selectedItems, {rows[2]});
      expect(controller.editingItem, rows[2]);
    });

    testWidgets('a checkbox and a dropdown are one Tab stop each', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(),
          controller: controller,
          editMode: GridEditMode.inline,
          onRowEdit: (item, values) => null,
        ),
      );
      controller.startEdit(rows.first, fieldName: 'rating');
      await tester.pumpAndSettle();

      bool focused(String field) => Focus.of(
        tester.element(
          find
              .descendant(
                of: find.byKey(ValueKey('rdg-editor-$field')),
                matching: find.byType(CustomPaint),
              )
              .first,
        ),
      ).hasPrimaryFocus;

      Future<void> tab() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }

      await tab();
      expect(focused('active'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(controller.hasUncommittedChanges, isTrue);

      await tab();
      final date = find.byKey(const ValueKey('rdg-editor-dueDate'));
      expect(tester.widget<TextField>(date).focusNode!.hasPrimaryFocus, isTrue);
      await tab(); // time
      await tab(); // elapsed
      await tab();
      expect(
        tester
            .widget<DropdownButton<Enum>>(
              find.byKey(const ValueKey('rdg-editor-status')),
            )
            .focusNode!
            .hasPrimaryFocus,
        isTrue,
      );
    });

    testWidgets('editing a date keeps UTC and the parts left alone', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      rows.first.dueDate = DateTime.utc(2026, 1, 10, 14, 30, 45, 0, 7);
      final controller = ResponsiveDataGridController<_Record>();
      Object? committed;
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(),
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            committed = value;
            return null;
          },
        ),
      );
      controller.startEdit(rows.first, fieldName: 'dueDate');
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('rdg-editor-dueDate'));
      expect(
        tester.widget<TextField>(editor).controller!.text,
        '2026-01-10 14:30:45.000007',
      );
      expect(controller.hasUncommittedChanges, isFalse);

      await tester.enterText(editor, '2026-01-12 14:30:45.000007');
      await controller.commitEdit();
      expect(committed, DateTime.utc(2026, 1, 12, 14, 30, 45, 0, 7));
    });

    testWidgets('the date picker opens on a date outside its usual range', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      rows.first.dueDate = DateTime(1850, 3, 4);
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _typedColumns(),
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) => null,
        ),
      );
      controller.startEdit(rows.first, fieldName: 'dueDate');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rdg-editor-picker-dueDate')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });
  });

  group('Lifecycle rules', () {
    testWidgets('an edit follows its row across a sort', (tester) async {
      final rows = [
        _Record(id: 1, name: 'Charlie', count: 3),
        _Record(id: 2, name: 'Alice', count: 1),
        _Record(id: 3, name: 'Bob', count: 2),
      ];
      final controller = ResponsiveDataGridController<_Record>();
      final key = GlobalKey<ResponsiveDataGridState<_Record>>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          key: key,
          items: rows,
          columns: _phoneColumns(editable: true, includeBool: false),
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            item.name = value as String;
            return null;
          },
        ),
      );

      // Dirty edit stays attached to Charlie when sorted descending -> ascending.
      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('rdg-editor-name')),
        'Charlie Draft',
      );
      expect(controller.hasUncommittedChanges, isTrue);
      key.currentState!.setColumnSort(
        key.currentState!.widget.columns[1],
        OrderDirections.descending,
      );
      await tester.pumpAndSettle();
      expect(controller.isEditing, isTrue);
      expect(controller.editingItem, rows.first);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('rdg-editor-name')))
            .controller!
            .text,
        'Charlie Draft',
      );
      expect(await controller.commitEdit(), isTrue);
      expect(rows.first.name, 'Charlie Draft');
      expect(rows[1].name, 'Alice');
    });

    testWidgets('paging or filtering the row away cancels the edit unsaved', (
      tester,
    ) async {
      final rows = _sampleRecords(4);
      final controller = ResponsiveDataGridController<_Record>();
      final key = GlobalKey<ResponsiveDataGridState<_Record>>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          key: key,
          items: rows,
          columns: _phoneColumns(editable: true, includeBool: false),
          controller: controller,
          pageSize: 2,
          pagingMode: PagingMode.pager,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            item.name = value as String;
            return null;
          },
        ),
      );

      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('rdg-editor-name')),
        'Page 1 Draft',
      );

      await controller.setPage(2);
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
      expect(rows.first.name, 'Item 1');

      await controller.setPage(1);
      await tester.pumpAndSettle();
      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('rdg-editor-name')),
        'Filtered Draft',
      );
      await key.currentState!.updateFilterCriteria([
        FilterCriteria<String>(
          fieldName: 'name',
          op: Operators.and,
          logicalOperator: Logic.equals,
          values: const ['Item 4'],
        ),
      ]);
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
      expect(await controller.commitEdit(), isFalse);
      expect(rows.first.name, 'Item 1');
    });

    testWidgets(
      'removing item from items cancels edit; changing editMode cancels edit',
      (tester) async {
        final rows = _sampleRecords(3);
        final controller = ResponsiveDataGridController<_Record>();
        final itemsNotifier = ValueNotifier<List<_Record>>(rows);
        final modeNotifier = ValueNotifier<GridEditMode>(GridEditMode.inCell);

        await _pumpGrid(
          tester,
          grid: ValueListenableBuilder<List<_Record>>(
            valueListenable: itemsNotifier,
            builder: (context, items, _) =>
                ValueListenableBuilder<GridEditMode>(
                  valueListenable: modeNotifier,
                  builder: (context, mode, _) =>
                      ResponsiveDataGrid<_Record>.clientSide(
                        items: items,
                        columns: _phoneColumns(
                          editable: true,
                          includeBool: false,
                        ),
                        controller: controller,
                        editMode: mode,
                        onCellCommit: (item, field, value) => null,
                        onRowEdit: (item, values) => null,
                      ),
                ),
          ),
        );

        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Dirty',
        );
        expect(controller.hasUncommittedChanges, isTrue);

        // Changing editMode cancels active edit.
        modeNotifier.value = GridEditMode.inline;
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(controller.hasUncommittedChanges, isFalse);

        // Removing edited row from items cancels active edit.
        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Will vanish',
        );
        itemsNotifier.value = [rows[1], rows[2]];
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse);
        expect(controller.hasUncommittedChanges, isFalse);
      },
    );

    testWidgets(
      'virtualization preserves draft across vertical scroll and reveals off-screen fixed column',
      (tester) async {
        final rows = _sampleRecords(40);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          size: const Size(390, 400),
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _typedColumns(editable: true, freezeId: true),
            controller: controller,
            layoutMode: GridLayoutMode.fixed,
            pagingMode: PagingMode.pager,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) => null,
          ),
        );

        // Start edit on an off-screen column ('status') -> revealed in view.
        controller.startEdit(rows.first, fieldName: 'status');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('rdg-editor-status')), findsOneWidget);
        controller.cancelEdit();
        await tester.pumpAndSettle();

        // Edit row 0 'name', scroll vertically off-screen, scroll back.
        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Virtualized Draft',
        );
        // Release focus so ListView evicts row 0 instead of keeping it alive.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final bodyScroll = find.byKey(const ValueKey('rdg-body-scroll'));
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(of: bodyScroll, matching: find.byType(Scrollable))
              .first,
        );
        scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('rdg-editor-name')), findsNothing);
        expect(controller.hasUncommittedChanges, isTrue);

        scrollable.position.jumpTo(0);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const ValueKey('rdg-editor-name')))
              .controller!
              .text,
          'Virtualized Draft',
        );
      },
    );

    testWidgets(
      'works with grouped rows, pinned rows, and selectionMode multiple',
      (tester) async {
        final rows = _sampleRecords(4);
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: [
              ..._phoneColumns(editable: true, includeBool: false),
              StringColumn<_Record>(
                fieldName: 'group',
                header: ColumnHeader(text: 'Group'),
                value: (r) => r.group,
                xsCols: 2,
              ),
            ],
            initialLoadCriteria: LoadCriteria(
              groupBy: [
                GroupCriteria(fieldName: 'group', aggregates: const []),
              ],
            ),
            allowGrouping: true,
            selectionMode: GridSelectionMode.multiple,
            controller: controller,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) {
              if (values.containsKey('name')) {
                item.name = values['name'] as String;
              }
              return null;
            },
          ),
        );

        controller.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Grouped Edit',
        );
        await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
        await tester.pumpAndSettle();
        expect(rows.first.name, 'Grouped Edit');

        // Pinned row editing.
        final pinnedController = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            items: rows,
            columns: _phoneColumns(editable: true, includeBool: false),
            rowPin: (r) => r.id == 1 ? GridRowPin.top : GridRowPin.none,
            controller: pinnedController,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) {
              if (field == 'name') item.name = value as String;
              return null;
            },
          ),
        );
        pinnedController.startEdit(rows.first, fieldName: 'name');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('rdg-editor-name')),
          'Pinned Edit',
        );
        expect(await pinnedController.commitEdit(), isTrue);
        expect(rows.first.name, 'Pinned Edit');
      },
    );

    testWidgets('uses theme tokens and supports Cupertino host', (
      tester,
    ) async {
      final base = ThemeData.light();
      final custom = ResponsiveDataGridTheme.fromTheme(base).copyWith(
        body: ResponsiveDataGridTheme.fromTheme(base).body.copyWith(
          editBorderColor: const Color(0xFF112233),
          editErrorColor: const Color(0xFFAA0000),
          editBackground: const Color(0xFFEEFFEE),
          editPadding: const EdgeInsets.all(5),
          editActionExtent: 34,
        ),
      );
      final lerped = custom.lerp(ResponsiveDataGridTheme.fromTheme(base), 0.5);
      expect(lerped.body.editActionExtent, 33);

      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final rows = _sampleRecords(2);
      final controller = ResponsiveDataGridController<_Record>();
      await tester.pumpWidget(
        cupertino.CupertinoApp(
          home: cupertino.CupertinoPageScaffold(
            child: ResponsiveDataGrid<_Record>.clientSide(
              items: rows,
              columns: _phoneColumns(editable: true, includeBool: false),
              controller: controller,
              editMode: GridEditMode.inline,
              onRowEdit: (item, values) => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.startEdit(rows.first, fieldName: 'name');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rdg-edit-save')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Review findings', () {
    Future<ResponsiveDataGridController<_Record>> pump(
      WidgetTester tester,
      List<_Record> rows, {
      GridEditMode editMode = GridEditMode.inCell,
      GridSelectionMode selectionMode = GridSelectionMode.none,
      GridLayoutMode layoutMode = GridLayoutMode.responsive,
      List<GridColumn<_Record, dynamic>>? columns,
      FutureOr<String?> Function(_Record, String, dynamic)? onCellCommit,
      Size size = const Size(1200, 700),
    }) async {
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        size: size,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: columns ?? _typedColumns(),
          controller: controller,
          layoutMode: layoutMode,
          editMode: editMode,
          selectionMode: selectionMode,
          onCellCommit: onCellCommit ?? (item, field, value) => null,
          onRowEdit: (item, values) => null,
        ),
      );
      return controller;
    }

    Finder editor(String field) => find.byKey(ValueKey('rdg-editor-$field'));

    Future<void> edit(
      WidgetTester tester,
      ResponsiveDataGridController<_Record> controller,
      _Record row,
      String field,
    ) async {
      controller.startEdit(row, fieldName: field);
      await tester.pumpAndSettle();
    }

    testWidgets('a server reload that replaces the row drops its draft', (
      tester,
    ) async {
      var batch = 'A';
      final committed = <Object?>[];
      final controller = ResponsiveDataGridController<_Loaded>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Loaded>.serverSide(
          loadData: (criteria) async => ListResponse<_Loaded>(
            totalCount: 1,
            items: [_Loaded('$batch-one')],
            aggregates: const [],
            groups: const [],
          ),
          columns: [
            StringColumn<_Loaded>(
              fieldName: 'name',
              header: ColumnHeader(text: 'Name'),
              value: (r) => r.name,
              editable: true,
            ),
          ],
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            committed.add(value);
            return null;
          },
        ),
      );
      await tester.tap(find.text('A-one'));
      await tester.tap(find.text('A-one'));
      await tester.pumpAndSettle();
      await tester.enterText(editor('name'), 'typed');
      batch = 'B';
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
      expect(await controller.commitEdit(), isFalse);
      expect(committed, isEmpty);
    });

    testWidgets('the commit gets the row on screen, not an older equal one', (
      tester,
    ) async {
      final shown = _sampleRecords(1);
      _Record? committedTo;
      final controller = await pump(
        tester,
        shown,
        onCellCommit: (item, field, value) {
          committedTo = item;
          return null;
        },
      );
      await edit(tester, controller, _Record(id: 1, name: 'STALE'), 'name');
      expect(
        tester.widget<TextField>(editor('name')).controller!.text,
        'Item 1',
      );
      await tester.enterText(editor('name'), 'typed');
      await controller.commitEdit();
      expect(identical(committedTo, shown.first), isTrue);
    });

    testWidgets('a duration too large to hold is invalid', (tester) async {
      final rows = _sampleRecords(1);
      final controller = await pump(tester, rows);
      await edit(tester, controller, rows.first, 'elapsed');
      for (final input in [
        '99999999999999999999:00:00',
        '9223372036854775807',
      ]) {
        await tester.enterText(editor('elapsed'), input);
        expect(await controller.commitEdit(), isFalse, reason: input);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('rdg-edit-error')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('dates and times that would roll over are invalid', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      final controller = await pump(tester, rows);
      await edit(tester, controller, rows.first, 'dueDate');
      for (final input in ['20260231', '2026-02-31', '2026-01-01 10:99']) {
        await tester.enterText(editor('dueDate'), input);
        expect(await controller.commitEdit(), isFalse, reason: input);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('hiding the edited column cancels the edit', (tester) async {
      for (final layout in GridLayoutMode.values) {
        final rows = _sampleRecords(1);
        final columns = _typedColumns();
        final key = GlobalKey<ResponsiveDataGridState<_Record>>();
        final controller = ResponsiveDataGridController<_Record>();
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            key: key,
            items: rows,
            columns: columns,
            controller: controller,
            layoutMode: layout,
            editMode: GridEditMode.inCell,
            onCellCommit: (item, field, value) => null,
          ),
        );
        await edit(tester, controller, rows.first, 'name');
        await tester.enterText(editor('name'), 'typed');
        key.currentState!.setColumnVisible('name', false);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse, reason: '$layout');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('nothing is saved while a load is pending or has failed', (
      tester,
    ) async {
      Completer<ListResponse<_Loaded>>? next;
      final committed = <Object?>[];
      final controller = ResponsiveDataGridController<_Loaded>();
      ListResponse<_Loaded> page() => ListResponse<_Loaded>(
        totalCount: 1,
        items: [_Loaded('one')],
        aggregates: const [],
        groups: const [],
      );
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Loaded>.serverSide(
          loadData: (criteria) => next?.future ?? Future.value(page()),
          columns: [
            StringColumn<_Loaded>(
              fieldName: 'name',
              header: ColumnHeader(text: 'Name'),
              value: (r) => r.name,
              editable: true,
            ),
          ],
          controller: controller,
          editMode: GridEditMode.inCell,
          onCellCommit: (item, field, value) {
            committed.add(value);
            return null;
          },
        ),
      );
      await tester.tap(find.text('one'));
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      await tester.enterText(editor('name'), 'typed');
      next = Completer();
      final refresh = controller.refresh();
      await tester.pump();
      expect(await controller.commitEdit(), isFalse);
      next.completeError(StateError('down'));
      await refresh;
      await tester.pump();
      expect(await controller.commitEdit(), isFalse);
      expect(committed, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a replaced row never shows or takes the old values', (
      tester,
    ) async {
      final controller = ResponsiveDataGridController<_Record>();
      Future<void> show(String name) => _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: [_Record(id: 1, name: name)],
          columns: _phoneColumns(includeBool: false),
          controller: controller,
          editMode: GridEditMode.inline,
          onRowEdit: (item, values) => null,
        ),
      );
      String text() =>
          tester.widget<TextField>(editor('name')).controller!.text;

      await show('A');
      controller.startEdit(_Record(id: 1, name: ''), fieldName: 'name');
      await tester.pumpAndSettle();
      await show('B');
      expect(controller.isEditing, isTrue);
      expect(text(), 'B');
      expect(controller.hasUncommittedChanges, isFalse);

      await tester.enterText(editor('name'), 'typed');
      await show('C');
      expect(controller.isEditing, isFalse);
    });

    testWidgets('inline never saves a changed column that was hidden', (
      tester,
    ) async {
      for (final layout in GridLayoutMode.values) {
        final rows = _sampleRecords(1);
        final key = GlobalKey<ResponsiveDataGridState<_Record>>();
        final controller = ResponsiveDataGridController<_Record>();
        final saved = <Object>[];
        await _pumpGrid(
          tester,
          grid: ResponsiveDataGrid<_Record>.clientSide(
            key: key,
            items: rows,
            columns: _typedColumns(),
            controller: controller,
            layoutMode: layout,
            editMode: GridEditMode.inline,
            onRowEdit: (item, values) {
              saved.add(values);
              return null;
            },
          ),
        );
        await edit(tester, controller, rows.first, 'name');
        // Hiding an untouched column leaves the edit open.
        key.currentState!.setColumnVisible('count', false);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isTrue, reason: '$layout');
        await tester.enterText(editor('name'), 'typed');
        key.currentState!.setColumnVisible('name', false);
        await tester.pumpAndSettle();
        expect(controller.isEditing, isFalse, reason: '$layout');
        expect(await controller.commitEdit(), isFalse);
        expect(saved, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a row being edited does not open on tap', (tester) async {
      final rows = _sampleRecords(1);
      final opened = <_Record>[];
      final controller = ResponsiveDataGridController<_Record>();
      await _pumpGrid(
        tester,
        grid: ResponsiveDataGrid<_Record>.clientSide(
          items: rows,
          columns: _phoneColumns(includeBool: false),
          controller: controller,
          itemTapped: opened.add,
          editMode: GridEditMode.inline,
          onRowEdit: (item, values) => null,
        ),
      );
      await edit(tester, controller, rows.first, 'name');
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(opened, isEmpty);
    });

    testWidgets('a number cleared to null shows as blank', (tester) async {
      final rows = _sampleRecords(1);
      final controller = await pump(
        tester,
        rows,
        onCellCommit: (item, field, value) {
          item.count = value as int?;
          return null;
        },
      );
      for (final field in ['count', 'price', 'rating']) {
        await edit(tester, controller, rows.first, field);
        await tester.enterText(editor(field), '');
        await controller.commitEdit();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: field);
      }
      expect(rows.first.count, isNull);

      final blank = [_Record(id: 2, name: 'Blank')];
      await pump(tester, blank);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a multi-line value is not editable', (tester) async {
      final rows = [_Record(id: 1, name: 'line1\nline2')];
      final controller = await pump(tester, rows);
      await edit(tester, controller, rows.first, 'name');
      expect(controller.isEditing, isFalse);
    });

    testWidgets('a touch user can save a checkbox', (tester) async {
      final rows = _sampleRecords(1);
      Object? committed;
      final controller = await pump(
        tester,
        rows,
        size: const Size(390, 700),
        columns: _phoneColumns(),
        onCellCommit: (item, field, value) {
          committed = value;
          return null;
        },
      );
      await edit(tester, controller, rows.first, 'active');
      await tester.tap(editor('active'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rdg-edit-save')));
      await tester.pumpAndSettle();
      expect(committed, false);
      expect(controller.isEditing, isFalse);
    });

    testWidgets('editing another cell saves the draft first', (tester) async {
      final rows = _sampleRecords(2);
      final saved = <Object?>[];
      var reject = true;
      final controller = await pump(
        tester,
        rows,
        onCellCommit: (item, field, value) {
          if (reject) return 'no';
          saved.add(value);
          return null;
        },
      );
      await edit(tester, controller, rows.first, 'name');
      await tester.enterText(editor('name'), 'typed');
      await edit(tester, controller, rows[1], 'name');
      expect(controller.editingItem, rows.first);
      expect(find.text('no'), findsOneWidget);

      reject = false;
      await edit(tester, controller, rows[1], 'name');
      expect(saved, ['typed']);
      expect(controller.editingItem, rows[1]);
    });

    testWidgets('Shift and Ctrl clicks still select with editing on', (
      tester,
    ) async {
      final rows = _sampleRecords(4);
      final controller = await pump(
        tester,
        rows,
        selectionMode: GridSelectionMode.multiple,
      );
      Future<void> click(String text, LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(key);
        await tester.tap(find.text(text));
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyUpEvent(key);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await tester.tap(find.text('Item 1'));
      await tester.pump();
      expect(controller.selectedItems, {rows[0]}, reason: 'no tap delay');
      await tester.pump(const Duration(milliseconds: 400));
      await click('Item 3', LogicalKeyboardKey.shiftLeft);
      expect(controller.selectedItems, {rows[0], rows[1], rows[2]});
      await click('Item 4', LogicalKeyboardKey.controlLeft);
      expect(controller.selectedItems, rows.toSet());
      expect(controller.isEditing, isFalse);
    });

    testWidgets('a rejected save leaves the caret where it was', (
      tester,
    ) async {
      final rows = _sampleRecords(1);
      final controller = await pump(
        tester,
        rows,
        onCellCommit: (item, field, value) => 'no',
      );
      await edit(tester, controller, rows.first, 'name');
      await tester.enterText(editor('name'), 'typed');
      final text = tester.widget<TextField>(editor('name')).controller!;
      text.selection = const TextSelection.collapsed(offset: 2);
      final before = tester.state(find.byType(EditableText));
      await controller.commitEdit();
      await tester.pumpAndSettle();
      expect(find.text('no'), findsOneWidget);
      expect(tester.state(find.byType(EditableText)), same(before));
      expect(
        tester.widget<TextField>(editor('name')).controller!.selection,
        const TextSelection.collapsed(offset: 2),
      );
    });
  });
}
