import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

// Twelve columns of 200px: more than the overscan past a phone's width.
Widget _grid({
  bool sticky = false,
  bool frozen = false,
  GridLayoutMode mode = GridLayoutMode.fixed,
  TextDirection direction = TextDirection.ltr,
}) => MaterialApp(
  home: Scaffold(
    body: Directionality(
      textDirection: direction,
      child: ResponsiveDataGrid<int>.clientSide(
        items: const [1],
        layoutMode: mode,
        allowGrouping: frozen,
        initialLoadCriteria: frozen
            ? LoadCriteria(
                groupBy: [GroupCriteria(fieldName: 'c2', aggregates: const [])],
              )
            : null,
        columns: [
          for (var i = 0; i < 12; i++)
            StringColumn<int>(
              fieldName: 'c$i',
              width: 200,
              // One segment each, so the scroll ends at the last column.
              xsCols: 1,
              sticky: sticky && i == 1,
              frozen: frozen && i == 0,
              header: ColumnHeader(text: 'H$i'),
              value: (row) => 'R${row}C$i',
            ),
        ],
      ),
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

  for (final direction in TextDirection.values) {
    testWidgets(
      'frozen columns and group titles follow a wider window, $direction',
      (tester) async {
        addTearDown(tester.view.reset);
        await _resize(tester, 400);
        await tester.pumpWidget(_grid(frozen: true, direction: direction));
        await tester.pumpAndSettle();
        final scroll = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .firstWhere(
              (s) => axisDirectionToAxis(s.axisDirection) == Axis.horizontal,
            )
            .position;
        scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pumpAndSettle();

        await _resize(tester, 1600);
        final frozen = tester.getRect(find.text('R1C0').last);
        final group = tester.getRect(find.textContaining('R1C2').first);

        // A grid built at this width puts them in the same places.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_grid(frozen: true, direction: direction));
        await tester.pumpAndSettle();
        final fresh = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .firstWhere(
              (s) => axisDirectionToAxis(s.axisDirection) == Axis.horizontal,
            )
            .position;
        fresh.jumpTo(fresh.maxScrollExtent);
        await tester.pumpAndSettle();

        expect(tester.getRect(find.text('R1C0').last), frozen);
        expect(tester.getRect(find.textContaining('R1C2').first), group);
      },
    );
  }

  testWidgets('a responsive grid still fits after it is resized', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await _resize(tester, 400);
    await tester.pumpWidget(_grid(mode: GridLayoutMode.responsive));
    await tester.pumpAndSettle();

    for (final width in [1300.0, 400.0]) {
      await _resize(tester, width);

      final scroll = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .firstWhere(
            (s) => axisDirectionToAxis(s.axisDirection) == Axis.horizontal,
          )
          .position;
      expect(scroll.maxScrollExtent, 0);
      for (var i = 0; i < 12; i++) {
        expect(
          tester.getTopLeft(find.text('R1C$i')).dx,
          tester.getTopLeft(find.text('H$i')).dx,
        );
      }
    }
  });
}
