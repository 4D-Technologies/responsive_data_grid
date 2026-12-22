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
  bool grouped = false,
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
          columns: _columns(),
          toolbar: GridToolbar(
            actions: GridPrintButton<_Sale>(controller: controller),
          ),
          initialLoadCriteria: grouped
              ? LoadCriteria(
                  groupBy: [
                    GroupCriteria(
                      fieldName: 'region',
                      aggregates: [],
                      direction: OrderDirections.ascending,
                    ),
                  ],
                )
              : null,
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

/// Answers the printing plugin and records the calls.
List<String> _plugin(WidgetTester tester, {required bool canPrint}) {
  final calls = <String>[];
  const channel = MethodChannel('net.nfet.printing');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    calls.add(call.method);
    if (call.method == 'printingInfo') {
      return <String, dynamic>{'canPrint': canPrint, 'canShare': true};
    }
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
    expect(text, contains('60'));
    expect(text, isNot(contains('Number')));
    expect(text, isNot(contains('secret')));
    expect(text, isNot(contains('Pin')));
  });

  testWidgets('prints a heading for each group', (tester) async {
    final controller = ResponsiveDataGridController<_Sale>();
    await _pump(tester, controller, grouped: true);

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
      final calls = _plugin(tester, canPrint: canPrint);
      final controller = ResponsiveDataGridController<_Sale>();
      await _pump(tester, controller);

      await tester.tap(find.byTooltip('Print'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      await tester.pump();

      expect(calls, ['printingInfo', canPrint ? 'printPdf' : 'sharePdf']);
    });
  }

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
