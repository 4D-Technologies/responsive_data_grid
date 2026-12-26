part of '../../responsive_data_grid.dart';

/// A between with a single value filled in is no filter.
bool _isHalfBetween(FilterCriteria<dynamic> filter) =>
    filter.logicalOperator == Logic.between && filter.values.length < 2;

abstract class FilterRules<
  TItem extends Object,
  TColumnFilter extends DataGridColumnFilter<TItem, TValue>,
  TValue extends dynamic
> {
  FilterCriteria<TValue>? _criteria;

  /// The column's filter, null when it filters nothing.
  FilterCriteria<TValue>? get criteria => _criteria;

  set criteria(FilterCriteria<TValue>? value) {
    _criteria = value == null || _isHalfBetween(value) ? null : value;
  }

  FilterRules({FilterCriteria<TValue>? criteria}) {
    this.criteria = criteria == null ? null : _trimmed(criteria);
  }

  /// Whether only Between uses a second value in this column's editor.
  bool get _isRange => false;

  /// Drops the end value that a restored range filter kept with another
  /// operator.
  FilterCriteria<TValue> _trimmed(FilterCriteria<TValue> filter) =>
      _isRange &&
          filter.logicalOperator != Logic.between &&
          filter.values.length > 1
      ? filter.copyWith(values: () => [filter.values.first])
      : filter;

  /// Returns [filter] with this column's value type. Filters parsed from JSON
  /// are `FilterCriteria<dynamic>` with string values.
  FilterCriteria<TValue> typedCriteria(FilterCriteria<dynamic> filter) =>
      filter is FilterCriteria<TValue>
      ? filter
      : FilterCriteria.fromJson<TValue>(filter.toJson());

  void applyEquals(String fieldName, TValue value) {
    criteria = FilterCriteria<TValue>.value(
      fieldName: fieldName,
      op: Operators.and,
      logicalOperator: Logic.equals,
      value: value,
    );
  }

  void applyBetween(String fieldName, TValue start, TValue end) {
    criteria = FilterCriteria<TValue>.between(
      fieldName: fieldName,
      op: Operators.and,
      logicalOperator: Logic.between,
      value1: start,
      value2: end,
    );
  }

  void applyGreaterThanOrEqualTo(String fieldName, TValue value) {
    criteria = FilterCriteria<TValue>.value(
      fieldName: fieldName,
      op: Operators.and,
      logicalOperator: Logic.greaterThanOrEqualTo,
      value: value,
    );
  }

  void applyLessThanOrEqualTo(String fieldName, TValue value) {
    criteria = FilterCriteria<TValue>.value(
      fieldName: fieldName,
      op: Operators.and,
      logicalOperator: Logic.lessThanOrEqualTo,
      value: value,
    );
  }

  TColumnFilter showFilter(
    GridColumn<TItem, TValue> definition,
    ResponsiveDataGridState<TItem> grid,
  );
}
