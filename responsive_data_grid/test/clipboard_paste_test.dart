import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

enum _Status { open, closed }

class _Row {
  final int id;
  String name;
  int? count;
  double? price;
  bool active;
  _Status status;

  _Row(
    this.id, {
    required this.name,
    this.count,
    this.price,
    this.active = false,
    this.status = _Status.open,
  });

  @override
  bool operator ==(Object other) => other is _Row && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Row($id)';

  _Row copy() => _Row(
    id,
    name: name,
    count: count,
    price: price,
    active: active,
    status: status,
  );
}

List<_Row> _rows() => [
  for (var i = 1; i <= 3; i++)
    _Row(i, name: 'Item $i', count: i * 1000, price: i * 1.5),
];

List<GridColumn<_Row, dynamic>> _columns({bool editable = true}) => [
  StringColumn<_Row>(
    fieldName: 'name',
    header: ColumnHeader(text: 'Name'),
    value: (r) => r.name,
    editable: editable,
    width: 140,
  ),
  IntColumn<_Row>(
    fieldName: 'count',
    header: ColumnHeader(text: 'Count'),
    value: (r) => r.count,
    editable: editable,
    width: 100,
  ),
  IntColumn<_Row>(
    fieldName: 'id',
    header: ColumnHeader(text: 'ID'),
    value: (r) => r.id,
    width: 60,
  ),
  DoubleColumn<_Row>(
    fieldName: 'price',
    header: ColumnHeader(text: 'Price'),
    value: (r) => r.price,
    editable: editable,
    width: 100,
  ),
  BoolColumn<_Row>(
    fieldName: 'active',
    header: ColumnHeader(text: 'Active'),
    value: (r) => r.active,
    trueText: 'Yes',
    falseText: 'No',
    editable: editable,
    width: 80,
  ),
  EnumColumn<_Row, _Status>(
    fieldName: 'status',
    header: ColumnHeader(text: 'Status'),
    values: _Status.values,
    valueText: (s) => s == _Status.open ? 'Open' : 'Closed',
    value: (r) => r.status,
    editable: editable,
    width: 100,
  ),
];

