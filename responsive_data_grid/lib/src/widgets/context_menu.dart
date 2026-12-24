part of '../../responsive_data_grid.dart';

class _OpenContextMenuIntent extends Intent {
  const _OpenContextMenuIntent();
}

final _tsvBreakPattern = RegExp(r'\r\n|[\r\n\t]');
// A spreadsheet drops a leading quote and reads what follows, and some read
// the full-width signs as formula leads too.
const _tsvFormulaLeads = {'=', '+', '-', '@', '"', '＝', '＋', '－', '＠'};

String _sanitizeTsvCell(String text, {required bool isNumber}) {
  final flattened = text.replaceAll(_tsvBreakPattern, ' ');
  if (isNumber) return flattened;
  final trimmed = flattened.trimLeft();
  if (trimmed.isNotEmpty && _tsvFormulaLeads.contains(trimmed[0])) {
    return "'$flattened";
  }
  return flattened;
}

/// A pasted cell as the editor would hold it: without the apostrophe
/// [_sanitizeTsvCell] added, and on one line.
String _pastedText<TItem extends Object>(
  GridColumn<TItem, dynamic> column,
  String cell,
) {
  var text = cell;
  if (text.startsWith("'")) {
    final rest = text.substring(1).trimLeft();
    if (rest.isNotEmpty && _tsvFormulaLeads.contains(rest[0])) {
      text = text.substring(1);
    }
  }
  return _plainNumberText(column, text.replaceAll(_tsvBreakPattern, ' '));
}

/// The separator of [text]: a tab, or else the locale's CSV separator, which
/// is `;` where `,` marks decimals. Lines that are each one number are not CSV.
String _pasteSeparator(String text) {
  if (text.contains('\t')) return '\t';
  final lines = text.split(_tsvBreakPattern).where((line) => line.isNotEmpty);
  if (lines.every((line) => _plainNumber(line.trim()) != null)) return '\t';
  final symbols = intl.NumberFormat.decimalPattern(
    intl.Intl.defaultLocale,
  ).symbols;
  return symbols.DECIMAL_SEP == ',' ? ';' : ',';
}

/// Reads TSV or CSV as spreadsheets write it: [separator] between cells, CRLF,
/// LF or CR between rows, and quotes around a cell that holds any of those. A
/// quote that does not wrap a whole cell is part of its text.
List<List<String>> _parseDelimited(String input, String separator) {
  final rows = <List<String>>[];
  var row = <String>[];
  var i = 0;
  bool endsCell(int at) =>
      at >= input.length || '$separator\r\n'.contains(input[at]);

  /// The text of the quoted cell at [i], or null if none is there.
  String? quoted() {
    if (i >= input.length || input[i] != '"') return null;
    final text = StringBuffer();
    for (var at = i + 1; at < input.length; at++) {
      if (input[at] != '"') {
        text.write(input[at]);
      } else if (at + 1 < input.length && input[at + 1] == '"') {
        text.write('"');
        at++;
      } else if (endsCell(at + 1)) {
        i = at + 1;
        return text.toString();
      } else {
        return null;
      }
    }
    return null;
  }

  while (i < input.length) {
    var cell = quoted();
    if (cell == null) {
      final start = i;
      while (!endsCell(i)) {
        i++;
      }
      cell = input.substring(start, i);
    }
    row.add(cell);
    if (i < input.length && input[i] == separator) {
      i++;
      // A separator at the very end leaves one more, empty, cell.
      if (i < input.length) continue;
      row.add('');
    } else if (input.startsWith('\r\n', i)) {
      i += 2;
    } else {
      i++;
    }
    rows.add(row);
    row = <String>[];
  }
  return rows;
}

Widget _withContextMenuHost({
  required BuildContext context,
  required ThemeData theme,
  required TextDirection direction,
  required Widget child,
}) {
  Widget result = Directionality(
    textDirection: direction,
    child: Theme(data: theme, child: child),
  );
  if (Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ==
      null) {
    result = Localizations.override(
      context: context,
      delegates: const [DefaultMaterialLocalizations.delegate],
      child: result,
    );
  }
  return result;
}

