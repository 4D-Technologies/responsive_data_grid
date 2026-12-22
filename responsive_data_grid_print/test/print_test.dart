import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';
import 'package:responsive_data_grid_print/responsive_data_grid_print.dart';

typedef _Sale = ({int id, String region, int total, String pin});

const _sales = <_Sale>[
  (id: 1, region: 'North', total: 10, pin: 'secret1'),
  (id: 2, region: 'South', total: 20, pin: 'secret2'),
  (id: 3, region: 'North', total: 30, pin: 'secret3'),
];

List<GridColumn<_Sale, dynamic>> _columns() => [
  IntColumn<_Sale>(
    fieldName: 'id',
    header: const ColumnHeader(text: 'Number'),
    value: (row) => row.id,
    visible: false,
    xsCols: 3,
  ),
  StringColumn<_Sale>(
    fieldName: 'region',
    header: const ColumnHeader(text: 'Region'),
    value: (row) => row.region,
    xsCols: 4,
  ),
  IntColumn<_Sale>(
    fieldName: 'total',
    header: const ColumnHeader(text: 'Total'),
    value: (row) => row.total,
    aggregations: [
      const AggregateCriteria(
        fieldName: 'total',
        aggregation: Aggregations.sum,
      ),
    ],
    xsCols: 4,
  ),
  StringColumn<_Sale>(
    fieldName: 'pin',
    header: const ColumnHeader(text: 'Pin'),
    value: (row) => row.pin,
    copyable: false,
    xsCols: 4,
  ),
];

