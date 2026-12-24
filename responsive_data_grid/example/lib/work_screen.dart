import 'dart:math' as math;

import 'package:client_filtering/client_filtering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';
import 'package:responsive_data_grid_print/responsive_data_grid_print.dart';

class Task {
  final int id;
  String title;
  int hours;
  bool done;

  Task(this.id, this.title, this.hours, this.done);
}

/// Selection, editing, the context menu, clipboard copy and paste, a chart
/// drawn from the view, and printing, in both layout modes.
class WorkScreen extends StatefulWidget {
  const WorkScreen({super.key});

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  final _controller = ResponsiveDataGridController<Task>();
  final _tasks = [
    for (var i = 1; i <= 12; i++)
      Task(i, 'Task $i', (i * 5) % 9 + 1, i % 3 == 0),
  ];
  var _layout = GridLayoutMode.responsive;

  late final _columns = <GridColumn<Task, dynamic>>[
    IntColumn<Task>(
      fieldName: 'id',
      header: const ColumnHeader(text: 'Id', showOrderBy: true),
      value: (task) => task.id,
      // Left out on a phone.
      xsCols: 0,
      smallCols: 2,
    ),
    StringColumn<Task>(
      fieldName: 'title',
      header: const ColumnHeader(text: 'Title', showOrderBy: true),
      value: (task) => task.title,
      editable: true,
      // On a phone the sizes add up to more than 12, so fixed mode scrolls.
      xsCols: 8,
      smallCols: 5,
    ),
    IntColumn<Task>(
      fieldName: 'hours',
      header: const ColumnHeader(text: 'Hours', showOrderBy: true),
      value: (task) => task.hours,
      editable: true,
      aggregations: [
        const AggregateCriteria(
          fieldName: 'hours',
          aggregation: Aggregations.sum,
        ),
      ],
      xsCols: 6,
      smallCols: 3,
    ),
    BoolColumn<Task>(
      fieldName: 'done',
      header: const ColumnHeader(text: 'Done'),
      value: (task) => task.done,
      trueText: 'Yes',
      falseText: 'No',
      editable: true,
      // Left out on a phone, so the other headers have room.
      xsCols: 0,
      smallCols: 2,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _commit(Task task, String fieldName, dynamic value) {
    // A cleared editor or an empty pasted cell arrives as null or ''.
    switch (fieldName) {
      case 'title':
        if (value is! String || value.trim().isEmpty) return 'Enter a title';
        task.title = value;
      case 'hours':
        if (value is! int || value < 0 || value > 24) {
          return 'Enter 0 to 24 hours';
        }
        task.hours = value;
      case 'done':
        if (value is! bool) return 'Choose yes or no';
        task.done = value;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Select, edit and print')),
    body: Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          SegmentedButton<GridLayoutMode>(
            segments: const [
              ButtonSegment(
                value: GridLayoutMode.responsive,
                label: Text('Responsive'),
              ),
              ButtonSegment(value: GridLayoutMode.fixed, label: Text('Fixed')),
            ],
            selected: {_layout},
            onSelectionChanged: (modes) =>
                setState(() => _layout = modes.single),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ResponsiveDataGrid<Task>.clientSide(
              controller: _controller,
              items: _tasks,
              columns: _columns,
              layoutMode: _layout,
              pagingMode: PagingMode.pager,
              pageSize: 10,
              selectionMode: GridSelectionMode.multiple,
              editMode: GridEditMode.inCell,
              onCellCommit: _commit,
              allowContextMenu: true,
              allowAggregations: true,
              toolbar: GridToolbar(
                actions: GridPrintButton<Task>(
                  controller: _controller,
                  title: 'Tasks',
                ),
              ),
            ),
          ),
          SizedBox(
            height: 96,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _HoursChart(_controller.viewData),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A host's own chart, fed by the grid's view data.
class _HoursChart extends StatelessWidget {
  final GridViewData<Task>? view;

  const _HoursChart(this.view);

  @override
  Widget build(BuildContext context) {
    final rows = view?.items ?? const <Task>[];
    final selected = view?.selectedItems ?? const <Task>{};
    final colors = Theme.of(context).colorScheme;
    final tallest = rows.fold(1, (most, task) => math.max(most, task.hours));
    return Column(
      children: [
        Text('Hours on this page, ${selected.length} selected'),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final task in rows)
                Expanded(
                  child: FractionallySizedBox(
                    heightFactor: task.hours / tallest,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      color: selected.contains(task)
                          ? colors.tertiary
                          : colors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
