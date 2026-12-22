part of '../responsive_data_grid.dart';

/// Locale-aware copy for grid chrome. Hosts register [delegate] on
/// `MaterialApp` / `CupertinoApp`. Widgets fall back to [en] when no
/// delegate is present.
class GridLocalizations {
  final String languageCode;
  final String apply;
  final String cancel;
  final String clear;
  final String ok;
  final String any;
  final String value;
  final String state;
  final String doesNotInclude;
  final String noEntry;
  final String retry;
  final String refresh;
  final String search;
  final String columns;
  final String density;
  final String export;
  final String loadFailed;
  final String noRecords;
  final String groupBy;
  final String groupPanelHint;
  final String addGrouping;
  final String ungroup;
  final String groupColumn;
  final String aggregates;
  final String filter;
  final String filterFrom;
  final String filterTo;
  final String sort;
  final String columnMenu;
  final String showGroupPanel;
  final String hideGroupPanel;
  final String expandGroup;
  final String collapseGroup;
  final String sortGroup;
  final String clearAll;
  final String removeGroup;
  final String minutes;
  final String sortAscending;
  final String sortDescending;
  final String clearSort;
  final String pinLeft;
  final String unpin;
  final String hideColumn;
  final String autosizeColumn;
  final String resizeGrid;
  final String expandRow;
  final String collapseRow;
  final String reorderRow;
  final String selectAllRows;
  final String selectRow;
  final String save;
  final String edit;
  final String editFailed;
  final String copyCell;
  final String copyRow;
  final String copySelection;
  final String copyColumnValues;
  final String paste;
  final String close;
  final String print;
  final String clipboardUnavailable;
  final String contextMenu;
  final String invalidInteger;
  final String invalidNumber;
  final String invalidDate;
  final String invalidTime;
  final String invalidDuration;
  final String invalidValue;
  final String firstPage;
  final String previousPage;
  final String nextPage;
  final String lastPage;
  final String pageSize;
  final String applicationError;
  final String dataGrid;
  final String Function(String column) filterTitle;
  final String Function({
    required int start,
    required int end,
    required int total,
  })
  pagerRange;
  final String Function(int page) pageLabel;

  const GridLocalizations({
    required this.languageCode,
    required this.apply,
    required this.cancel,
    required this.clear,
    required this.ok,
    required this.any,
    required this.value,
    required this.state,
    required this.doesNotInclude,
    required this.noEntry,
    required this.retry,
    required this.refresh,
    required this.search,
    required this.columns,
    required this.density,
    required this.export,
    required this.loadFailed,
    required this.noRecords,
    required this.groupBy,
    required this.groupPanelHint,
    required this.addGrouping,
    required this.ungroup,
    required this.groupColumn,
    required this.aggregates,
    required this.filter,
    this.filterFrom = 'From',
    this.filterTo = 'To',
    required this.sort,
    required this.columnMenu,
    required this.showGroupPanel,
    required this.hideGroupPanel,
    required this.expandGroup,
    required this.collapseGroup,
    required this.sortGroup,
    required this.clearAll,
    required this.removeGroup,
    required this.minutes,
    required this.sortAscending,
    required this.sortDescending,
    required this.clearSort,
    required this.pinLeft,
    required this.unpin,
    required this.hideColumn,
    required this.autosizeColumn,
    this.resizeGrid = 'Resize grid',
    this.expandRow = 'Expand row',
    this.collapseRow = 'Collapse row',
    this.reorderRow = 'Reorder row',
    this.selectAllRows = 'Select all rows',
    this.selectRow = 'Select row',
    this.save = 'Save',
    this.edit = 'Edit',
    this.editFailed = 'Unable to save changes.',
    this.copyCell = 'Copy cell',
    this.copyRow = 'Copy row',
    this.copySelection = 'Copy selection',
    this.copyColumnValues = 'Copy column values',
    this.paste = 'Paste',
    this.close = 'Close',
    this.print = 'Print',
    this.clipboardUnavailable = 'Unable to read the clipboard.',
    this.contextMenu = 'Context menu',
    this.invalidInteger = 'Enter a whole number.',
    this.invalidNumber = 'Enter a valid number.',
    this.invalidDate = 'Enter a valid date.',
    this.invalidTime = 'Enter a valid time.',
    this.invalidDuration = 'Enter a valid duration.',
    this.invalidValue = 'Enter a valid value.',
    required this.firstPage,
    required this.previousPage,
    required this.nextPage,
    required this.lastPage,
    required this.pageSize,
    required this.applicationError,
    required this.dataGrid,
    required this.filterTitle,
    required this.pagerRange,
    required this.pageLabel,
  });

