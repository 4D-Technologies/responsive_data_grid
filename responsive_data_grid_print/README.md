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

## License

This software is **source-available** under the
[Objective Holdings Source-Available License 1.0](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) (`LicenseRef-Objective-Holdings-SAL-1.0`). It is not open
source.

- **Free to use** as a dependency of your own product or service, for individuals and for organizations whose group
  (the organization plus every company it controls, is controlled by, or shares control with), in its last completed
  fiscal year, had gross revenue of US$30 million or less **and** raised US$30 million or less in equity or debt
  financing.
- **Commercial license required** if either figure is above US$30 million. You have 90 days after the end of the fiscal
  year in which you crossed it. Contact `licensing@git.objective.holdings`.
- **No forks, ports or competing libraries**, for anyone, except a temporary fork used only to send us a pull request.
- **Contributions welcome** under our [Contributor License Agreement](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CLA.md). See [CONTRIBUTING.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/CONTRIBUTING.md).

This summary is not the license. [LICENSE.md](https://github.com/Objective-Holdings-Inc/responsive_data_grid/blob/main/LICENSE.md) is the binding text.

Versions published before 2026-12-29 (up to commit
`0b9def16efaa8eac03c9495c75c875f730a53771`) were released under the Apache License 2.0 and remain under it, for those versions
only.
