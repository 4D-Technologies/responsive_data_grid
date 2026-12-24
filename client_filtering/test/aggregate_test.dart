import 'package:client_filtering/client_filtering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;

AggregateResult aggregate(Aggregations aggregation, List<Object?> values) =>
    LoadCriteria().createAggregation<int>(
      items: List.generate(values.length, (i) => i),
      getFieldValue: (_, i) => values[i],
      criteria: AggregateCriteria(fieldName: 'f', aggregation: aggregation),
    );

void main() {
  void check(
    String name,
    List<Object?> values, {
    Object? average,
    Object? maximum,
    Object? minimum,
  }) {
    test(name, () {
      expect(aggregate(Aggregations.average, values).result, average);
      expect(aggregate(Aggregations.maximum, values).result, maximum);
      expect(aggregate(Aggregations.minimum, values).result, minimum);
      expect(aggregate(Aggregations.count, values).result, values.length);
    });
  }

  check(
    'numbers and number text',
    [2, null, '4'],
    average: 3,
    maximum: 4,
    minimum: 2,
  );
  check(
    'dates',
    [DateTime(2026, 1, 3), null, DateTime(2026, 1, 1)],
    average: DateTime(2026, 1, 2),
    maximum: DateTime(2026, 1, 3),
    minimum: DateTime(2026, 1, 1),
  );
  check(
    'UTC dates stay UTC',
    [DateTime.utc(2026, 1, 1), DateTime.utc(2026, 1, 3)],
    average: DateTime.utc(2026, 1, 2),
    maximum: DateTime.utc(2026, 1, 3),
    minimum: DateTime.utc(2026, 1, 1),
  );
  check(
    'times of day',
    [const TimeOfDay(hour: 8, minute: 0), const TimeOfDay(hour: 9, minute: 30)],
    average: const TimeOfDay(hour: 8, minute: 45),
    maximum: const TimeOfDay(hour: 9, minute: 30),
    minimum: const TimeOfDay(hour: 8, minute: 0),
  );
  check(
    'durations',
    [const Duration(hours: 1), const Duration(hours: 3)],
    average: const Duration(hours: 2),
    maximum: const Duration(hours: 3),
    minimum: const Duration(hours: 1),
  );
  check('no values', [null, null]);

  test('sums numbers and durations', () {
    expect(aggregate(Aggregations.sum, [1, null, '2']).result, 3);
    expect(aggregate(Aggregations.sum, []).result, 0);
    expect(
      aggregate(Aggregations.sum, [
        const Duration(minutes: 30),
        const Duration(minutes: 45),
      ]).result,
      const Duration(minutes: 75),
    );
  });

  test('formats times and durations', () {
    String? shown(Object value) =>
        aggregate(Aggregations.maximum, [value]).formatResult();

    expect(shown(const TimeOfDay(hour: 8, minute: 5)), '08:05');
    expect(shown(const Duration(hours: 26, seconds: 5)), '26:00:05');
  });
}
