library;

import 'dart:async';
import 'dart:math' as math;
import 'package:client_filtering/client_filtering.dart';
import 'package:darq/darq.dart';
import 'package:date_field/date_field.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart'
    show kDoubleTapTimeout, PointerDeviceKind;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart' as intl;
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:material_ui/material_ui.dart';

import 'responsive_data_grid.dart';

part './src/widgets/aligned_dialog.dart';
part './src/response_cache.dart';

part './src/widgets/group_aggregate_chooser.dart';
part './src/widgets/aggregation_chooser.dart';

part './src/widgets/dropdown_view_widget.dart';
part './src/widgets/column_menu.dart';
part './src/widgets/context_menu.dart';
part './src/widgets/group_menu.dart';

part './src/filters/column_filter.dart';
part './src/filters/bool.dart';
part './src/filters/datetime.dart';
part './src/filters/double.dart';
part './src/filters/int.dart';
part './src/filters/num.dart';
part './src/filters/string.dart';
part './src/filters/values.dart';
part './src/filters/timeofday.dart';
part './src/filters/duration.dart';
part './src/filters/filter_result.dart';
part './src/filters/no_filter.dart';

part './src/rules/filter.dart';

//part './src/rows/header.dart';

part './src/grid.dart';
part './src/grid_state.dart';
part './src/grid_controller.dart';
part './src/grid_state_snapshot.dart';
part './src/grid_layout.dart';
part './src/theme.dart';
part './src/extensions.dart';

part './src/widgets/chrome_icon_button.dart';
part './src/widgets/column_header.dart';
part './src/widgets/paged_body.dart';
part './src/widgets/group_section.dart';
part './src/widgets/infinite_scroll_body.dart';
part './src/widgets/no_records.dart';
part './src/widgets/field.dart';
part './src/widgets/cell_editor.dart';
part './src/widgets/header_row.dart';
part './src/widgets/filter_row.dart';
part './src/widgets/title_row.dart';
part './src/widgets/toolbar.dart';
part './src/widgets/row.dart';
part './src/widgets/pager.dart';
part './src/widgets/grid_group_chooser.dart';

part './src/widgets/group_header.dart';
part './src/widgets/group_footer.dart';

part './src/widgets/grid_footer.dart';

part './src/widgets/body.dart';

part './src/definitions/column.dart';
part './src/definitions/column_header.dart';
part './src/definitions/title.dart';

part './src/definitions/columns/bool.dart';
part './src/definitions/columns/string.dart';
part './src/definitions/columns/enum.dart';
part './src/definitions/columns/datetime.dart';
part './src/definitions/columns/timeofday.dart';
part './src/definitions/columns/duration.dart';
part './src/definitions/columns/int.dart';
part './src/definitions/columns/double.dart';
part './src/definitions/columns/num.dart';
part './src/definitions/columns/widget.dart';
part './src/definitions/columns/command.dart';
part './src/definitions/header_group.dart';

part './src/notifications/criteriachange.dart';
part './src/localizations.dart';

class LocalizedMessages {
  static var applicationError = "Application Error";
  static var ok = "OK";
  static var between = "Between";
  static var apply = "Apply";
  static var cancel = "Cancel";
  static var state = "State";
  static var value = "Value";
  static var any = "(Any)";
  static var doesNotInclude = "Does Not Include";
  static var clear = "Clear";
  static var noEntry = "No Entry";
  static var retry = "Retry";
  static var loadFailed = "Unable to load data.";
  static var noRecords = "No records available.";
  static var groupBy = "Group by";
  static var groupPanelHint = "Select a column to group by";
  static var addGrouping = "Add grouping";
  static var ungroup = "Ungroup";
  static var groupColumn = "Group column";
}

class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({required this.decimalRange})
    : assert(decimalRange > 0);

  final int decimalRange;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue, // unused.
    TextEditingValue newValue,
  ) {
    TextSelection newSelection = newValue.selection;
    String truncated = newValue.text;

    String value = newValue.text;

    if (value.contains(".") &&
        value.substring(value.indexOf(".") + 1).length > decimalRange) {
      truncated = oldValue.text;
      newSelection = oldValue.selection;
    } else if (value == ".") {
      truncated = "0.";

      newSelection = newValue.selection.copyWith(
        baseOffset: math.min(truncated.length, truncated.length + 1),
        extentOffset: math.min(truncated.length, truncated.length + 1),
      );
    }

    return TextEditingValue(
      text: truncated,
      selection: newSelection,
      composing: TextRange.empty,
    );
  }
}

/// How the grouping UI is presented when [ResponsiveDataGrid.allowGrouping]
/// is true.
enum GroupPanelDisplay {
  /// Always show the labeled group panel (Kendo groupable area).
  always,

  /// Compact "Group by" control that expands to the full panel.
  collapsed,

  /// No panel. Group and ungroup only from the column menu.
  hidden,
}

