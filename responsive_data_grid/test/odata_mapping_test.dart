import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:responsive_data_grid/responsive_data_grid.dart';

enum _Level { low }

FilterCriteria<dynamic> _filter(
  Logic logic, {
  String field = 'Name',
  List<dynamic> values = const ['Ada'],
}) {
  return FilterCriteria<dynamic>(
    fieldName: field,
    op: Operators.and,
    logicalOperator: logic,
    values: values,
  );
}

String _odata(Logic logic, {String field = 'Name', List<dynamic>? values}) {
  return [_filter(logic, field: field, values: values ?? const ['Ada'])]
      .toOdata();
}

void main() {
  test('toOdata maps notEqual, notStartsWith, and notEndsWith', () {
    expect(_odata(Logic.notEqual), contains('ne'));
    expect(_odata(Logic.notEqual), contains('Name'));

    final notStarts = _odata(Logic.notStartsWith).toLowerCase();
    expect(notStarts, contains('not startswith('));
    expect(notStarts, contains('name'));

    final notEnds = _odata(Logic.notEndsWith).toLowerCase();
    expect(notEnds, contains('not endswith('));
    expect(notEnds, contains('name'));
  });

  test('toOdata emits OData endswith, not endsWidth', () {
    final text = _odata(Logic.endsWith).toLowerCase();
    expect(text, contains('endswith('));
    expect(text, isNot(contains('endswidth')));
  });

  test('toOdata emits OData startswith', () {
    expect(_odata(Logic.startsWith).toLowerCase(), contains('startswith('));
  });

  test('toOdata between includes the field on both comparisons', () {
    final text = _odata(
      Logic.between,
      field: 'Age',
      values: const [1, 10],
    );
    expect(text, contains('Age ge 1'));
    expect(text, contains('Age le 10'));
  });

  test('every Logic value produces OData without throwing', () {
    for (final logic in Logic.values) {
      final values = logic == Logic.between ? <dynamic>[1, 10] : <dynamic>['Ada'];
      expect(
        () => _odata(logic, values: values),
        returnsNormally,
        reason: '$logic should map to OData',
      );
      expect(_odata(logic, values: values), isNotEmpty);
    }
  });

  final created = DateTime.utc(2026, 1, 2, 3, 4, 5);
  final literals = <Object?, String>{
    'Ada': "'Ada'",
    "O'Brien": "'O''Brien'",
    "x' or 1 eq 1 or Name eq 'x": "'x'' or 1 eq 1 or Name eq ''x'",
    '1': "'1'",
    2: '2',
    -1.5: '-1.5',
    double.infinity: 'INF',
    double.negativeInfinity: '-INF',
    true: 'true',
    null: 'null',
    _Level.low: "'low'",
    created: '2026-01-02T03:04:05.000Z',
    created.toLocal(): '2026-01-02T03:04:05.000Z',
    const TimeOfDay(hour: 8, minute: 5): '08:05:00',
    const Duration(hours: 1, seconds: 2): "duration'PT3602.000000S'",
    const Duration(seconds: -1, microseconds: -5): "duration'-PT1.000005S'",
  };
  literals.forEach((value, literal) {
    test('toOdata writes ${value.runtimeType} $value as $literal', () {
      for (final (logic, op) in [
        (Logic.equals, 'eq'),
        (Logic.notEqual, 'ne'),
        (Logic.greaterThan, 'gt'),
        (Logic.greaterThanOrEqualTo, 'ge'),
        (Logic.lessThan, 'lt'),
        (Logic.lessThanOrEqualTo, 'le'),
      ]) {
        expect(_odata(logic, values: [value]), 'Name $op $literal');
      }
      expect(
        _odata(Logic.between, values: [value, value]),
        'Name ge $literal and Name le $literal',
      );
    });
  });

  test('toOdata escapes quotes in string functions', () {
    for (final (logic, function) in [
      (Logic.contains, 'contains'),
      (Logic.notContains, 'not contains'),
      (Logic.startsWith, 'startswith'),
      (Logic.notStartsWith, 'not startswith'),
      (Logic.endsWith, 'endswith'),
      (Logic.notEndsWith, 'not endswith'),
    ]) {
      expect(
        _odata(logic, values: const ["O'Brien"]),
        "$function(Name, 'O''Brien')",
      );
      expect(_odata(logic, values: [_Level.low]), "$function(Name, 'low')");
    }
  });

  test('toOdata sends every value of equals and notEqual', () {
    expect(
      _odata(Logic.equals, values: const ['Ada', "O'Brien", null]),
      "(Name eq 'Ada' or Name eq 'O''Brien' or Name eq null)",
    );
    expect(
      _odata(Logic.notEqual, values: const [1, 2]),
      '(Name ne 1 and Name ne 2)',
    );
  });

  test('toOdata isNotEmpty excludes null', () {
    expect(_odata(Logic.isNotEmpty), "Name ne null and Name ne ''");
  });

  test('toOdata combines clauses left to right', () {
    FilterCriteria<dynamic> clause(String field, [Operators op = Operators.and]) {
      return FilterCriteria<int>(
        fieldName: field,
        op: op,
        logicalOperator: Logic.equals,
        values: [1],
      );
    }

    const and = Operators.and;
    const or = Operators.or;
    expect([clause('a'), clause('b')].toOdata(), 'a eq 1 and b eq 1');
    expect([clause('a', or), clause('b', or)].toOdata(), 'a eq 1 or b eq 1');
    expect(
      [clause('a'), clause('b', or), clause('c', and)].toOdata(),
      '(a eq 1 or b eq 1) and c eq 1',
    );
    expect(
      [clause('a'), clause('b', and), clause('c', or)].toOdata(),
      'a eq 1 and b eq 1 or c eq 1',
    );
    expect(
      [
        clause('a'),
        clause('b', or),
        clause('c', and),
        clause('d', and),
        clause('e', or),
        clause('f', and),
      ].toOdata(),
      '((a eq 1 or b eq 1) and c eq 1 and d eq 1 or e eq 1) and f eq 1',
    );
  });

  test('toOdata accepts property paths as field names', () {
    for (final field in [
      'Name',
      '_id',
      'Customer/Address/City',
      r'Items/$count',
      'Straße2',
    ]) {
      expect(_odata(Logic.isNull, field: field), '$field eq null');
      expect(
        [
          OrderCriteria(
            fieldName: field,
            direction: OrderDirections.descending,
          ),
        ].toOdata(),
        '$field desc',
      );
    }
  });

  test('toOdata rejects field names that are not property paths', () {
    for (final field in [
      '',
      '1 eq 1 or Name',
      "Name'",
      'Name,Other',
      'contains(Name',
      'Name/',
      'Name\n',
      '2nd',
    ]) {
      expect(
        () => _odata(Logic.equals, field: field),
        throwsFormatException,
        reason: field,
      );
      expect(
        () => [
          OrderCriteria(
            fieldName: field,
            direction: OrderDirections.ascending,
          ),
        ].toOdata(),
        throwsFormatException,
        reason: field,
      );
    }
  });
}
