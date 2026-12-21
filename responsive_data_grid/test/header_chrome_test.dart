import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Person {
  final String name;
  final int age;

  const _Person(this.name, this.age);
}

ResponsiveDataGrid<_Person> _actionGrid() {
  return ResponsiveDataGrid<_Person>.clientSide(
    items: const [_Person('Ada', 36), _Person('Alan', 42)],
    pageSize: 10,
    pagingMode: PagingMode.pager,
    height: 500,
    allowAggregations: true,
    columns: [
      StringColumn<_Person>(
        fieldName: 'name',
        header: const ColumnHeader(
          text: 'Name',
          showFilter: true,
          showOrderBy: true,
        ),
        value: (row) => row.name,
        xsCols: 6,
      ),
      IntColumn<_Person>(
        fieldName: 'age',
        header: const ColumnHeader(
          text: 'Age',
          showFilter: true,
          showOrderBy: true,
        ),
        value: (row) => row.age,
        xsCols: 6,
      ),
    ],
  );
}

Future<void> _pumpMaterial(
  WidgetTester tester, {
  required ThemeData theme,
  required Widget grid,
  double width = 900,
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SizedBox(width: width, height: 600, child: grid),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpCupertino(
  WidgetTester tester, {
  required Brightness brightness,
  required Widget grid,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    cupertino.CupertinoApp(
      theme: cupertino.CupertinoThemeData(brightness: brightness),
      home: cupertino.CupertinoPageScaffold(
        child: SizedBox(width: 900, height: 600, child: grid),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets(
    'sort/menu stay inside the column and do not collide with the next label',
    (tester) async {
      final theme = ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      );
      await _pumpMaterial(tester, theme: theme, grid: _actionGrid());
      expect(tester.takeException(), isNull);

      final menu = tester.getRect(
        find.byKey(const ValueKey('rdg-header-menu-name')),
      );
      final age = tester.getRect(find.text('Age').first);
      expect(
        age.left,
        greaterThan(menu.right + 4),
        reason:
            'Age label should sit past the Name menu with divider padding, '
            'got menu.right=${menu.right} age.left=${age.left}',
      );

      final nameSort = tester.getRect(
        find.byKey(const ValueKey('rdg-header-sort-name')),
      );
      expect(
        nameSort.left,
        greaterThan(tester.getRect(find.text('Name').first).left),
      );
      expect(menu.left, greaterThan(nameSort.right - 1));
    },
  );

  testWidgets('showMenu false drops the menu and gives the title its width', (
    tester,
  ) async {
    Future<void> pump({required bool showMenu, bool showOrderBy = false}) =>
        _pumpMaterial(
          tester,
          theme: ThemeData(),
          grid: ResponsiveDataGrid<_Person>.clientSide(
            key: GlobalKey<ResponsiveDataGridState<_Person>>(),
            items: const [_Person('Ada', 36)],
            pageSize: 10,
            pagingMode: PagingMode.pager,
            height: 500,
            columns: [
              StringColumn<_Person>(
                fieldName: 'name',
                header: ColumnHeader(
                  text: 'Name',
                  showMenu: showMenu,
                  showOrderBy: showOrderBy,
                ),
                value: (row) => row.name,
                width: 90,
              ),
              WidgetColumn<_Person>(
                fieldName: 'badge',
                header: WidgetColumnHeader(text: 'Badge', showMenu: showMenu),
                widget: (row) => const SizedBox(),
                width: 90,
              ),
              CommandColumn<_Person>(
                fieldName: 'edit',
                header: CommandColumnHeader(text: 'Edit', showMenu: showMenu),
                builder: (context, row) => const SizedBox(),
                width: 90,
              ),
            ],
          ),
        );
    bool truncated() => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const ValueKey('rdg-header-cell-name')),
            matching: find.text('Name', findRichText: true),
          ),
        )
        .didExceedMaxLines;
    final menu = find.byKey(const ValueKey('rdg-header-menu-name'));
    final badgeMenu = find.byKey(const ValueKey('rdg-header-menu-badge'));
    final editMenu = find.byKey(const ValueKey('rdg-header-menu-edit'));

    await pump(showMenu: true);
    expect(menu, findsOneWidget);
    expect(badgeMenu, findsOneWidget);
    expect(editMenu, findsOneWidget);
    expect(truncated(), isTrue);

    await pump(showMenu: false);
    expect(menu, findsNothing);
    expect(badgeMenu, findsNothing);
    expect(editMenu, findsNothing);
    expect(truncated(), isFalse);

    await pump(showMenu: false, showOrderBy: true);
    expect(menu, findsNothing);
    expect(find.byKey(const ValueKey('rdg-header-sort-name')), findsOneWidget);
  });

  testWidgets('auto-size reserves no menu width when showMenu is false', (
    tester,
  ) async {
    Future<double> width({required bool showMenu}) async {
      final column = StringColumn<_Person>(
        fieldName: 'name',
        header: ColumnHeader(text: 'Name', showMenu: showMenu),
        value: (row) => row.name,
        autoSize: true,
      );
      await _pumpMaterial(
        tester,
        theme: ThemeData(),
        grid: ResponsiveDataGrid<_Person>.clientSide(
          key: GlobalKey<ResponsiveDataGridState<_Person>>(),
          items: const [_Person('Ada', 36)],
          pageSize: 10,
          pagingMode: PagingMode.pager,
          height: 500,
          columns: [column],
        ),
      );
      await tester.pumpAndSettle();
      return column.width!;
    }

    final withMenu = await width(showMenu: true);
    final withoutMenu = await width(showMenu: false);
    final extent = ResponsiveDataGridTheme.fromTheme(
      ThemeData(),
    ).header.actionExtent;
    expect(withMenu - withoutMenu, extent);
  });

  testWidgets('header divider color is overridable', (tester) async {
    const divider = Color(0xFF123456);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    );
    await _pumpMaterial(
      tester,
      theme: base.copyWith(
        extensions: <ThemeExtension<dynamic>>[
          ResponsiveDataGridTheme.fromTheme(base).copyWith(
            header: ResponsiveDataGridTheme.fromTheme(
              base,
            ).header.copyWith(dividerColor: divider, dividerWidth: 2),
          ),
        ],
      ),
      grid: _actionGrid(),
    );

    final cell = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('rdg-header-cell-name')),
    );
    final border = (cell.decoration as BoxDecoration).border! as Border;
    expect(border.right.color, divider);
    expect(border.right.width, 2);
  });

  testWidgets('column header padding override is used', (tester) async {
    const padding = EdgeInsets.fromLTRB(20, 12, 16, 12);
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    );
    await _pumpMaterial(
      tester,
      theme: theme,
      grid: ResponsiveDataGrid<_Person>.clientSide(
        items: const [_Person('Ada', 36)],
        pageSize: 10,
        pagingMode: PagingMode.pager,
        height: 500,
        columns: [
          StringColumn<_Person>(
            fieldName: 'name',
            header: const ColumnHeader(text: 'Name', padding: padding),
            value: (row) => row.name,
            xsCols: 12,
          ),
        ],
      ),
    );

    final pad = tester.widget<Padding>(
      find
          .descendant(
            of: find.byKey(const ValueKey('rdg-header-cell-name')),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(pad.padding, padding);
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('grid renders in Cupertino $brightness with contrast', (
      tester,
    ) async {
      await _pumpCupertino(tester, brightness: brightness, grid: _actionGrid());
      expect(tester.takeException(), isNull);
      expect(find.text('Name'), findsWidgets);
      expect(find.text('Age'), findsWidgets);

      final headerElement = tester.element(
        find.byType(ResponsiveDataGridHeaderRowWidget<_Person>),
      );
      final gridTheme = ResponsiveDataGridTheme.of(headerElement);
      expect(
        gridContrastRatio(
          gridTheme.header.background,
          gridTheme.header.foreground,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        gridContrastRatio(
          gridTheme.pager.background,
          gridTheme.pager.foreground,
        ),
        greaterThanOrEqualTo(4.5),
      );

      final headerText = tester.widget<Text>(
        find
            .descendant(
              of: find.byType(ResponsiveDataGridHeaderRowWidget<_Person>),
              matching: find.text('Name'),
            )
            .first,
      );
      expect(headerText.style?.color, gridTheme.header.foreground);
    });
  }

  for (final mode in GridLayoutMode.values) {
    for (final width in const [390.0, 1280.0]) {
      testWidgets(
        'header titles are centred unless aligned, ${mode.name} at $width',
        (tester) async {
          ColumnHeader header(String text, [AlignmentGeometry? alignment]) {
            const base = ColumnHeader(showOrderBy: true);
            return base.copyWith(
              text: () => text,
              alignment: alignment == null ? null : () => alignment,
            );
          }

          final columns = <String, AlignmentGeometry?>{
            'Mid': null,
            'Low': AlignmentDirectional.centerStart,
            'Top': AlignmentDirectional.centerEnd,
          };
          await _pumpMaterial(
            tester,
            theme: ThemeData(),
            width: width,
            grid: ResponsiveDataGrid<_Person>.clientSide(
              items: const [_Person('Ada', 36)],
              pageSize: 10,
              pagingMode: PagingMode.pager,
              layoutMode: mode,
              height: 500,
              columns: [
                for (final entry in columns.entries)
                  StringColumn<_Person>(
                    fieldName: entry.key,
                    header: header(entry.key, entry.value),
                    value: (row) => row.name,
                    xsCols: 4,
                  ),
              ],
            ),
          );

          // The space a title has is what the sort and menu buttons leave.
          Rect area(String text) => tester.getRect(
            find
                .ancestor(of: find.text(text), matching: find.byType(Align))
                .first,
          );
          Rect title(String text) => tester.getRect(find.text(text));
          Rect sort(String text) =>
              tester.getRect(find.byKey(ValueKey('rdg-header-sort-$text')));

          expect(
            title('Mid').center.dx,
            moreOrLessEquals(area('Mid').center.dx),
          );
          expect(title('Low').left, moreOrLessEquals(area('Low').left));
          expect(title('Top').right, moreOrLessEquals(area('Top').right));
          expect(area('Top').right, lessThanOrEqualTo(sort('Top').left));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('title uses overridable title colors', (tester) async {
    const titleBg = Color(0xFF112233);
    const titleFg = Color(0xFFEEEEEE);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    );
    await _pumpMaterial(
      tester,
      theme: base.copyWith(
        extensions: <ThemeExtension<dynamic>>[
          ResponsiveDataGridTheme.fromTheme(base).copyWith(
            title: ResponsiveDataGridTheme.fromTheme(
              base,
            ).title.copyWith(background: titleBg, foreground: titleFg),
          ),
        ],
      ),
      grid: ResponsiveDataGrid<_Person>.clientSide(
        title: const TitleDefinition(title: 'People'),
        items: const [_Person('Ada', 36)],
        pageSize: 10,
        pagingMode: PagingMode.pager,
        height: 500,
        columns: [
          StringColumn<_Person>(
            fieldName: 'name',
            header: const ColumnHeader(text: 'Name'),
            value: (row) => row.name,
            xsCols: 12,
          ),
        ],
      ),
    );

    final box = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(TitleRowWidget),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(box.color, titleBg);
    final title = tester.widget<Text>(find.text('People'));
    expect(title.style?.color, titleFg);
  });
}
