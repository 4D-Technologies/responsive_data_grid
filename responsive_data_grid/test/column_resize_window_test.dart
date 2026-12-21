import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

// Twelve columns of 200px: more than the overscan past a phone's width.
Widget _grid({bool sticky = false}) => MaterialApp(
  home: Scaffold(
    body: ResponsiveDataGrid<int>.clientSide(
      items: const [1],
      columns: [
        for (var i = 0; i < 12; i++)
          StringColumn<int>(
            fieldName: 'c$i',
            width: 200,
            sticky: sticky && i == 1,
            header: ColumnHeader(text: 'H$i'),
            value: (row) => 'R${row}C$i',
          ),
      ],
    ),
  ),
);

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 600);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.devicePixelRatio = 1;
  });

  testWidgets('widening the window fills the columns it uncovers', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await _resize(tester, 400);
    await tester.pumpWidget(_grid());
    await tester.pumpAndSettle();
    expect(find.text('R1C5'), findsNothing);

    await _resize(tester, 1300);

    for (var i = 0; i < 6; i++) {
      expect(find.text('R1C$i'), findsOneWidget);
    }
  });

  testWidgets('a sticky column returns to its place once it fits', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    // Column 1 (200 to 400px) straddles the edge, so it sticks to it.
    await _resize(tester, 300);
    await tester.pumpWidget(_grid(sticky: true));
    await tester.pumpAndSettle();

    await _resize(tester, 1300);

    // The hidden in-row copy and the sticky one now coincide.
    expect(
      tester.getTopLeft(find.text('H1').last),
      tester.getTopLeft(find.text('H1').first),
    );
  });
}
