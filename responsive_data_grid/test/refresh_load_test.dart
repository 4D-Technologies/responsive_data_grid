import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

void main() {
  for (final paging in [PagingMode.infiniteScroll, PagingMode.pager]) {
    testWidgets('refresh loads page 1 once in $paging', (tester) async {
      final pending = <Completer<ListResponse<String>>>[];
      var held = false;
      ListResponse<String> page() => ListResponse<String>(
        totalCount: 1,
        items: ['a'],
        aggregates: const [],
        groups: const [],
      );
      final controller = ResponsiveDataGridController<String>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ResponsiveDataGrid<String>.serverSide(
              loadData: (criteria) {
                if (!held) return Future.value(page());
                pending.add(Completer());
                return pending.last.future;
              },
              columns: [
                StringColumn<String>(
                  fieldName: 'name',
                  header: ColumnHeader(text: 'Name'),
                  value: (s) => s,
                ),
              ],
              controller: controller,
              pagingMode: paging,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> frames() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      held = true;
      final refresh = controller.refresh();
      await frames();
      expect(pending, hasLength(1));
      expect(controller.isLoading, isTrue);

      pending.single.complete(page());
      await frames();
      await refresh;
      expect(pending, hasLength(1));
      expect(controller.isLoading, isFalse);
      expect(find.text('a'), findsOneWidget);
    });
  }
}
