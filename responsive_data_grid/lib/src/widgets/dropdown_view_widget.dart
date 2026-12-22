part of '../../responsive_data_grid.dart';

abstract class DropDownViewWidget extends StatefulWidget {
  final IconData icon;
  final Color? iconColor;
  final double? iconSize;
  final ThemeData theme;
  final double? dropDownWidth;
  final double? dropDownHeight;

  /// Screens narrower than this show the menu as a bottom sheet.
  final double sheetBreakpoint;

  const DropDownViewWidget({
    super.key,
    required this.icon,
    this.iconColor,
    this.iconSize,
    required this.theme,
    required this.sheetBreakpoint,
    this.dropDownWidth,
    this.dropDownHeight,
  });

  @override
  State<DropDownViewWidget> createState() => _DropDownViewState();

  Widget build(
    BuildContext context,
    void Function(BuildContext context) close, {
    double? maxHeight,
  });
}

class _DropDownViewState extends State<DropDownViewWidget> {
  final MenuController _controller = MenuController();

  /// The open sheet. Unlike the anchored menu it is a route of its own, so it
  /// has to be removed when this button goes away.
  ModalRoute<void>? _sheet;

  /// Set while this button is out of the tree. The sheet can rebuild in that
  /// same frame, when the grid it reads from is already gone.
  bool _detached = false;

  void close(BuildContext context) {
    _controller.close();
  }

  void open({Offset? position}) {
    if (MediaQuery.sizeOf(context).width < widget.sheetBreakpoint) {
      _controller.close();
      _showSheet();
    } else {
      _controller.open(position: position);
    }
  }

  @override
  void deactivate() {
    _detached = true;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _detached = false;
  }

  @override
  void dispose() {
    final sheet = _sheet;
    if (sheet != null) {
      // The navigator cannot change while the tree is being torn down.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (sheet.isActive) sheet.navigator!.removeRoute(sheet);
      });
    }
    super.dispose();
  }

  void _showSheet() {
    final direction = Directionality.of(context);
    final hostTheme = Theme.of(context);
    _showGridBottomSheet(
      context: context,
      theme: hostTheme,
      direction: direction,
      onRoute: (route) => _sheet = route,
      builder: (sheetContext, maxHeight) {
        if (_detached) return const SizedBox.shrink();
        return SingleChildScrollView(
          child: widget.build(
            sheetContext,
            (context) => Navigator.of(context).pop(),
            maxHeight: maxHeight,
          ),
        );
      },
    ).whenComplete(() => _sheet = null);
  }

  double _panelMaxHeight(BuildContext context, GridMenuTheme menu) {
    final size = MediaQuery.sizeOf(context);
    var maxHeight =
        widget.dropDownHeight ??
        math.min(menu.maxHeight, math.max(120.0, size.height * 0.75));
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.attached) {
      final padding = MediaQuery.paddingOf(context);
      final top = box.localToGlobal(Offset.zero).dy;
      final bottom = top + box.size.height;
      final below = size.height - padding.bottom - bottom - 8;
      final above = top - padding.top - 8;
      final available = math.max(below, above);
      if (available.isFinite && available > 0) {
        maxHeight = math.min(maxHeight, available);
      }
    }
    return math.max(120.0, maxHeight);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final menu = ResponsiveDataGridTheme.of(context).menu;
    final maxWidth = math.min(
      widget.dropDownWidth ?? menu.width,
      math.max(0.0, size.width - 16),
    );

    return MenuAnchor(
      controller: _controller,
      alignmentOffset: menu.alignmentOffset,
      consumeOutsideTap: true,
      style: MenuStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        visualDensity: VisualDensity.compact,
        elevation: WidgetStatePropertyAll(menu.elevation),
        maximumSize: WidgetStatePropertyAll(
          Size(maxWidth, _panelMaxHeight(context, menu)),
        ),
      ),
      builder: (context, controller, child) {
        final gridTheme = ResponsiveDataGridTheme.of(context);
        void toggle() {
          if (MediaQuery.sizeOf(context).width >= widget.sheetBreakpoint &&
              controller.isOpen) {
            controller.close();
          } else {
            open();
          }
        }

        return FocusableActionDetector(
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                toggle();
                return null;
              },
            ),
          },
          child: GridChromeIconButton(
            icon: Icon(widget.icon),
            color: widget.iconColor ?? gridTheme.header.menuColor,
            size: widget.iconSize ?? gridTheme.header.iconSize,
            extent: gridTheme.header.actionExtent,
            tooltip: GridLocalizations.of(context).columnMenu,
            onPressed: toggle,
          ),
        );
      },
      menuChildren: [
        Builder(
          builder: (overlayContext) {
            final maxHeight = _panelMaxHeight(context, menu);
            return FocusScope(
              autofocus: true,
              child: Shortcuts(
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                },
                child: Actions(
                  actions: {
                    DismissIntent: CallbackAction<DismissIntent>(
                      onInvoke: (_) {
                        close(overlayContext);
                        return null;
                      },
                    ),
                  },
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxWidth,
                      maxHeight: maxHeight,
                    ),
                    child: SizedBox(
                      width: maxWidth,
                      child: widget.build(
                        overlayContext,
                        close,
                        maxHeight: maxHeight,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
