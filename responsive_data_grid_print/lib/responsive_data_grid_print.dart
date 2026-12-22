/// Prints the current view of a [ResponsiveDataGrid].
library;

import 'dart:typed_data';

import 'package:client_filtering/client_filtering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

/// A toolbar button that prints what the grid of [controller] shows. Put it in
/// [GridToolbar.actions].
class GridPrintButton<TItem extends Object> extends StatelessWidget {
  final ResponsiveDataGridController<TItem> controller;

  /// Printed above the table, and the name of the print job.
  final String? title;

  /// The PDF's fonts and styles. The default fonts cover Latin-1 only.
  final pw.ThemeData? theme;

  const GridPrintButton({
    super.key,
    required this.controller,
    this.title,
    this.theme,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => IconButton(
      icon: const Icon(Icons.print),
      tooltip: GridLocalizations.of(context).print,
      onPressed: controller.viewData?.items.isEmpty ?? true
          ? null
          : () => printGrid(controller, title: title, theme: theme),
    ),
  );
}

/// Opens the system print dialog with the current view, or the share sheet
/// where the platform cannot print.
///
/// [rows] prints other rows than the ones on screen, such as every row that
/// matches the filters. Returns false when nothing was printed or shared:
/// no grid is attached, it is loading, or the user cancelled.
Future<bool> printGrid<TItem extends Object>(
  ResponsiveDataGridController<TItem> controller, {
  List<TItem>? rows,
  String? title,
  pw.ThemeData? theme,
}) async {
  final view = controller.viewData;
  if (view == null || controller.isLoading) return false;
  final name = title ?? 'grid';
  Future<Uint8List> build(PdfPageFormat format) => buildGridPdf(
    view,
    rows: rows,
    title: title,
    theme: theme,
    pageFormat: format,
  );
  final info = await Printing.info();
  return info.canPrint
      ? Printing.layoutPdf(name: name, onLayout: build)
      : Printing.sharePdf(
          bytes: await build(PdfPageFormat.letter),
          filename: '$name.pdf',
        );
}

/// Lays [view] out as a PDF table: its visible columns in order, under a
/// heading for each group, with the footer totals at the end.
///
/// Widget, command and `copyable: false` columns are left out.
Future<Uint8List> buildGridPdf<TItem extends Object>(
  GridViewData<TItem> view, {
  List<TItem>? rows,
  String? title,
  pw.ThemeData? theme,
  PdfPageFormat pageFormat = PdfPageFormat.letter,
}) {
  final columns = [
    for (final column in view.columns)
      if (column.copyable &&
          column is! WidgetColumn<TItem> &&
          column is! CommandColumn<TItem>)
        column,
  ];
  final document = pw.Document(theme: theme, title: title);
  document.addPage(
    pw.MultiPage(
      pageFormat: pageFormat,
      // The default of 20 pages is a few hundred rows.
      maxPages: 10000,
      build: (context) => [
        if (title != null) pw.Header(level: 0, text: title),
        if (columns.isNotEmpty) ...[
          ..._sections(columns, view.groupColumns, rows ?? view.items, 0),
          ..._totals(view.aggregates, columns),
        ],
      ],
    ),
  );
  return document.save();
}

/// The tables for [rows], split by each of [groups] in turn. Groups keep the
/// order in which the rows first reach them.
List<pw.Widget> _sections<TItem extends Object>(
  List<GridColumn<TItem, dynamic>> columns,
  List<GridColumn<TItem, dynamic>> groups,
  List<TItem> rows,
  int depth,
) {
  if (depth == groups.length) return [_table(columns, rows)];
  final column = groups[depth];
  final grouped = <dynamic, List<TItem>>{};
  for (final row in rows) {
    grouped.putIfAbsent(column.value(row), () => []).add(row);
  }
  return [
    for (final members in grouped.values) ...[
      pw.Padding(
        padding: pw.EdgeInsets.only(left: depth * 12, top: 8, bottom: 4),
        child: pw.Text(
          '${_name(column)}: ${column.getFormattedValue(members.first) ?? ''}',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
      ),
      ..._sections(columns, groups, members, depth + 1),
    ],
  ];
}

pw.Widget _table<TItem extends Object>(
  List<GridColumn<TItem, dynamic>> columns,
  List<TItem> rows,
) => pw.TableHelper.fromTextArray(
  headers: [for (final column in columns) _name(column)],
  data: [
    for (final row in rows)
      [for (final column in columns) column.getFormattedValue(row) ?? ''],
  ],
  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
  cellAlignments: {
    for (var i = 0; i < columns.length; i++)
      if (rows.any((row) => columns[i].value(row) is num))
        i: pw.Alignment.centerRight,
  },
);

List<pw.Widget> _totals<TItem extends Object>(
  List<AggregateResult> totals,
  List<GridColumn<TItem, dynamic>> columns,
) => [
  if (totals.isNotEmpty) pw.SizedBox(height: 8),
  for (final column in columns)
    for (final total in totals)
      if (total.fieldName == column.fieldName)
        pw.Text(
          '${_name(column)} ${total.aggregation.name}: '
          '${total.formatResult()}',
        ),
];

String _name<TItem extends Object>(GridColumn<TItem, dynamic> column) =>
    column.header.text ?? column.fieldName;