/// How columns share the grid width. Columns stay on one line in both modes.
enum GridLayoutMode {
  /// Columns that need more than the available width scroll horizontally.
  fixed,

  /// Columns always fill exactly the available width and never scroll. The
  /// Bootstrap breakpoint (`xsCols` to `xlCols`) gives their relative sizes.
  responsive;

  @Deprecated('Use fixed')
  static const table = fixed;

  @Deprecated('Use responsive. Columns no longer wrap.')
  static const reflow = responsive;
}

/// Where column filters are shown.
/// Optional chrome above the grid: search, column chooser, refresh, density.
class GridToolbar {
  final bool search;
  final bool columnChooser;
  final bool refresh;
  final bool density;
  final VoidCallback? onExport;
  final Widget? actions;

  const GridToolbar({
    this.search = false,
    this.columnChooser = false,
    this.refresh = false,
    this.density = false,
    this.onExport,
    this.actions,
  });

  bool get isEmpty =>
      !search &&
      !columnChooser &&
      !refresh &&
      !density &&
      onExport == null &&
      actions == null;
}

enum GridDensity { compact, standard, comfortable }

typedef GridRowDecoration<TItem extends Object> =
    BoxDecoration? Function(TItem item);

typedef GridCellDecoration<TItem extends Object> =
    BoxDecoration? Function(
      TItem item,
      GridColumn<TItem, dynamic> column,
    );

enum FilterableMode {
  /// No filter UI.
  none,

  /// Filters only in the column menu (default).
  menu,

  /// Always-visible editors under the header row. Column-menu filters stay available.
  row,

  /// Column menu and filter row together.
  menuAndRow,
}

extension FilterableModeX on FilterableMode {
  bool get usesMenu => this != FilterableMode.none;
  bool get usesRow =>
      this == FilterableMode.row || this == FilterableMode.menuAndRow;
}

enum PagingMode {
  ///If In a scrollable control, will use a pager, if not, will use infinite scroll.
  auto,

  ///The control will pull new records using the page size as needed as the user scrolls
  infiniteScroll,

  ///The control will display up to the page size of records and display the paging control based on the totalCount and page size to navigate between pages of data, requesting the valid page as required
  pager,

  ///All results will always be loaded
  none,
}

/// How rows or cells are selected.
enum GridSelectionMode {
  /// No selection or keyboard cursor (default).
  none,

  /// One row at a time.
  single,

  /// Multiple rows with a checkbox gutter, ctrl/cmd toggle, and shift range.
  multiple,

  /// One cell at a time; the current cell is the selection.
  cell,
}

/// How rows or cells are edited.
enum GridEditMode {
  /// Read-only (default).
  none,

  /// One cell at a time.
  inCell,

  /// All editable cells of one row, committed or cancelled together.
  inline,
}

/// Callback invoked when committing a single cell in [GridEditMode.inCell].
/// Return null to accept, or an error message to keep the editor open.
typedef GridCellCommit<TItem extends Object> =
    FutureOr<String?> Function(TItem item, String fieldName, dynamic value);

/// Callback invoked when committing a row in [GridEditMode.inline].
/// [values] holds the changed editable fields keyed by `fieldName`.
/// Return null to accept, or an error message to keep the row open.
typedef GridRowEdit<TItem extends Object> =
    FutureOr<String?> Function(TItem item, Map<String, dynamic> values);

/// One action shown in the row/cell context menu.
class GridContextMenuItem {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool destructive;

  const GridContextMenuItem({
    required this.label,
    this.icon,
    this.onPressed,
    this.destructive = false,
  });
}

/// Builds the items for the row/cell context menu. [defaultItems] holds the
/// grid's built-in actions (copy cell, copy row, copy selection, edit) so a
/// caller can add to, reorder, or replace them.
typedef GridContextMenuBuilder<TItem extends Object> =
    List<GridContextMenuItem> Function(
      BuildContext context,
      TItem item,
      GridColumn<TItem, dynamic> column,
      List<GridContextMenuItem> defaultItems,
    );

/// How the grid chooses its vertical size.
enum GridSizing {
  /// [ResponsiveDataGrid.height] if set. Otherwise fill a bounded parent or
  /// shrink-wrap in an unbounded one (a scroll view).
  auto,

  /// Fill a bounded parent. Never shorter than one page of rows plus header,
  /// filter row, groups, footers, and pager. An unbounded parent uses that
  /// minimum. The host page or tab scrolls when the parent is shorter.
  /// [PagingMode.auto] resolves to [PagingMode.pager]. A short bounded parent
  /// that cannot grow keeps an inner body scrollbar so rows stay reachable.
  fill,

  /// Size to the current page's content (rows, header, groups, footers).
  /// The host page or tab scrolls. [ResponsiveDataGrid.height] is ignored.
  shrinkWrap,
}
