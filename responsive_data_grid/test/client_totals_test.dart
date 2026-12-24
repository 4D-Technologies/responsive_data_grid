import 'dart:async';

import 'package:client_filtering/client_filtering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';

class _Task {
  _Task(this.name, this.team, this.hours);

  final String name;
  String team;
  int hours;
  int? bonus;

  @override
  String toString() => name;
}

void main() {
  late List<_Task> tasks;
  late ResponsiveDataGridController<_Task> controller;

  setUp(() {
    tasks = [
      _Task('one', 'red', 1),
      _Task('two', 'red', 2),
      _Task('three', 'blue', 3),
    ];
    controller = ResponsiveDataGridController<_Task>();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool grouped = false,
    OrderDirections sort = OrderDirections.notSet,
    String? refuse,
    String? refuseField,
    Completer<String?>? save,
    int pageSize = 50,
    PagingMode paging = PagingMode.pager,
    bool bonus = false,
  }) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResponsiveDataGrid<_Task>.clientSide(
            controller: controller,
            items: tasks,
            pagingMode: paging,
            pageSize: pageSize,
            allowAggregations: true,
            editMode: GridEditMode.inCell,
            selectionMode: GridSelectionMode.single,
            initialLoadCriteria: grouped
                ? LoadCriteria(
                    groupBy: const [
                      GroupCriteria(fieldName: 'team', aggregates: []),
                    ],
                  )
                : null,
            onCellCommit: (task, field, value) {
              if (refuse != null || field == refuseField) return refuse ?? 'no';
              if (field == 'team') task.team = value as String;
              if (field == 'hours') task.hours = value as int;
              if (field == 'bonus') task.bonus = value as int?;
              return save?.future;
            },
            columns: [
              StringColumn<_Task>(
                fieldName: 'name',
                value: (task) => task.name,
                xsCols: 4,
              ),
              StringColumn<_Task>(
                fieldName: 'team',
                value: (task) => task.team,
                editable: true,
                xsCols: 4,
              ),
              IntColumn<_Task>(
                fieldName: 'hours',
                value: (task) => task.hours,
                editable: true,
                sortDirection: sort,
                aggregations: const [
                  AggregateCriteria(
                    fieldName: 'hours',
                    aggregation: Aggregations.sum,
                  ),
                ],
                xsCols: 4,
              ),
              if (bonus)
                IntColumn<_Task>(
                  fieldName: 'bonus',
                  value: (task) => task.bonus,
                  editable: true,
                  aggregations: const [
                    AggregateCriteria(
                      fieldName: 'bonus',
                      aggregation: Aggregations.average,
                    ),
                  ],
                  xsCols: 4,
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> edit(
    WidgetTester tester,
    _Task task,
    String field,
    String text,
  ) async {
    controller.startEdit(task, fieldName: field);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> paste(WidgetTester tester, String text, String cell) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': text}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.tap(find.byKey(ValueKey('rdg-cell-$cell')));
    await tester.pumpAndSettle();
    // A click on an editable cell starts an edit, which would take the paste.
    controller.cancelEdit();
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  dynamic sum() => controller.viewData!.aggregates.single.result;

  testWidgets('an accepted edit computes the total again', (tester) async {
    await pump(tester);
    expect(sum(), 6);

    await edit(tester, tasks[0], 'hours', '50');

    expect(sum(), 55);
    expect(find.text('Sum: 55'), findsOneWidget);
  });

  testWidgets('a refused edit leaves the total', (tester) async {
    await pump(tester, refuse: 'no');

    await edit(tester, tasks[0], 'hours', '50');

    expect(sum(), 6);
  });

  testWidgets('an edit leaves the rows where they are', (tester) async {
    await pump(tester, sort: OrderDirections.ascending);

    await edit(tester, tasks[0], 'hours', '50');

    expect(controller.viewData!.items.map((t) => t.name), [
      'one',
      'two',
      'three',
    ]);
    expect(sum(), 55);
  });

  testWidgets('a paste computes the total again', (tester) async {
    await pump(tester);

    await paste(tester, '10\n20', 'hours-one');

    expect([tasks[0].hours, tasks[1].hours], [10, 20]);
    expect(sum(), 33);
  });

  testWidgets('a row edited into a new group moves to it', (tester) async {
    await pump(tester, grouped: true);

    await edit(tester, tasks[0], 'team', 'green');

    expect(find.text('one'), findsOneWidget);
    expect(find.textContaining('green'), findsWidgets);
    expect(
      controller.viewData!.items.map((t) => t.name),
      containsAll(['one', 'two', 'three']),
    );
  });

  testWidgets('emptying the last page of groups goes back a page', (
    tester,
  ) async {
    await pump(tester, grouped: true, pageSize: 1);
    final grid = tester.state<ResponsiveDataGridState<_Task>>(
      find.byType(ResponsiveDataGrid<_Task>),
    );
    await grid.setPage(2);
    await tester.pumpAndSettle();

    await edit(tester, tasks[0], 'team', 'blue');
    await edit(tester, tasks[1], 'team', 'blue');

    expect(grid.pageNumber, 1);
    expect(find.text('one'), findsOneWidget);
  });

  testWidgets('a grouped scroll list shows the new group and pastes into it', (
    tester,
  ) async {
    await pump(tester, grouped: true, paging: PagingMode.infiniteScroll);

    await edit(tester, tasks[0], 'team', 'green');

    expect(find.textContaining('green'), findsWidgets);
    expect(find.text('one'), findsOneWidget);

    await paste(tester, '10', 'hours-three');

    expect([for (final task in tasks) task.hours], [1, 2, 10]);
    expect(sum(), 13);
  });

  testWidgets('a paste stopped partway keeps its error when a page empties', (
    tester,
  ) async {
    await pump(tester, grouped: true, pageSize: 1, refuseField: 'hours');
    final grid = tester.state<ResponsiveDataGridState<_Task>>(
      find.byType(ResponsiveDataGrid<_Task>),
    );
    // The red group is the second page. Move one of its two rows away.
    await grid.setPage(2);
    await tester.pumpAndSettle();
    await edit(tester, tasks[0], 'team', 'blue');

    await paste(tester, 'blue\t99', 'team-two');

    expect(grid.pageNumber, 1);
    expect(find.byKey(const ValueKey('rdg-paste-error')), findsOneWidget);
  });

  testWidgets('a save accepted after a cancel still counts', (tester) async {
    final save = Completer<String?>();
    await pump(tester, save: save);
    controller.startEdit(tasks[0], fieldName: 'hours');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '50');
    final committed = controller.commitEdit();
    await tester.pump();

    controller.cancelEdit();
    save.complete(null);
    await committed;
    await tester.pumpAndSettle();

    expect(sum(), 55);
  });

  testWidgets('clearing the last averaged value closes the editor', (
    tester,
  ) async {
    tasks[0].bonus = 4;
    await pump(tester, bonus: true);

    await edit(tester, tasks[0], 'bonus', '');

    expect(tasks[0].bonus, isNull);
    expect(controller.isEditing, isFalse);
    expect(
      controller.viewData!.aggregates
          .singleWhere((a) => a.fieldName == 'bonus')
          .result,
      isNull,
    );
  });
}
