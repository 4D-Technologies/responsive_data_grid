import 'package:example/work_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

Future<ResponsiveDataGrid<Task>> pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: WorkScreen()));
  await tester.pumpAndSettle();
  return tester.widget<ResponsiveDataGrid<Task>>(
    find.byType(ResponsiveDataGrid<Task>),
  );
}

Future<void> edit(
  WidgetTester tester,
  ResponsiveDataGrid<Task> grid,
  String field,
  String text,
) async {
  grid.controller!.startEdit(grid.items!.first, fieldName: field);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

/// The scrollables that have somewhere to go sideways.
Iterable<ScrollableState> sideways(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .where(
      (s) =>
          s.position.axis == Axis.horizontal && s.position.maxScrollExtent > 0,
    );

void main() {
  for (final width in const [390.0, 1280.0]) {
    testWidgets('selects, charts and lays out both modes at $width', (
      tester,
    ) async {
      final grid = await pump(tester, width);
      expect(find.byTooltip('Print'), findsOneWidget);
      expect(find.text('Hours on this page, 0 selected'), findsOneWidget);

      await tester.tap(find.text('Task 2'));
      await tester.pumpAndSettle();
      expect(find.text('Hours on this page, 1 selected'), findsOneWidget);

      // One line of headers, all on screen while the columns scale.
      expect(
        tester.getCenter(find.text('Hours')).dy,
        tester.getCenter(find.text('Title')).dy,
      );
      expect(tester.getRect(find.text('Hours')).right, lessThan(width));
      expect(sideways(tester), isEmpty);
      expect(find.text('Id'), width < 576 ? findsNothing : findsOneWidget);

      await tester.tap(find.text('Fixed'));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('Hours')).dy,
        tester.getCenter(find.text('Title')).dy,
      );
      // Only the phone's columns are wider than the screen.
      expect(sideways(tester), width < 576 ? isNotEmpty : isEmpty);
      expect(grid.items, hasLength(12));
      expect(tester.takeException(), isNull);
    });

    testWidgets('validates edits and totals them at $width', (tester) async {
      final grid = await pump(tester, width);
      final task = grid.items!.first;

      await edit(tester, grid, 'hours', '20');
      expect(task.hours, 20);
      expect(find.text('Sum: 74'), findsOneWidget);

      for (final bad in ['-3', '', '25']) {
        await edit(tester, grid, 'hours', bad);
        expect(find.text('Enter 0 to 24 hours'), findsOneWidget);
        grid.controller!.cancelEdit();
        await tester.pumpAndSettle();
      }
      expect(task.hours, 20);

      await edit(tester, grid, 'title', ' ');
      expect(find.text('Enter a title'), findsOneWidget);
      grid.controller!.cancelEdit();
      await tester.pumpAndSettle();

      await edit(tester, grid, 'title', 'Ship it');
      expect(task.title, 'Ship it');
      expect(tester.takeException(), isNull);
    });
  }
}
