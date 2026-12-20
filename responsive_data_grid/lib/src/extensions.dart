part of '../responsive_data_grid.dart';

bool gridMatchesGroupValue(dynamic fieldValue, String? groupValue) {
  if (fieldValue == null) {
    return groupValue == null || groupValue.isEmpty || groupValue == 'null';
  }
  if (fieldValue is DateTime) {
    return fieldValue.toIso8601String() == groupValue ||
        fieldValue.toString() == groupValue;
  }
  if (fieldValue is Enum) {
    return fieldValue.name == groupValue || fieldValue.toString() == groupValue;
  }
  if (fieldValue is num) {
    final parsed = num.tryParse(groupValue ?? '');
    return parsed == fieldValue || fieldValue.toString() == groupValue;
  }
  return fieldValue.toString() == groupValue;
}

final _odataPath = RegExp(
  r'^[$@]?[\p{L}_][\p{L}\p{M}\p{N}_]*([./][$@]?[\p{L}_][\p{L}\p{M}\p{N}_]*)*$',
  unicode: true,
);

/// Field names can come from a restored snapshot, so reject anything that
/// could add to the query.
String _odataField(String fieldName) => _odataPath.hasMatch(fieldName)
    ? fieldName
    : throw FormatException('Not an OData property path', fieldName);

extension OrderCriteriaExtensions on List<OrderCriteria> {
  String toOdata() {
    if (isEmpty) return "";
    return map((e) {
      final field = _odataField(e.fieldName);
      return e.direction == OrderDirections.descending ? "$field desc" : field;
    }).join(", ");
  }
}

extension FilterCriteriaExtensions on List<FilterCriteria<dynamic>> {
  /// Clauses combine left to right, as in [LoadCriteria.filterItems]. OData
  /// binds `and` tighter than `or`, so an `or` before an `and` needs parentheses.
  String toOdata() {
    if (isEmpty) return "";

    var result = _odataClause(first);
    var endsInOr = false;
    for (final e in skip(1)) {
      final isOr = e.op == Operators.or;
      if (endsInOr && !isOr) result = '($result)';
      result = '$result ${isOr ? 'or' : 'and'} ${_odataClause(e)}';
      endsInOr = isOr;
    }
    return result;
  }

  String _odataClause(FilterCriteria<dynamic> e) {
    final field = _odataField(e.fieldName);
    final first = e.values.isEmpty ? '' : e.values.first;
    final value = _odataLiteral(first);
    final quoted = _odataLiteral(first is Enum ? first.name : '$first');

    switch (e.logicalOperator) {
      case Logic.equals:
        return _odataEach(field, 'eq', 'or', e.values);
      case Logic.notEqual:
        return _odataEach(field, 'ne', 'and', e.values);
      case Logic.greaterThan:
        return '$field gt $value';
      case Logic.greaterThanOrEqualTo:
        return '$field ge $value';
      case Logic.lessThan:
        return '$field lt $value';
      case Logic.lessThanOrEqualTo:
        return '$field le $value';
      case Logic.contains:
        return 'contains($field, $quoted)';
      case Logic.notContains:
        return 'not contains($field, $quoted)';
      case Logic.startsWith:
        return 'startswith($field, $quoted)';
      case Logic.endsWith:
        return 'endswith($field, $quoted)';
      case Logic.notStartsWith:
        return 'not startswith($field, $quoted)';
      case Logic.notEndsWith:
        return 'not endswith($field, $quoted)';
      case Logic.between:
        final last = e.values.length > 1 ? _odataLiteral(e.values.last) : value;
        return '$field ge $value and $field le $last';
      case Logic.isNull:
        return '$field eq null';
      case Logic.isNotNull:
        return '$field ne null';
      case Logic.isEmpty:
        return "$field eq ''";
      case Logic.isNotEmpty:
        return "$field ne null and $field ne ''";
    }
  }

  String _odataEach(
    String field,
    String op,
    String join,
    List<dynamic> values,
  ) {
    if (values.isEmpty) return "$field $op ''";
    final clauses = values
        .map((value) => '$field $op ${_odataLiteral(value)}')
        .join(' $join ');
    return values.length > 1 ? '($clauses)' : clauses;
  }

  String _odataLiteral(Object? value) => switch (value) {
    double.infinity => 'INF',
    double.negativeInfinity => '-INF',
    null || num() || bool() => '$value',
    DateTime() => value.toUtc().toIso8601String(),
    TimeOfDay(:final hour, :final minute) =>
      '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}:00',
    Duration() => _odataDuration(value),
    Enum(:final name) => "'$name'",
    _ => "'${'$value'.replaceAll("'", "''")}'",
  };

  String _odataDuration(Duration value) {
    final micros = value.abs().inMicroseconds;
    final fraction = '${micros % Duration.microsecondsPerSecond}'.padLeft(
      6,
      '0',
    );
    final sign = value.isNegative ? '-' : '';
    return "duration'${sign}PT${value.abs().inSeconds}.${fraction}S'";
  }

  @Deprecated('toOdata now checks field names itself')
  String escapeFieldName(String fieldName) => fieldName.replaceAll("'", "''");
}

extension TimeOfDayExtensions on TimeOfDay {
  DateTime toDateTime() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }
}

/// Safe color/text lookups so Material 3 themes without `ButtonTheme.colorScheme`
/// or empty `primaryTextTheme` do not crash grid chrome.
extension GridThemeFallbacks on ThemeData {
  Color get gridPrimaryColor =>
      buttonTheme.colorScheme?.primary ?? colorScheme.primary;

  Color get gridSurfaceColor =>
      buttonTheme.colorScheme?.surface ?? colorScheme.surface;

  TextStyle get gridTitleSmall =>
      dataTableTheme.headingTextStyle ??
      textTheme.titleSmall ??
      primaryTextTheme.titleSmall ??
      const TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

  TextStyle get gridBodyMedium =>
      dataTableTheme.dataTextStyle ??
      textTheme.bodyMedium ??
      primaryTextTheme.bodyMedium ??
      const TextStyle(fontSize: 14);

  TextStyle? get gridLabelLarge =>
      textTheme.labelLarge ?? primaryTextTheme.labelLarge;
}
