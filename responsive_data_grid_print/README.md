# responsive_data_grid_print

Prints the current view of a [responsive_data_grid](https://pub.dev/packages/responsive_data_grid). It is a separate package so apps that never print take no printing plugin.

## Use

Give the grid a controller and put the button in its toolbar:

```dart
final controller = ResponsiveDataGridController<Sale>();

ResponsiveDataGrid<Sale>.clientSide(
  controller: controller,
  items: sales,
  columns: columns,
  toolbar: GridToolbar(
    actions: GridPrintButton<Sale>(controller: controller, title: 'Sales'),
  ),
)
```

The button is off while the grid has no rows, and speaks English and Spanish through `GridLocalizations`. Keep the controller in a `State` and dispose it.

From your own menu or shortcut, call `printGrid(controller)`. `buildGridPdf(controller.viewData!)` returns the PDF bytes to save or send yourself.

## What is printed

- Nothing while the grid is loading or has no rows; `printGrid` returns false.
- The rows on screen: the current page, or every page loaded so far with infinite scroll. The grid's sort, filters and page size apply. Rows in collapsed groups are printed.
- To print more, pass `rows`: `printGrid(controller, rows: allMatchingSales)`.
- The columns not hidden, in grid order, whatever the screen width. Widget and command columns are left out, and so are `copyable: false` columns, so masked values do not reach paper.
- Cells as each column formats them, cut off after 20 lines, and group headings after two. `customFieldWidget` is not drawn.
- A heading for each group, except groups of a column that is left out. Per-group totals are not printed.
- The footer totals at the end, unless you pass `rows`: they are the totals of the grid's rows.
- More than eight columns print in landscape with smaller text.

## Platforms

| Platform | What happens |
| --- | --- |
| iOS, Android | The system print dialog (AirPrint or the Android print service) |
| macOS, Windows, Linux, web | The system or browser print dialog |
| Where the platform cannot print | The share sheet, with the PDF |

A macOS app needs the `com.apple.security.print` entitlement. See the [printing](https://pub.dev/packages/printing) package for each platform's setup.

## Fonts

The default PDF fonts cover Latin-1 only. For other scripts or symbols, pass `theme` with your own fonts:

```dart
GridPrintButton<Sale>(
  controller: controller,
  theme: pw.ThemeData.withFont(base: pw.Font.ttf(await rootBundle.load('assets/NotoSans.ttf'))),
)
```

The table is laid out left to right.
