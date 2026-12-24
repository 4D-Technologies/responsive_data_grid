import 'package:client_filtering/client_filtering.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoThemeData;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

const _sheet = ValueKey('rdg-column-menu');
const _trigger = ValueKey('rdg-header-menu-name');

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  GridLayoutMode layoutMode = GridLayoutMode.fixed,
  double breakpoint = 576,
  bool grouped = false,
  bool filtered = false,
  TargetPlatform? themePlatform,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: themePlatform),
      home: Scaffold(
        body: ResponsiveDataGrid<String>.clientSide(
          items: const ['b', 'a'],
          layoutMode: layoutMode,
          menuSheetBreakpoint: breakpoint,
          allowGrouping: grouped,
          allowAggregations: grouped,
          initialLoadCriteria: grouped
              ? LoadCriteria(
                  groupBy: [
                    GroupCriteria(
                      fieldName: 'name',
                      aggregates: [],
                      direction: OrderDirections.ascending,
                    ),
                  ],
                )
              : null,
          groupPanel: GroupPanelDisplay.always,
          allowContextMenu: true,
          columns: [
            StringColumn(
              fieldName: 'name',
              header: ColumnHeader(
                text: 'Name',
                showOrderBy: true,
                showFilter: filtered,
              ),
              value: (item) => item,
              xsCols: 12,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(_trigger));
  await tester.pumpAndSettle();
}

void main() {
  for (final mode in GridLayoutMode.values) {
    testWidgets('${mode.name}: a phone opens the column menu as a sheet', (
      tester,
    ) async {
      await _pump(tester, width: 390, layoutMode: mode);
      await _openMenu(tester);

      final panel = tester.getRect(find.byKey(_sheet));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(panel.left, 0);
      expect(panel.width, 390);
      expect(panel.bottom, 792);
    });
  }

  for (final mode in GridLayoutMode.values) {
    testWidgets('${mode.name}: a wider screen anchors the column menu', (
      tester,
    ) async {
      await _pump(tester, width: 576, layoutMode: mode);
      await _openMenu(tester);

      expect(find.byKey(_sheet), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });
  }

  testWidgets('a breakpoint of 0 always anchors the menu', (tester) async {
    await _pump(tester, width: 390, breakpoint: 0);
    await _openMenu(tester);

    expect(find.byKey(_sheet), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('choosing an action closes the sheet and applies it', (
    tester,
  ) async {
    await _pump(tester, width: 390);
    expect(
      tester.getTopLeft(find.text('b')).dy,
      lessThan(tester.getTopLeft(find.text('a')).dy),
    );

    await _openMenu(tester);
    await tester.tap(find.text('Sort ascending'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(
      tester.getTopLeft(find.text('a')).dy,
      lessThan(tester.getTopLeft(find.text('b')).dy),
    );
  });

  for (final mode in GridLayoutMode.values) {
    testWidgets('${mode.name}: a filter applied from the sheet narrows rows', (
      tester,
    ) async {
      await _pump(tester, width: 390, layoutMode: mode, filtered: true);
      await _openMenu(tester);

      await tester.tap(find.byType(DropdownButtonFormField<Logic?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Logic.contains.toString()).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'a');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(LocalizedMessages.apply));
      await tester.tap(find.text(LocalizedMessages.apply));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('a'), findsOneWidget);
      expect(find.text('b'), findsNothing);
    });
  }

  testWidgets('the sheet stays above the keyboard', (tester) async {
    await _pump(tester, width: 390);
    await _openMenu(tester);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final panel = tester.getRect(find.byKey(_sheet));
    expect(panel.bottom, 492);
    expect(panel.top, greaterThanOrEqualTo(0));
    expect(tester.takeException(), isNull);
  });

  // An iPhone's home indicator needs less than its inset; Android's buttons
  // need all of it.
  for (final (platform, inset, gap) in [
    (TargetPlatform.iOS, 34.0, 12.0),
    (TargetPlatform.iOS, 0.0, 8.0),
    (TargetPlatform.android, 48.0, 48.0),
  ]) {
    testWidgets(
      '${platform.name}: a sheet over a $inset inset ends $gap from the bottom',
      (tester) async {
        tester.view.padding = FakeViewPadding(bottom: inset);
        await _pump(tester, width: 390);
        await _openMenu(tester);

        expect(tester.getRect(find.byKey(_sheet)).bottom, 800 - gap);
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  test('a Cupertino host gets Cupertino menu icons', () {
    final icons = ResponsiveDataGridTheme.fromCupertino(
      const CupertinoThemeData(),
    ).menu.icons;

    expect(icons.copy, CupertinoIcons.doc_on_doc);
    expect(const GridMenuIcons().copy, Icons.content_copy_rounded);
  });

  testWidgets('an iOS theme on Android still clears the navigation buttons', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await _pump(tester, width: 390, themePlatform: TargetPlatform.iOS);
    await _openMenu(tester);

    expect(tester.getRect(find.byKey(_sheet)).bottom, 752);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the context menu sheet has 8 above and below its rows', (
    tester,
  ) async {
    await _pump(tester, width: 390);
    await tester.longPress(find.text('a'));
    await tester.pumpAndSettle();

    final panel = tester.getRect(
      find.byKey(const ValueKey('rdg-context-menu')),
    );
    final rows = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.bySubtype<TextButton>(),
    );
    expect(tester.getRect(rows.first).top - panel.top, 8);
    expect(panel.bottom, 792);
  });

  testWidgets('a section title and a row share a left edge', (tester) async {
    await _pump(tester, width: 390);
    await _openMenu(tester);

    expect(tester.getRect(find.text('Sort')).left, 16);
    expect(tester.getRect(find.byIcon(Icons.arrow_upward).last).left, 16);
  });

  testWidgets('the group menu sheet lines up with the other menus', (
    tester,
  ) async {
    await _pump(tester, width: 390, grouped: true);
    await tester.tap(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w.runtimeType.toString().startsWith('GroupMenu'),
        ),
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tester.pumpAndSettle();

    const icons = GridMenuIcons();
    expect(tester.getRect(find.byIcon(icons.clear)).left, 16);
    expect(tester.getRect(find.byIcon(icons.remove)).left, 16);
    final apply = tester.getRect(find.bySubtype<FilledButton>());
    expect((apply.left, apply.right), (16, 374));
    expect(tester.getSize(find.byIcon(icons.apply)).width, icons.size);
    expect(tester.getRect(find.text('Aggregates')).left, 16);
  });

  testWidgets(
    'a wide screen anchors the group menu without an error',
    (tester) async {
      await _pump(tester, width: 1000, grouped: true);
      await tester.tap(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w.runtimeType.toString().startsWith('GroupMenu'),
          ),
          matching: find.byIcon(Icons.more_vert),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Remove Group'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  test('one menu icon can be replaced without losing the rest', () {
    final icons = const GridMenuIcons.cupertino().copyWith(pin: Icons.add);

    expect(icons.pin, Icons.add);
    expect(icons.copy, CupertinoIcons.doc_on_doc);
  });

  testWidgets('removing the grid closes its sheet', (tester) async {
    await _pump(tester, width: 390);
    await _openMenu(tester);

    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a keyboard taller than the screen does not throw', (
    tester,
  ) async {
    await _pump(tester, width: 390);
    await _openMenu(tester);

    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen that narrows swaps the anchored menu for a sheet', (
    tester,
  ) async {
    await _pump(tester, width: 600);
    await _openMenu(tester);
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();

    await _openMenu(tester);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(_sheet), findsOneWidget);
  });

  testWidgets('removing a group from its sheet closes the sheet', (
    tester,
  ) async {
    await _pump(tester, width: 560, grouped: true);
    await tester.tap(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w.runtimeType.toString().startsWith('GroupMenu'),
        ),
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    final heading = find.ancestor(
      of: find.text('Aggregates'),
      matching: find.byType(DecoratedBox),
    );
    expect(tester.getRect(heading.first).width, greaterThan(500));

    await tester.tap(find.text('Remove Group'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Remove Group'), findsNothing);
  });
}