Future<void> _pump(
  WidgetTester tester,
  ResponsiveDataGridController<_Sale> controller, {
  List<_Sale> items = _sales,
  List<String> groupBy = const [],
  List<GridColumn<_Sale, dynamic>> extra = const [],
  Locale? locale,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        GridLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: GridLocalizations.supportedLocales,
      home: Scaffold(
        body: ResponsiveDataGrid<_Sale>.clientSide(
          controller: controller,
          items: items,
          columns: [..._columns(), ...extra],
          toolbar: GridToolbar(
            actions: GridPrintButton<_Sale>(controller: controller),
          ),
          initialLoadCriteria: groupBy.isEmpty
              ? null
              : LoadCriteria(
                  groupBy: [
                    for (final field in groupBy)
                      GroupCriteria(
                        fieldName: field,
                        aggregates: [],
                        direction: OrderDirections.ascending,
                      ),
                  ],
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The text drawn on the pages, in drawing order.
String _text(Uint8List pdf) {
  final raw = latin1.decode(pdf);
  final drawn = StringBuffer();
  for (final stream in RegExp(
    r'stream\r?\n(.*?)endstream',
    dotAll: true,
  ).allMatches(raw)) {
    final String content;
    try {
      content = latin1.decode(zlib.decode(latin1.encode(stream[1]!)));
    } on FormatException {
      continue;
    }
    for (final show in RegExp(r'\((.*?)\)\]?\s*T[Jj]').allMatches(content)) {
      drawn.write('${show[1]} ');
    }
  }
  return drawn.toString();
}

/// Answers the printing plugin, records the calls and the shared file name,
/// and completes [sent] when the document arrives.
List<String> _plugin(
  WidgetTester tester, {
  required bool canPrint,
  Completer<void>? sent,
}) {
  final calls = <String>[];
  const channel = MethodChannel('net.nfet.printing');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    calls.add(call.method);
    if (call.method == 'printingInfo') {
      return <String, dynamic>{'canPrint': canPrint, 'canShare': true};
    }
    if (call.method == 'sharePdf') {
      calls.add((call.arguments as Map)['name'] as String);
    }
    sent?.complete();
    return 1;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  return calls;
}

void main() {
  testWidgets('prints the visible columns, rows and totals', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller);

    final pdf = await tester.runAsync(
      () => buildGridPdf(controller.viewData!, title: 'Sales'),
    );
    final text = _text(pdf!);

    expect(text, contains('Sales'));
    expect(text, contains('Region'));
    expect(text, contains('South'));
    expect(text, contains('Total Sum: 60'));
    expect(text, isNot(contains('Number')));
    expect(text, isNot(contains('secret')));
    expect(text, isNot(contains('Pin')));
  });

  testWidgets('prints a heading for each group', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller, groupBy: ['region']);

    final pdf = await tester.runAsync(() => buildGridPdf(controller.viewData!));
    final text = _text(pdf!);

    expect('Region:'.allMatches(text), hasLength(2));
    expect(text.indexOf('North'), lessThan(text.indexOf('South')));
  });

  testWidgets('prints the rows it is given, over several pages', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller);
    final rows = [
      for (var i = 0; i < 1500; i++)
        (id: i, region: 'R$i', total: i, pin: 'secret'),
    ];

    final pdf = await tester.runAsync(
      () => buildGridPdf(controller.viewData!, rows: rows),
    );

    expect(_text(pdf!), contains('R1499'));
  });

  for (final canPrint in [true, false]) {
    testWidgets('the button ${canPrint ? 'prints' : 'shares'}', (tester) async {
      // Completes in the zone that waits on it, not the test's fake one.
      final sent = Completer<void>.sync();
      final calls = _plugin(tester, canPrint: canPrint, sent: sent);
      final controller = ResponsiveDataGridController<_Sale>();
      await _pump(tester, controller);

      final button = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Print'),
          matching: find.byType(IconButton),
        ),
      );

      // The PDF is built outside the test's clock.
      await tester.runAsync(() {
        button.onPressed!();
        return sent.future;
      });

      expect(calls, [
        'printingInfo',
        if (canPrint) 'printPdf' else ...['sharePdf', 'grid.pdf'],
      ]);
    });
  }

  testWidgets('a title cannot name a directory when shared', (tester) async {
    // Completes in the zone that waits on it, not the test's fake one.
    final sent = Completer<void>.sync();
    final calls = _plugin(tester, canPrint: false, sent: sent);
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller);

    await tester.runAsync(() => printGrid(controller, title: '../12/2026'));

    expect(calls.last, '.._12_2026.pdf');
  });

  testWidgets('a masked column never heads a group', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller, groupBy: ['pin', 'id']);
    expect(
      [for (final c in controller.viewData!.groupColumns) c.fieldName],
      ['pin', 'id'],
    );

    final pdf = await tester.runAsync(() => buildGridPdf(controller.viewData!));
    final text = _text(pdf!);

    expect(text, isNot(contains('secret')));
    // The hidden column still heads its groups.
    expect('Number:'.allMatches(text), hasLength(3));
  });

  testWidgets('widget and command columns are left out', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(
      tester,
      controller,
      extra: [
        WidgetColumn<_Sale>(
          fieldName: 'badge',
          header: WidgetColumnHeader(text: 'Badge'),
          widget: (row) => const Text('!'),
          xsCols: 2,
        ),
        CommandColumn<_Sale>(
          fieldName: 'actions',
          header: CommandColumnHeader(text: 'Actions'),
          builder: (context, row) => const Icon(Icons.edit),
          xsCols: 2,
        ),
      ],
    );

    final pdf = await tester.runAsync(() => buildGridPdf(controller.viewData!));
    final text = _text(pdf!);

    expect(text, contains('Region'));
    expect(text, isNot(contains('Badge')));
    expect(text, isNot(contains('Actions')));
  });

  testWidgets('given rows print without the totals of the view', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller);

    final pdf = await tester.runAsync(
      () => buildGridPdf(controller.viewData!, rows: [_sales.first]),
    );

    expect(_text(pdf!), isNot(contains('60')));
  });

  for (final groupBy in <List<String>>[
    [],
    ['region'],
  ]) {
    testWidgets('a very long value is cut off, grouped by $groupBy', (
      tester,
    ) async {
      final controller = ResponsiveDataGridController<_Sale>();
      await _pump(tester, controller, groupBy: groupBy);
      final rows = [
        (id: 1, region: List.filled(3000, 'word').join(' '), total: 1, pin: ''),
      ];

      final pdf = await tester.runAsync(
        () => buildGridPdf(controller.viewData!, rows: rows),
      );

      expect('word'.allMatches(_text(pdf!)).length, lessThan(3000));
    });
  }

  testWidgets('many columns print in landscape', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(
      tester,
      controller,
      extra: [
        for (var i = 0; i < 12; i++)
          StringColumn<_Sale>(
            fieldName: 'extra$i',
            header: ColumnHeader(text: 'Extra$i'),
            value: (row) => row.region,
            xsCols: 1,
          ),
      ],
    );

    final pdf = await tester.runAsync(() => buildGridPdf(controller.viewData!));

    expect(latin1.decode(pdf!), contains('/MediaBox[0 0 792 612]'));
    expect(_text(pdf), contains('Extra11'));
  });

  testWidgets('prints nothing while loading or after a failed load', (
    tester,
  ) async {
    // Sharing answers at once, so a print that slips through fails the test
    // rather than waiting on a print job.
    final calls = _plugin(tester, canPrint: false);
    final controller = ResponsiveDataGridController<_Sale>();
    addTearDown(controller.dispose);
    var gate = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Sale>.serverSide(
            controller: controller,
            pagingMode: PagingMode.pager,
            height: 500,
            loadData: (criteria) async {
              await gate.future;
              return const ListResponse(
                totalCount: 3,
                items: _sales,
                groups: [],
                aggregates: [],
              );
            },
            columns: _columns(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(await printGrid(controller), isFalse);

    gate.complete();
    await tester.pumpAndSettle();
    gate = Completer<void>();
    final refresh = controller.refresh();
    await tester.pump();
    // The old rows are still on screen.
    expect(controller.viewData!.items, _sales);
    expect(await printGrid(controller), isFalse);

    gate.completeError(StateError('offline'));
    await refresh;
    await tester.pumpAndSettle();
    expect(await printGrid(controller), isFalse);
    expect(calls, isEmpty);
  });

  testWidgets('the button is off with no rows and speaks Spanish', (
    tester,
  ) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(
      tester,
      controller,
      items: const [],
      locale: const Locale('es'),
    );

    final button = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Imprimir'),
        matching: find.byType(IconButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('prints nothing without a grid', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    addTearDown(controller.dispose);

    expect(await printGrid(controller), isFalse);
  });
}