/// A menu item's text, set off from its icon.
Widget _menuLabel(String text) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: Padding(
    padding: const EdgeInsetsDirectional.only(start: 4),
    child: Text(text, overflow: TextOverflow.ellipsis),
  ),
);

class _GridContextMenu extends StatelessWidget {
  final List<GridContextMenuItem> items;
  final String semanticLabel;
  final double? maxHeight;
  final double? width;
  final VoidCallback onClose;
  final void Function(GridContextMenuItem item) onSelect;

  const _GridContextMenu({
    required this.items,
    required this.semanticLabel,
    required this.onClose,
    required this.onSelect,
    this.maxHeight,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final menu = ResponsiveDataGridTheme.of(context).menu;
    final panelColor = Theme.of(context).colorScheme.surface;
    final cap = math.min(
      maxHeight ?? menu.maxHeight,
      MediaQuery.sizeOf(context).height * 0.75,
    );
    final firstEnabledIndex = items.indexWhere(
      (item) => item.onPressed != null,
    );

    Widget buildItem(int index) {
      final item = items[index];
      final foreground = item.destructive
          ? menu.destructiveForeground
          : menu.itemForeground;
      final iconColor = item.destructive
          ? menu.destructiveForeground
          : menu.itemIconColor;
      final style = TextButton.styleFrom(
        foregroundColor: foreground,
        alignment: Alignment.centerLeft,
        padding: menu.itemPadding,
        iconSize: menu.icons.size,
        shape: const RoundedRectangleBorder(),
        minimumSize: Size(double.infinity, menu.itemMinHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
      final onPressed = item.onPressed == null ? null : () => onSelect(item);
      final label = _menuLabel(item.label);
      final autofocus = index == firstEnabledIndex;
      if (item.icon == null) {
        return TextButton(
          style: style,
          autofocus: autofocus,
          onPressed: onPressed,
          child: label,
        );
      }
      return TextButton.icon(
        style: style,
        autofocus: autofocus,
        onPressed: onPressed,
        icon: Icon(item.icon, color: item.onPressed == null ? null : iconColor),
        label: label,
      );
    }

    Widget panel = Material(
      key: const ValueKey('rdg-context-menu'),
      color: panelColor,
      elevation: menu.elevation,
      // A sheet's panel is square: card corners would notch the sheet.
      type: width == null ? MaterialType.canvas : MaterialType.card,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: cap),
        child: SingleChildScrollView(
          primary: false,
          // Only a sheet, which has no width, needs room under its corners.
          padding: EdgeInsets.only(top: width == null ? _sheetPadding : 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (var i = 0; i < items.length; i++) buildItem(i)],
          ),
        ),
      ),
    );
    if (width != null) {
      panel = SizedBox(width: width, child: panel);
    }

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: FocusScope(
        autofocus: true,
        child: Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
            SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
            SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
          },
          child: Actions(
            actions: {
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (_) {
                  onClose();
                  return null;
                },
              ),
            },
            child: panel,
          ),
        ),
      ),
    );
  }
}

class _ContextMenuPositionDelegate extends SingleChildLayoutDelegate {
  final Offset anchor;
  final EdgeInsets padding;

  _ContextMenuPositionDelegate({required this.anchor, required this.padding});

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxWidth = math.max(0.0, constraints.maxWidth - padding.horizontal);
    final maxHeight = math.max(0.0, constraints.maxHeight - padding.vertical);
    return BoxConstraints.loose(Size(maxWidth, maxHeight));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = anchor.dx;
    var y = anchor.dy;
    final maxX = math.max(
      padding.left,
      size.width - padding.right - childSize.width,
    );
    final maxY = math.max(
      padding.top,
      size.height - padding.bottom - childSize.height,
    );
    if (x > maxX && anchor.dx - childSize.width >= padding.left) {
      x = anchor.dx - childSize.width;
    }
    if (y > maxY && anchor.dy - childSize.height >= padding.top) {
      y = anchor.dy - childSize.height;
    }
    return Offset(x.clamp(padding.left, maxX), y.clamp(padding.top, maxY));
  }

  @override
  bool shouldRelayout(covariant _ContextMenuPositionDelegate oldDelegate) =>
      anchor != oldDelegate.anchor || padding != oldDelegate.padding;
}

