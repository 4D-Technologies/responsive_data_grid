part of '../../responsive_data_grid.dart';

class ColumnHeader {
  final bool empty;
  final String? text;
  final AlignmentGeometry alignment;
  final TextAlign textAlign;
  final bool showFilter;
  final bool showOrderBy;
  final bool showAggregations;

  /// Whether the header shows the column menu button. When false, everything
  /// that is only in the menu is unavailable for this column, including menu
  /// filters; use [FilterableMode.row] to keep filtering.
  final bool showMenu;
  final TextStyle? textStyle;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final EdgeInsets? padding;
  final double? iconSize;
  final Color? sortColor;
  final Color? menuColor;

  const ColumnHeader({
    this.empty = false,
    this.text,
    this.alignment = AlignmentDirectional.centerStart,
    this.showFilter = false,
    this.showOrderBy = false,
    this.showAggregations = false,
    this.showMenu = true,
    this.textAlign = TextAlign.start,
    this.backgroundColor,
    this.foregroundColor,
    this.textStyle,
    this.padding,
    this.iconSize,
    this.sortColor,
    this.menuColor,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ColumnHeader &&
        other.empty == empty &&
        other.text == text &&
        other.alignment == alignment &&
        other.textAlign == textAlign &&
        other.showFilter == showFilter &&
        other.showOrderBy == showOrderBy &&
        other.showAggregations == showAggregations &&
        other.showMenu == showMenu &&
        other.textStyle == textStyle &&
        other.backgroundColor == backgroundColor &&
        other.foregroundColor == foregroundColor &&
        other.padding == padding &&
        other.iconSize == iconSize &&
        other.sortColor == sortColor &&
        other.menuColor == menuColor;
  }

  @override
  int get hashCode {
    return empty.hashCode ^
        text.hashCode ^
        alignment.hashCode ^
        textAlign.hashCode ^
        showFilter.hashCode ^
        showOrderBy.hashCode ^
        showAggregations.hashCode ^
        showMenu.hashCode ^
        textStyle.hashCode ^
        backgroundColor.hashCode ^
        foregroundColor.hashCode ^
        padding.hashCode ^
        iconSize.hashCode ^
        sortColor.hashCode ^
        menuColor.hashCode;
  }

  @override
  String toString() {
    return 'ColumnHeader(empty: $empty, text: $text, alignment: $alignment, textAlign: $textAlign, showFilter: $showFilter, showOrderBy: $showOrderBy, showAggregations: $showAggregations, showMenu: $showMenu, textStyle: $textStyle, backgroundColor: $backgroundColor, foregroundColor: $foregroundColor, padding: $padding, iconSize: $iconSize, sortColor: $sortColor, menuColor: $menuColor)';
  }

  ColumnHeader copyWith({
    bool Function()? empty,
    String? Function()? text,
    AlignmentGeometry Function()? alignment,
    TextAlign Function()? textAlign,
    bool Function()? showFilter,
    bool Function()? showOrderBy,
    bool Function()? showAggregations,
    bool Function()? showMenu,
    TextStyle? Function()? textStyle,
    Color? Function()? backgroundColor,
    Color? Function()? foregroundColor,
    EdgeInsets? Function()? padding,
    double? Function()? iconSize,
    Color? Function()? sortColor,
    Color? Function()? menuColor,
  }) {
    return ColumnHeader(
      empty: empty == null ? this.empty : empty(),
      text: text == null ? this.text : text(),
      alignment: alignment == null ? this.alignment : alignment(),
      textAlign: textAlign == null ? this.textAlign : textAlign(),
      showFilter: showFilter == null ? this.showFilter : showFilter(),
      showOrderBy: showOrderBy == null ? this.showOrderBy : showOrderBy(),
      showAggregations: showAggregations == null
          ? this.showAggregations
          : showAggregations(),
      showMenu: showMenu == null ? this.showMenu : showMenu(),
      textStyle: textStyle == null ? this.textStyle : textStyle(),
      backgroundColor: backgroundColor == null
          ? this.backgroundColor
          : backgroundColor(),
      foregroundColor: foregroundColor == null
          ? this.foregroundColor
          : foregroundColor(),
      padding: padding == null ? this.padding : padding(),
      iconSize: iconSize == null ? this.iconSize : iconSize(),
      sortColor: sortColor == null ? this.sortColor : sortColor(),
      menuColor: menuColor == null ? this.menuColor : menuColor(),
    );
  }
}