  static const GridLocalizations en = GridLocalizations(
    languageCode: 'en',
    apply: 'Apply',
    cancel: 'Cancel',
    clear: 'Clear',
    ok: 'OK',
    any: '(Any)',
    value: 'Value',
    state: 'State',
    doesNotInclude: 'Does Not Include',
    noEntry: 'No Entry',
    retry: 'Retry',
    refresh: 'Refresh',
    search: 'Search',
    columns: 'Columns',
    density: 'Density',
    export: 'Export',
    loadFailed: 'Unable to load data.',
    noRecords: 'No records available.',
    groupBy: 'Group by',
    groupPanelHint: 'Select a column to group by',
    addGrouping: 'Add grouping',
    ungroup: 'Ungroup',
    groupColumn: 'Group column',
    aggregates: 'Aggregates',
    filter: 'Filter',
    sort: 'Sort',
    columnMenu: 'Column menu',
    showGroupPanel: 'Show group panel',
    hideGroupPanel: 'Hide group panel',
    expandGroup: 'Expand group',
    collapseGroup: 'Collapse group',
    sortGroup: 'Sort group',
    clearAll: 'Clear All',
    removeGroup: 'Remove Group',
    minutes: 'minutes',
    sortAscending: 'Sort ascending',
    sortDescending: 'Sort descending',
    clearSort: 'Clear sort',
    pinLeft: 'Pin left',
    unpin: 'Unpin',
    hideColumn: 'Hide column',
    autosizeColumn: 'Autosize',
    resizeGrid: 'Resize grid',
    expandRow: 'Expand row',
    collapseRow: 'Collapse row',
    reorderRow: 'Reorder row',
    selectAllRows: 'Select all rows',
    selectRow: 'Select row',
    save: 'Save',
    edit: 'Edit',
    editFailed: 'Unable to save changes.',
    copyCell: 'Copy cell',
    copyRow: 'Copy row',
    copySelection: 'Copy selection',
    copyColumnValues: 'Copy column values',
    paste: 'Paste',
    close: 'Close',
    print: 'Print',
    clipboardUnavailable: 'Unable to read the clipboard.',
    contextMenu: 'Context menu',
    invalidInteger: 'Enter a whole number.',
    invalidNumber: 'Enter a valid number.',
    invalidDate: 'Enter a valid date.',
    invalidTime: 'Enter a valid time.',
    invalidDuration: 'Enter a valid duration.',
    invalidValue: 'Enter a valid value.',
    firstPage: 'First page',
    previousPage: 'Previous page',
    nextPage: 'Next page',
    lastPage: 'Last page',
    pageSize: 'Page size',
    applicationError: 'Application Error',
    dataGrid: 'Data grid',
    filterTitle: _enFilterTitle,
    pagerRange: _enPagerRange,
    pageLabel: _enPageLabel,
  );

