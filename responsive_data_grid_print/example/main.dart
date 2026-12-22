import 'package:material_ui/material_ui.dart';
import 'package:responsive_data_grid/responsive_data_grid.dart';
import 'package:responsive_data_grid_print/responsive_data_grid_print.dart';

void main() => runApp(const MaterialApp(home: PrintExample()));

typedef Sale = ({String region, int total});

class PrintExample extends StatefulWidget {
  const PrintExample({super.key});

  @override
  State<PrintExample> createState() => _PrintExampleState();
}

class _PrintExampleState extends State<PrintExample> {
  final _controller = ResponsiveDataGridController<Sale>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ResponsiveDataGrid<Sale>.clientSide(
      controller: _controller,
      items: const [(region: 'North', total: 10), (region: 'South', total: 20)],
      toolbar: GridToolbar(
        actions: GridPrintButton<Sale>(controller: _controller, title: 'Sales'),
      ),
      columns: [
        StringColumn<Sale>(
          fieldName: 'region',
          header: const ColumnHeader(text: 'Region'),
          value: (sale) => sale.region,
          xsCols: 6,
        ),
        IntColumn<Sale>(
          fieldName: 'total',
          header: const ColumnHeader(text: 'Total'),
          value: (sale) => sale.total,
          xsCols: 6,
        ),
      ],
    ),
  );
}
