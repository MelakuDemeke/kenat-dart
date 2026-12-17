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
  group('Kenat.distanceToHoliday() for holidays that only existed in some years',
      () {
    // Tahsas 8, 2019 E.C. (17 December 2026). Downfall of the Derg was last a
    // holiday on Ginbot 20, 2016 (28 May 2024).
    const today = {'year': 2019, 'month': 4, 'day': 8};

    test('past finds the last occurrence beyond the neighbouring years', () {
      final result = Kenat.distanceToHoliday('dergDownfall', {
        'direction': 'past',
        'units': ['days'],
        'today': today,
      }) as Map<String, dynamic>;
      expect(result['totalDays'], 933);
    });

    test('auto uses the only occurrence that exists', () {
      final result = Kenat.distanceToHoliday('dergDownfall', {
        'direction': 'auto',
        'units': ['days'],
        'today': today,
      }) as Map<String, dynamic>;
      expect(result['totalDays'], 933);
    });

    test('future throws KenatError when there is no upcoming occurrence', () {
      for (final direction in ['future', 'next']) {
        expect(
          () => Kenat.distanceToHoliday('dergDownfall', {
            'direction': direction,
            'today': today,
          }),
          throwsA(isA<KenatError>().having(
            (e) => e.message,
            'message',
            contains('No upcoming occurrence'),
          )),
        );
      }
    });

    test('an unknown key throws UnknownHolidayError', () {
      expect(
        () => Kenat.distanceToHoliday('notAHoliday', {'today': today}),
        throwsA(isA<UnknownHolidayError>()),
      );
    });

    test('normal holidays are unchanged with a fixed today', () {
      // Genna 2019 is Tahsas 29 (7 January 2027), 21 days after Tahsas 8.
      final result = Kenat.distanceToHoliday('gena', {
        'direction': 'future',
        'units': ['days'],
        'today': today,
      }) as Map<String, dynamic>;
      expect(result['totalDays'], 21);
    });
  });
}