  static const GridLocalizations es = GridLocalizations(
    languageCode: 'es',
    apply: 'Aplicar',
    cancel: 'Cancelar',
    clear: 'Borrar',
    ok: 'Aceptar',
    any: '(Cualquiera)',
    value: 'Valor',
    state: 'Estado',
    doesNotInclude: 'No incluye',
    noEntry: 'Sin valor',
    retry: 'Reintentar',
    refresh: 'Actualizar',
    search: 'Buscar',
    columns: 'Columnas',
    density: 'Densidad',
    export: 'Exportar',
    loadFailed: 'No se pudieron cargar los datos.',
    noRecords: 'No hay registros.',
    groupBy: 'Agrupar por',
    groupPanelHint: 'Seleccione una columna para agrupar',
    addGrouping: 'Agregar agrupación',
    ungroup: 'Desagrupar',
    groupColumn: 'Agrupar columna',
    aggregates: 'Agregados',
    filter: 'Filtro',
    filterFrom: 'Desde',
    filterTo: 'Hasta',
    sort: 'Ordenar',
    columnMenu: 'Menú de columna',
    showGroupPanel: 'Mostrar panel de agrupación',
    hideGroupPanel: 'Ocultar panel de agrupación',
    expandGroup: 'Expandir grupo',
    collapseGroup: 'Contraer grupo',
    sortGroup: 'Ordenar grupo',
    clearAll: 'Borrar todo',
    removeGroup: 'Quitar grupo',
    minutes: 'minutos',
    sortAscending: 'Ordenar ascendente',
    sortDescending: 'Ordenar descendente',
    clearSort: 'Quitar orden',
    pinLeft: 'Fijar a la izquierda',
    unpin: 'Desfijar',
    hideColumn: 'Ocultar columna',
    autosizeColumn: 'Ajustar ancho',
    resizeGrid: 'Cambiar tamaño de la cuadrícula',
    expandRow: 'Expandir fila',
    collapseRow: 'Contraer fila',
    reorderRow: 'Reordenar fila',
    selectAllRows: 'Seleccionar todas las filas',
    selectRow: 'Seleccionar fila',
    save: 'Guardar',
    edit: 'Editar',
    editFailed: 'No se pudieron guardar los cambios.',
    copyCell: 'Copiar celda',
    copyRow: 'Copiar fila',
    copySelection: 'Copiar selección',
    copyColumnValues: 'Copiar valores de la columna',
    paste: 'Pegar',
    close: 'Cerrar',
    print: 'Imprimir',
    clipboardUnavailable: 'No se puede leer el portapapeles.',
    contextMenu: 'Menú contextual',
    invalidInteger: 'Ingrese un número entero.',
    invalidNumber: 'Ingrese un número válido.',
    invalidDate: 'Ingrese una fecha válida.',
    invalidTime: 'Ingrese una hora válida.',
    invalidDuration: 'Ingrese una duración válida.',
    invalidValue: 'Ingrese un valor válido.',
    firstPage: 'Primera página',
    previousPage: 'Página anterior',
    nextPage: 'Página siguiente',
    lastPage: 'Última página',
    pageSize: 'Tamaño de página',
    applicationError: 'Error de la aplicación',
    dataGrid: 'Cuadrícula de datos',
    filterTitle: _esFilterTitle,
    pagerRange: _esPagerRange,
    pageLabel: _esPageLabel,
  );

  static const List<Locale> supportedLocales = [Locale('en'), Locale('es')];

  static const LocalizationsDelegate<GridLocalizations> delegate =
      _GridLocalizationsDelegate();

  static GridLocalizations of(BuildContext context) {
    return Localizations.of<GridLocalizations>(context, GridLocalizations) ??
        fromLocale(Localizations.maybeLocaleOf(context) ?? const Locale('en'));
  }

  static GridLocalizations fromLocale(Locale locale) {
    switch (locale.languageCode) {
      case 'es':
        return es;
      default:
        return en;
    }
  }

