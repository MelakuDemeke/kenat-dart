import 'package:test/test.dart';
import 'package:kenat/kenat.dart';

/// The most recent occurrence of [key] on or before [today], checked
/// directly against the holiday calendar for this year and last year.
Map<String, dynamic> _latestOnOrBefore(String key, Map<String, dynamic> today) {
  final candidates = [today['year'] - 1, today['year']]
      .map((y) => HolidayCalculator.getHoliday(key, y))
      .whereType<Map<String, dynamic>>()
      .map((h) => Map<String, dynamic>.from(h['ethiopian']))
      .where((e) => DayArithmetic.diffInDays(e, today) <= 0)
      .toList()
    ..sort((a, b) => DayArithmetic.diffInDays(b, a));
  return candidates.first;
}

void main() {
  group('Kenat.distanceToHoliday() direction', () {
    const keys = ['enkutatash', 'meskel', 'gena', 'timket', 'fasika'];

    for (final key in keys) {
      test('past uses the most recent $key', () {
        final today = Kenat.now().getEthiopian();
        final expected =
            DayArithmetic.diffInDays(_latestOnOrBefore(key, today), today)
                .abs();
        final result = Kenat.distanceToHoliday(key, {
          'direction': 'past',
          'units': ['days']
        }) as Map<String, dynamic>;
        expect(result['totalDays'], expected);
        expect(result['totalDays'], lessThan(366));
      });

      test('auto picks whichever $key is nearer', () {
        final today = Kenat.now().getEthiopian();
        final sincePast =
            DayArithmetic.diffInDays(_latestOnOrBefore(key, today), today)
                .abs();
        final future = Kenat.distanceToHoliday(key, {
          'direction': 'future',
          'units': ['days']
        }) as Map<String, dynamic>;
        final auto = Kenat.distanceToHoliday(key, {
          'direction': 'auto',
          'units': ['days']
        }) as Map<String, dynamic>;
        final untilFuture = future['totalDays'] as int;
        expect(auto['totalDays'],
            untilFuture <= sincePast ? untilFuture : sincePast);
        expect(auto['sign'], untilFuture <= sincePast ? 1 : -1);
      });
    }
  });
}