/// The space under a sheet's content where there is no system inset.
const _sheetPadding = 8.0;

Future<void> _showGridBottomSheet({
  required BuildContext context,
  required ThemeData theme,
  required TextDirection direction,
  required void Function(ModalRoute<void>? route) onRoute,
  required Widget Function(BuildContext sheetContext, double maxHeight) builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final hasRootMaterialLocalizations =
      Localizations.of<MaterialLocalizations>(
        navigator.context,
        MaterialLocalizations,
      ) !=
      null;

  Widget buildContent(BuildContext sheetContext) {
    final keyboard = MediaQuery.viewInsetsOf(sheetContext).bottom;
    final maxHeight = math.max(
      120.0,
      (MediaQuery.sizeOf(sheetContext).height - keyboard) * 0.85,
    );
    // The iOS home indicator needs less than its whole inset; an Android
    // navigation bar has buttons and keeps all of it.
    final inset = MediaQuery.paddingOf(sheetContext).bottom;
    final bottom = math.max(
      _sheetPadding,
      // The device, not the theme, says which inset this is.
      defaultTargetPlatform == TargetPlatform.iOS
          ? math.min(inset, 12.0)
          : inset,
    );
    return _withContextMenuHost(
      context: sheetContext,
      theme: theme,
      direction: direction,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            // The sheet draws the shadow; the panel's own would leave a seam
            // inside the padding.
            child: ClipRect(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: MediaQuery.removePadding(
                  context: sheetContext,
                  removeBottom: true,
                  child: Builder(
                    builder: (context) => builder(context, maxHeight),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  if (hasRootMaterialLocalizations) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      // The panels paint the surface colour, so the safe area below matches.
      backgroundColor: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (sheetContext) {
        onRoute(ModalRoute.of(sheetContext));
        return buildContent(sheetContext);
      },
    );
  }

  final route = _GridBottomSheetRoute(
    barrierLabel:
        (Localizations.of<MaterialLocalizations>(
                  context,
                  MaterialLocalizations,
                ) ??
                const DefaultMaterialLocalizations())
            .modalBarrierDismissLabel,
    theme: theme,
    direction: direction,
    builder: buildContent,
  );
  onRoute(route);
  return navigator.push(route);
}

class _GridBottomSheetRoute extends PopupRoute<void> {
  final ThemeData theme;
  final TextDirection direction;
  final WidgetBuilder builder;

  @override
  final String barrierLabel;

  _GridBottomSheetRoute({
    required this.barrierLabel,
    required this.theme,
    required this.direction,
    required this.builder,
  });

  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _withContextMenuHost(
      context: context,
      theme: theme,
      direction: direction,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: BottomSheet(
            onClosing: () {},
            enableDrag: false,
            backgroundColor: theme.colorScheme.surface,
            builder: builder,
          ),
        ),
      ),
    );
  }
}

class _GridContextMenuRoute extends PopupRoute<void> {
  final Offset anchor;
  final ThemeData theme;
  final TextDirection direction;
  final WidgetBuilder menuBuilder;

  @override
  final String? barrierLabel;

  _GridContextMenuRoute({
    required this.anchor,
    required this.theme,
    required this.direction,
    required this.menuBuilder,
    required String this.barrierLabel,
  });

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final padding = MediaQuery.paddingOf(context) + const EdgeInsets.all(8);
    return _withContextMenuHost(
      context: context,
      theme: theme,
      direction: direction,
      child: CustomSingleChildLayout(
        delegate: _ContextMenuPositionDelegate(
          anchor: anchor,
          padding: padding,
        ),
        child: menuBuilder(context),
      ),
    );
  }
}