  void applyToClientFiltering() {
    final spanish = languageCode == 'es';
    ClientFilteringLocalizedMessages.between = spanish ? 'Entre' : 'Between';
    ClientFilteringLocalizedMessages.equals = spanish ? 'Igual a' : 'Equals';
    ClientFilteringLocalizedMessages.lessThan = spanish
        ? 'Menor que'
        : 'Less Than';
    ClientFilteringLocalizedMessages.lessThenOrEqualTo = spanish
        ? 'Menor o igual que'
        : 'Less Than Or Equal To';
    ClientFilteringLocalizedMessages.greaterThan = spanish
        ? 'Mayor que'
        : 'Greater Than';
    ClientFilteringLocalizedMessages.greaterThanOrEqualTo = spanish
        ? 'Mayor o igual que'
        : 'Greater Than Or Equal To';
    ClientFilteringLocalizedMessages.contains = spanish
        ? 'Contiene'
        : 'Contains';
    ClientFilteringLocalizedMessages.notContains = spanish
        ? 'No contiene'
        : 'Does Not Contain';
    ClientFilteringLocalizedMessages.startsWith = spanish
        ? 'Empieza por'
        : 'Starts With';
    ClientFilteringLocalizedMessages.endsWith = spanish
        ? 'Termina con'
        : 'Ends With';
    ClientFilteringLocalizedMessages.notEqual = spanish
        ? 'No es igual a'
        : 'Does Not Equal';
    ClientFilteringLocalizedMessages.notStartsWith = spanish
        ? 'No empieza por'
        : 'Does Not Start With';
    ClientFilteringLocalizedMessages.notEndsWith = spanish
        ? 'No termina con'
        : 'Does Not End With';
    ClientFilteringLocalizedMessages.isNull = spanish ? 'Es nulo' : 'Is Null';
    ClientFilteringLocalizedMessages.isNotNull = spanish
        ? 'No es nulo'
        : 'Is Not Null';
    ClientFilteringLocalizedMessages.isEmpty = spanish
        ? 'Está vacío'
        : 'Is Empty';
    ClientFilteringLocalizedMessages.isNotEmpty = spanish
        ? 'No está vacío'
        : 'Is Not Empty';
    ClientFilteringLocalizedMessages.and = spanish ? 'Y' : 'And';
    ClientFilteringLocalizedMessages.or = spanish ? 'O' : 'Or';
    ClientFilteringLocalizedMessages.sum = spanish ? 'Suma' : 'Sum';
    ClientFilteringLocalizedMessages.average = spanish ? 'Promedio' : 'Average';
    ClientFilteringLocalizedMessages.maximum = spanish ? 'Máximo' : 'Maximum';
    ClientFilteringLocalizedMessages.minimum = spanish ? 'Mínimo' : 'Minimum';
    ClientFilteringLocalizedMessages.count = spanish ? 'Recuento' : 'Count';
  }
}

String _enFilterTitle(String column) => 'Filter: $column';
String _esFilterTitle(String column) => 'Filtro: $column';

/// [value] grouped as [intl.Intl.defaultLocale] writes numbers.
String _gridCount(int value) =>
    intl.NumberFormat.decimalPattern(intl.Intl.defaultLocale).format(value);

String _enPagerRange({
  required int start,
  required int end,
  required int total,
}) => '${_gridCount(start)}–${_gridCount(end)} of ${_gridCount(total)}';
String _esPagerRange({
  required int start,
  required int end,
  required int total,
}) => '${_gridCount(start)}–${_gridCount(end)} de ${_gridCount(total)}';
String _enPageLabel(int page) => 'Page $page';
String _esPageLabel(int page) => 'Página $page';

class _GridLocalizationsDelegate
    extends LocalizationsDelegate<GridLocalizations> {
  const _GridLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => GridLocalizations.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<GridLocalizations> load(Locale locale) {
    final loaded = GridLocalizations.fromLocale(locale);
    loaded.applyToClientFiltering();
    return SynchronousFuture<GridLocalizations>(loaded);
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<GridLocalizations> old) =>
      false;
}
