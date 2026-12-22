import 'package:example/work_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

void main() {
  for (final width in const [390.0, 1280.0]) {
    testWidgets('selects, charts and switches layout at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: WorkScreen()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Print'), findsOneWidget);
      expect(find.text('Hours on this page, 0 selected'), findsOneWidget);

      await tester.tap(find.text('Task 2'));
      await tester.pumpAndSettle();
      expect(find.text('Hours on this page, 1 selected'), findsOneWidget);

      await tester.tap(find.text('Fixed'));
      await tester.pumpAndSettle();
      final grid = tester.widget<ResponsiveDataGrid<Task>>(
        find.byType(ResponsiveDataGrid<Task>),
      );
      expect(grid.layoutMode, GridLayoutMode.fixed);
      expect(tester.takeException(), isNull);
    });
  }
}