/// The clipboard holds [text]; a [gate] delays reading it.
void _clipboard(WidgetTester tester, String text, {Completer<void>? gate}) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.getData') {
      await gate?.future;
      return <String, dynamic>{'text': text};
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required List<_Row> items,
  GridCellCommit<_Row>? onCellCommit,
  GridRowEdit<_Row>? onRowEdit,
  GridEditMode editMode = GridEditMode.inCell,
  GridLayoutMode layoutMode = GridLayoutMode.fixed,
  bool editable = true,
  bool allowContextMenu = false,
  Size size = const Size(1200, 700),
  Locale? locale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        GridLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: GridLocalizations.supportedLocales,
      home: Scaffold(
        body: ResponsiveDataGrid<_Row>.clientSide(
          items: items,
          columns: _columns(editable: editable),
          layoutMode: layoutMode,
          selectionMode: GridSelectionMode.cell,
          editMode: editMode,
          onCellCommit: onCellCommit,
          onRowEdit: onRowEdit,
          allowContextMenu: allowContextMenu,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _cell(int id, String field) =>
    find.byKey(ValueKey('rdg-cell-$field-${_Row(id, name: '')}'));

Future<void> _select(WidgetTester tester, int id, String field) async {
  await tester.tap(_cell(id, field));
  await tester.pumpAndSettle();
}

Future<void> _paste(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// Records each save as `id.field=value`.
GridCellCommit<_Row> _record(List<String> saved) => (row, field, value) {
  saved.add('${row.id}.$field=$value');
  return null;
};

final _error = find.byKey(const ValueKey('rdg-paste-error'));

void main() {
  testWidgets('pastes one cell', (tester) async {
    final saved = <String>[];
    _clipboard(tester, 'Pasted\r\n');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 2, 'name');
    await _paste(tester);
    expect(saved, ['2.name=Pasted']);
  });

  for (final mode in GridLayoutMode.values) {
    for (final size in const [Size(390, 700), Size(1200, 700)]) {
      testWidgets('pastes 2x2 in ${mode.name} at ${size.width}', (
        tester,
      ) async {
        final saved = <String>[];
        _clipboard(tester, 'A\t7\r\nB\t8\r\n');
        await _pump(
          tester,
          items: _rows(),
          onCellCommit: _record(saved),
          layoutMode: mode,
          size: size,
        );
        await _select(tester, 1, 'name');
        await _paste(tester);
        expect(saved, ['1.name=A', '1.count=7', '2.name=B', '2.count=8']);
      });
    }

    for (final width in const [390.0, 1200.0]) {
      testWidgets('a failed paste shows its error in ${mode.name} at $width', (
        tester,
      ) async {
        _clipboard(tester, 'x');
        await _pump(
          tester,
          items: _rows(),
          onCellCommit: (row, field, value) => 'Not allowed',
          layoutMode: mode,
          size: Size(width, 700),
        );
        await _select(tester, 1, 'name');
        await _paste(tester);
        expect(find.text('Not allowed'), findsOneWidget);
        final dismiss = find.byKey(const ValueKey('rdg-paste-error-dismiss'));
        final message = tester.getRect(_error);
        expect(message.left, greaterThanOrEqualTo(0));
        expect(
          message.bottom,
          lessThanOrEqualTo(tester.getRect(_cell(1, 'name')).top),
        );
        expect(tester.getRect(dismiss).right, lessThanOrEqualTo(width));
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
        expect(_error, findsNothing);
      });
    }
  }

  testWidgets('a value pasted onto a masked cell is not split', (tester) async {
    final saved = <String>[];
    _clipboard(tester, 'pa,ss');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Row>.clientSide(
            items: _rows(),
            columns: [
              StringColumn<_Row>(
                fieldName: 'name',
                header: ColumnHeader(text: 'Name'),
                value: (r) => r.name,
                copyable: false,
                editable: true,
              ),
            ],
            selectionMode: GridSelectionMode.cell,
            editMode: GridEditMode.inCell,
            onCellCommit: _record(saved),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved, ['1.name=pa,ss']);
  });

  testWidgets('a cell that is editable but not copyable offers Paste', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, 'Secret');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Row>.clientSide(
            items: _rows(),
            columns: [
              StringColumn<_Row>(
                fieldName: 'name',
                header: ColumnHeader(text: 'Name'),
                value: (r) => r.name,
                copyable: false,
                editable: true,
              ),
            ],
            editMode: GridEditMode.inCell,
            onCellCommit: _record(saved),
            allowContextMenu: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getCenter(_cell(1, 'name')),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(saved, ['1.name=Secret']);
  });

  testWidgets('skips read-only columns by position and clips the rest', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, '5\t99\t2.5\nx\ty\tz\n');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 3, 'count');
    await _paste(tester);
    expect(saved, ['3.count=5', '3.price=2.5']);
  });

  testWidgets('paste passes over the columns that copy leaves out', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, 'A\t7');
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Row>.clientSide(
            items: _rows(),
            columns: [
              _columns().first,
              IntColumn<_Row>(
                fieldName: 'id',
                header: ColumnHeader(text: 'ID'),
                value: (r) => r.id,
                copyable: false,
                editable: true,
                width: 60,
              ),
              _columns()[1],
            ],
            selectionMode: GridSelectionMode.cell,
            editMode: GridEditMode.inCell,
            onCellCommit: _record(saved),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved, ['1.name=A', '1.count=7']);
  });

  testWidgets('a clipboard that cannot be read says so', (tester) async {
    final saved = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        throw PlatformException(code: 'paste_fail');
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await _paste(tester);

    expect(tester.takeException(), isA<PlatformException>());
    expect(find.text('Unable to read the clipboard.'), findsOneWidget);
    expect(saved, isEmpty);
  });

  for (final server in [false, true]) {
    testWidgets('a source swapped during a save takes no more values '
        '(${server ? 'loadData' : 'items'})', (tester) async {
      final saved = <String>[];
      final gate = Completer<void>();
      final first = _rows();
      final other = [for (final r in _rows()) r..name = 'Other ${r.id}'];
      _clipboard(tester, 'x\ny\nz');
      Widget grid(List<_Row> rows) {
        Future<String?> commit(_Row row, String field, dynamic value) async {
          saved.add('${row.name}=$value');
          await gate.future;
          return null;
        }

        return MaterialApp(
          home: Scaffold(
            body: server
                ? ResponsiveDataGrid<_Row>.serverSide(
                    loadData: (criteria) async => ListResponse<_Row>(
                      items: rows,
                      totalCount: rows.length,
                      groups: const [],
                      aggregates: const [],
                    ),
                    columns: _columns(),
                    selectionMode: GridSelectionMode.cell,
                    editMode: GridEditMode.inCell,
                    onCellCommit: commit,
                  )
                : ResponsiveDataGrid<_Row>.clientSide(
                    items: rows,
                    columns: _columns(),
                    selectionMode: GridSelectionMode.cell,
                    editMode: GridEditMode.inCell,
                    onCellCommit: commit,
                  ),
          ),
        );
      }

      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(grid(first));
      await tester.pumpAndSettle();
      await _select(tester, 1, 'name');
      await _paste(tester);
      await tester.pumpWidget(grid(other));
      await tester.pumpAndSettle();
      gate.complete();
      await tester.pumpAndSettle();

      expect(saved, ['Item 1=x']);
      expect(_error, findsOneWidget);
    });
  }

  testWidgets('booleans and enums reject other text', (tester) async {
    for (final (field, label) in [('active', 'Active'), ('status', 'Status')]) {
      final saved = <String>[];
      _clipboard(tester, 'maybe');
      await _pump(tester, items: _rows(), onCellCommit: _record(saved));
      await _select(tester, 1, field);
      await _paste(tester);
      expect(find.text('$label: Enter a valid value.'), findsOneWidget);
      expect(saved, isEmpty);
    }
  });

  testWidgets('the false text of a checkbox unticks it', (tester) async {
    final saved = <String>[];
    _clipboard(tester, 'No');
    await _pump(
      tester,
      items: _rows()..first.active = true,
      onCellCommit: _record(saved),
    );
    await _select(tester, 1, 'active');
    await _paste(tester);
    expect(saved, ['1.active=false']);
  });

  for (final (locale, text, field, expected) in [
    ('es', '2,50', 'price', '2.5'),
    ('es', '1.234,00', 'price', '1234.0'),
    ('es', '1.234,00', 'count', '1234'),
    ('es', '0,1234', 'price', '0.1234'),
    ('es', '1.5', 'price', '1.5'),
    ('en', '1,234.50', 'price', '1234.5'),
    ('en', '-1,234.5678', 'price', '-1234.5678'),
    ('en_IN', '12,34,567', 'count', '1234567'),
    ('sv', '\u22125\u00a0000', 'count', '-5000'),
  ]) {
    testWidgets('$locale reads $text into $field', (tester) async {
      final previous = intl.Intl.defaultLocale;
      intl.Intl.defaultLocale = locale;
      addTearDown(() => intl.Intl.defaultLocale = previous);
      final saved = <String>[];
      _clipboard(tester, text);
      final rows = _rows();
      rows.first.price = 9;
      await _pump(tester, items: rows, onCellCommit: _record(saved));
      await _select(tester, 1, field);
      await _paste(tester);
      expect(saved, ['1.$field=$expected']);
    });
  }

  for (final (locale, text, expected) in [
    (
      'en',
      'A,7\r\nB,8\r\n',
      ['1.name=A', '1.count=7', '2.name=B', '2.count=8'],
    ),
    ('en', '"Doe, John",7', ['1.name=Doe, John', '1.count=7']),
    ('en', 'Doe, John\t7', ['1.name=Doe, John', '1.count=7']),
    ('es', 'A;7', ['1.name=A', '1.count=7']),
    ('es', 'Doe, John', ['1.name=Doe, John']),
    ('en', '1,234', ['1.name=1,234']),
  ]) {
    testWidgets('$locale splits ${text.trim()} as expected', (tester) async {
      final previous = intl.Intl.defaultLocale;
      intl.Intl.defaultLocale = locale;
      addTearDown(() => intl.Intl.defaultLocale = previous);
      final saved = <String>[];
      _clipboard(tester, text);
      await _pump(tester, items: _rows(), onCellCommit: _record(saved));
      await _select(tester, 1, 'name');
      await _paste(tester);
      expect(saved, expected);
    });
  }

  testWidgets('text the grid copied itself is not read as CSV', (tester) async {
    String? clipboard;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String;
      }
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': clipboard};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final saved = <String>[];
    await _pump(
      tester,
      items: _rows()
        ..first.name = 'Doe, John'
        ..[1].name = 'Roe, Jane',
      onCellCommit: _record(saved),
    );
    await _select(tester, 1, 'name');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _select(tester, 2, 'name');
    await _paste(tester);
    expect(saved, ['2.name=Doe, John']);
  });

  testWidgets('a copy whose line ends were rewritten is still TSV', (
    tester,
  ) async {
    String? clipboard;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = ((call.arguments as Map)['text'] as String).replaceAll(
          '\n',
          '\r\n',
        );
      }
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': clipboard};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final saved = <String>[];
    await _pump(
      tester,
      items: _rows()
        ..first.name = 'Doe, John'
        ..[1].name = 'Roe, Jane',
      onCellCommit: _record(saved),
    );
    // Copy column values puts one name per line, with no tab.
    await tester.tapAt(
      tester.getCenter(find.text('Name')),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Copy column values'));
    await tester.tap(find.text('Copy column values'));
    await tester.pumpAndSettle();
    await _select(tester, 3, 'name');
    await _paste(tester);
    expect(clipboard, contains('\r\n'));
    expect(saved, ['3.name=Doe, John']);
  });

  testWidgets('inline mode saves each row once', (tester) async {
    final saved = <(int, Map<String, dynamic>)>[];
    _clipboard(tester, 'A\t7\nB\t8');
    await _pump(
      tester,
      items: _rows(),
      editMode: GridEditMode.inline,
      onRowEdit: (row, changes) {
        saved.add((row.id, changes));
        return null;
      },
    );
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved.map((s) => s.$1), [1, 2]);
    expect(saved.first.$2, {'name': 'A', 'count': 7});
    expect(saved.last.$2, {'name': 'B', 'count': 8});
  });

  testWidgets('reads quoted cells and strips only the copy apostrophe', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, '"a\tb\r\nc ""d"""\n\'=SUM(A1)\n\'quoted\'\n');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved, ['1.name=a b c "d"', '2.name==SUM(A1)', "3.name='quoted'"]);
  });

  testWidgets('a quote that does not wrap a cell stays in its text', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, '"hi" there\t1\n"open\t2');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved, [
      '1.name="hi" there',
      '1.count=1',
      '2.name="open',
      '2.count=2',
    ]);
  });

  testWidgets('reads the grouped numbers, booleans and enums the grid copies', (
    tester,
  ) async {
    final saved = <String>[];
    _clipboard(tester, '12,345');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'count');
    await _paste(tester);
    _clipboard(tester, 'yes\tClosed');
    await _select(tester, 1, 'active');
    await _paste(tester);
    expect(saved, [
      '1.count=12345',
      '1.active=true',
      '1.status=_Status.closed',
    ]);
  });

  testWidgets('reads the locale grouping and decimal marks', (tester) async {
    intl.Intl.defaultLocale = 'es';
    addTearDown(() => intl.Intl.defaultLocale = null);
    final saved = <String>[];
    _clipboard(tester, '1.234\t9\t2,5');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'count');
    await _paste(tester);
    expect(saved, ['1.count=1234', '1.price=2.5']);
  });

  testWidgets('leaves paste to a focused editor', (tester) async {
    final saved = <String>[];
    _clipboard(tester, 'Typed');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    await _paste(tester);
    expect(find.byKey(const ValueKey('rdg-editor-name')), findsOneWidget);
    expect(saved, isEmpty);
  });

  testWidgets('pasting a cell back onto itself saves nothing', (tester) async {
    final saved = <String>[];
    _clipboard(tester, '1,000');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'count');
    await _paste(tester);
    expect(saved, isEmpty);
    expect(_error, findsNothing);
  });

  testWidgets('one bad value saves nothing', (tester) async {
    final saved = <String>[];
    _clipboard(tester, 'A\t7\nB\tseven');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(saved, isEmpty);
    expect(find.text('Count: Enter a whole number.'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_error, findsNothing);
  });

  testWidgets('an empty value cannot clear a set checkbox', (tester) async {
    final saved = <String>[];
    _clipboard(tester, '\r\n');
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'active');
    await _paste(tester);
    expect(saved, isEmpty);
    expect(find.text('Active: Enter a valid value.'), findsOneWidget);
  });

  for (final editable in [false, true]) {
    testWidgets(
      editable
          ? 'ignores paste without an edit mode'
          : 'ignores paste without editable columns',
      (tester) async {
        final saved = <String>[];
        _clipboard(tester, 'Pasted');
        await _pump(
          tester,
          items: _rows(),
          editable: editable,
          editMode: editable ? GridEditMode.none : GridEditMode.inCell,
          onCellCommit: _record(saved),
          allowContextMenu: true,
        );
        await _select(tester, 1, 'name');
        await _paste(tester);
        await tester.tapAt(
          tester.getCenter(_cell(1, 'name')),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        expect(find.text('Paste'), findsNothing);
        expect(saved, isEmpty);
      },
    );
  }

  for (final (locale, label) in const [
    (Locale('en'), 'Paste'),
    (Locale('es'), 'Pegar'),
  ]) {
    testWidgets('the context menu offers $label', (tester) async {
      final saved = <String>[];
      _clipboard(tester, 'Menu');
      await _pump(
        tester,
        items: _rows(),
        onCellCommit: _record(saved),
        allowContextMenu: true,
        locale: locale,
      );
      await tester.tapAt(
        tester.getCenter(_cell(2, 'name')),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(saved, ['2.name=Menu']);
    });
  }

  testWidgets('a thrown save stops the paste and is reported', (tester) async {
    var calls = 0;
    _clipboard(tester, 'A\nB');
    await _pump(
      tester,
      items: _rows(),
      onCellCommit: (row, field, value) {
        calls++;
        throw StateError('offline');
      },
    );
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(tester.takeException(), isStateError);
    expect(calls, 1);
    expect(find.text('Unable to save changes.'), findsOneWidget);
  });

  testWidgets('a host that replaces rows gets each save on the new row', (
    tester,
  ) async {
    var items = _rows();
    late StateSetter rebuild;
    _clipboard(tester, 'A\t7\nB\t8');
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return ResponsiveDataGrid<_Row>.clientSide(
                items: items,
                columns: _columns(),
                selectionMode: GridSelectionMode.cell,
                editMode: GridEditMode.inCell,
                onCellCommit: (row, field, value) async {
                  final next = row.copy();
                  if (field == 'name') next.name = value as String;
                  if (field == 'count') next.count = value as int;
                  rebuild(() {
                    items = [for (final r in items) r == row ? next : r];
                  });
                  return null;
                },
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _select(tester, 1, 'name');
    await _paste(tester);
    expect(
      [for (final r in items) (r.name, r.count)],
      [('A', 7), ('B', 8), ('Item 3', 3000)],
    );
  });

  testWidgets('rows replaced while the clipboard is read save nothing', (
    tester,
  ) async {
    final saved = <String>[];
    final gate = Completer<void>();
    _clipboard(tester, 'A', gate: gate);
    await _pump(tester, items: _rows(), onCellCommit: _record(saved));
    await _select(tester, 1, 'name');
    await _paste(tester);
    await _pump(
      tester,
      items: _rows().reversed.toList(),
      onCellCommit: _record(saved),
    );
    gate.complete();
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
  });

  testWidgets('a row removed during a save stops the paste', (tester) async {
    final saved = <String>[];
    final pending = Completer<String?>();
    FutureOr<String?> commit(_Row row, String field, dynamic value) {
      saved.add('${row.id}.$field=$value');
      return pending.future;
    }

    _clipboard(tester, 'A\nB');
    await _pump(tester, items: _rows(), onCellCommit: commit);
    await _select(tester, 1, 'name');
    await _paste(tester);
    final left = _rows()..removeAt(1);
    await _pump(tester, items: left, onCellCommit: commit);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(saved, ['1.name=A']);
    expect(find.text('Unable to save changes.'), findsOneWidget);
  });
}
