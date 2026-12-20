import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

void main() {
  late StateSetter rebuild;
  late List<int> rows;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    rows = List.generate(60, (i) => i);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return ResponsiveDataGrid<int>.clientSide(
                // A new list on every build, as view model getters return.
                items: List.of(rows),
                height: 800,
                pageSize: 50,
                pagingMode: PagingMode.pager,
                columns: [
                  WidgetColumn(
                    fieldName: 'row',
                    header: WidgetColumnHeader(text: 'Row'),
                    widget: (row) => SizedBox(
                      height: 48,
                      child: TextFormField(key: ValueKey('field-$row')),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rdg-pager-page-2')));
    await tester.pumpAndSettle();
  }

  testWidgets('a new list with the same rows keeps the page and the typing', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(find.byKey(const ValueKey('field-50')), 'typed');

    rebuild(() {});
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('field-0')), findsNothing);
    expect(find.text('typed'), findsOneWidget);
  });

  testWidgets('changed rows still reload from page 1', (tester) async {
    await pump(tester);

    rebuild(() => rows = [100, ...rows]);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('field-100')), findsOneWidget);
    expect(find.byKey(const ValueKey('field-59')), findsNothing);
  });
}
