// Tests for confirmed Islamic dates, year-limited holidays, fasting
// exceptions and the toEC range.
import 'package:kenat/kenat.dart';
import 'package:test/test.dart';

const islamicKeys = ['eidFitr', 'eidAdha', 'moulid'];

/// Ethiopian years in [from, to) whose month/day falls on one of [weekdays]
/// (0 = Sunday ... 6 = Saturday).
List<int> yearsWhere(
  int month,
  int day,
  List<int> weekdays, {
  int from = 1990,
  int to = 2060,
}) => [
  for (var y = from; y < to; y++)
    if (weekdays.contains(getWeekday(y, month, day))) y,
];

/// Julian Day Number of an Ethiopian date.
int ethJdn(int y, int m, int d) =>
    1724220 + 365 * (y - 1) + (y ~/ 4) + 30 * (m - 1) + d;

/// Julian Day Number of a (proleptic) Gregorian date.
int gregJdn(DateTime date) =>
    date.difference(DateTime.utc(2000, 1, 1)).inDays + 2451545;

void main() {
  group('Islamic holidays', () {
    for (final key in islamicKeys) {
      test('every confirmed $key date is used and not estimated', () {
        for (final d in ConfirmedIslamicHolidays.dates[key]!) {
          final g = {'year': d[0], 'month': d[1], 'day': d[2]};
          final ethYear = toEC(d[0], d[1], d[2])['year']!;
          final matches = getHolidaysForYear(ethYear, {
            'lang': 'english',
          }).where((h) => h['key'] == key).toList();
          final confirmed = matches.where((h) => _mapEq(h['gregorian'], g));
          expect(confirmed, hasLength(1), reason: '$key $d');
          expect(
            confirmed.first['tags'],
            isNot(contains(HolidayTags.estimated)),
          );
        }
      });
    }

    test('unconfirmed Islamic dates are tagged estimated', () {
      // Ethiopian year 2022 (September 2029 - September 2030) is outside the
      // confirmed table.
      final all = getHolidaysForYear(2022, {'lang': 'english'});
      final islamic = all.where((h) => islamicKeys.contains(h['key']));
      expect(islamic, isNotEmpty);
      for (final h in islamic) {
        expect(h['tags'], contains(HolidayTags.estimated), reason: h['key']);
      }
      // Christian and state holidays are never estimated.
      for (final h in all.where((h) => !islamicKeys.contains(h['key']))) {
        expect(
          h['tags'],
          isNot(contains(HolidayTags.estimated)),
          reason: h['key'],
        );
      }
    });

    test('the estimated filter returns only Islamic holidays', () {
      final keys = getHolidaysForYear(2022, {
        'filter': HolidayTags.estimated,
      }).map((h) => h['key']).toSet();
      expect(keys, isNotEmpty);
      expect(islamicKeys.toSet().containsAll(keys), isTrue);
    });

    test('getHoliday and getHolidaysInMonth use the confirmed date', () {
      // Moulid 2016 was observed on 27 September 2023 (Meskerem 16).
      final moulid = getHoliday('moulid', 2016)!;
      expect(moulid['ethiopian'], {'year': 2016, 'month': 1, 'day': 16});
      expect(moulid['tags'], isNot(contains(HolidayTags.estimated)));
      final inMonth = getHolidaysInMonth(
        2016,
        1,
      ).where((h) => h['key'] == 'moulid').toList();
      expect(inMonth.single['ethiopian']['day'], 16);
      expect(
        Kenat.fromEthiopian(2016, 1, 16).isHoliday().map((h) => h['key']),
        contains('moulid'),
      );
    });

    test('Ramadan 2016 ends the day before the confirmed Eid', () {
      final period = getFastingPeriod(FastingKeys.ramadan, 2016)!;
      final end = period['end']!;
      expect(toGC(end['year']!, end['month']!, end['day']!), {
        'year': 2024,
        'month': 4,
        'day': 9,
      });
    });
  });

  group('Downfall of the Derg', () {
    const cases = {
      1983: false,
      1984: true,
      2000: true,
      2016: true,
      2017: false,
    };
    cases.forEach((ethYear, expected) {
      test('is ${expected ? '' : 'not '}a holiday in $ethYear', () {
        final holiday = getHoliday('dergDownfall', ethYear, {
          'lang': 'english',
        });
        expect(holiday != null, expected);
        if (holiday != null) {
          expect(holiday['ethiopian'], {
            'year': ethYear,
            'month': 9,
            'day': 20,
          });
          final g = toGC(ethYear, 9, 20);
          expect([g['month'], g['day']], [5, 28]);
          expect(holiday['tags'], contains(HolidayTags.public));
          expect(holiday['name'], 'Downfall of the Derg');
        }
      });
    });

    test('appears in year and month lists only while it was a holiday', () {
      List<String> keys(List<Map<String, dynamic>> l) =>
          l.map((h) => h['key'] as String).toList();
      expect(keys(getHolidaysForYear(2010)), contains('dergDownfall'));
      expect(keys(getHolidaysForYear(2018)), isNot(contains('dergDownfall')));
      expect(keys(getHolidaysInMonth(2010, 9)), contains('dergDownfall'));
      expect(
        keys(getHolidaysInMonth(2018, 9)),
        isNot(contains('dergDownfall')),
      );
    });
  });

  group('fasting exceptions', () {
    test('Genna on a Wednesday or Friday is not a weekly fast day', () {
      for (final year in yearsWhere(4, 29, [3, 5])) {
        if (isEthiopianLeapYear(year - 1)) continue; // Genna is Tahsas 28
        expect(
          isTsomeDihnetFastDay({'year': year, 'month': 4, 'day': 29}),
          isFalse,
          reason: '$year',
        );
      }
      for (final year in yearsWhere(4, 28, [3, 5])) {
        if (!isEthiopianLeapYear(year - 1)) continue;
        expect(
          isTsomeDihnetFastDay({'year': year, 'month': 4, 'day': 28}),
          isFalse,
          reason: '$year',
        );
      }
      // Genna 2018 (7 January 2026) was a Wednesday.
      expect(DateTime.utc(2026, 1, 7).weekday, DateTime.wednesday);
      expect(toGC(2018, 4, 29), {'year': 2026, 'month': 1, 'day': 7});
      expect(
        isTsomeDihnetFastDay({'year': 2018, 'month': 4, 'day': 29}),
        isFalse,
      );
    });

    test('Timket on a Wednesday or Friday moves the fast to Gahad', () {
      final years = yearsWhere(5, 11, [3, 5]);
      expect(years, isNotEmpty);
      for (final year in years) {
        expect(
          isTsomeDihnetFastDay({'year': year, 'month': 5, 'day': 11}),
          isFalse,
          reason: '$year',
        );
        final eve = {'year': year, 'month': 5, 'day': 10};
        expect(getFastingPeriod(FastingKeys.gahad, year), {
          'start': eve,
          'end': eve,
        });
        expect(getFastingDays(FastingKeys.gahad, year, 5), [10]);
        expect(getFastingDays(FastingKeys.gahad, year, 4), isEmpty);
      }
    });

    test('no Gahad when Timket is not on a Wednesday or Friday', () {
      for (final year in yearsWhere(5, 11, [0, 1, 2, 4, 6])) {
        expect(getFastingPeriod(FastingKeys.gahad, year), isNull);
        expect(getFastingDays(FastingKeys.gahad, year, 5), isEmpty);
      }
    });

    test('other Wednesdays and Fridays are still fast days', () {
      // Tir 2018: Timket (Tir 11) is a Monday, so every Wednesday and Friday
      // is a fast day.
      final days = getFastingDays(FastingKeys.tsomeDihenet, 2018, 5);
      expect(days, isNotEmpty);
      for (final d in days) {
        expect([3, 5], contains(getWeekday(2018, 5, d)));
      }
    });

    test('Gahad has fasting info', () {
      final year = yearsWhere(5, 11, [3, 5]).first;
      final info = getFastingInfo(FastingKeys.gahad, year, {'lang': 'english'});
      expect(info, isNotNull);
      expect(info!['name'], startsWith('Gahad'));
      expect(info['tags'], [HolidayTags.religious, HolidayTags.christian]);
    });

    test('Tsome Nebiyat description mentions the eve of Genna', () {
      final info = getFastingInfo(FastingKeys.tsomeNebiyat, 2016, {
        'lang': 'english',
      })!;
      expect(info['description'], contains('eve of Genna'));
    });
  });

  group('toEC range', () {
    for (final startYear in [1000, 1800, 2500]) {
      test('matches the JDN formula around $startYear', () {
        var date = DateTime.utc(startYear, 1, 1);
        for (var i = 0; i < 400; i++) {
          final e = toEC(date.year, date.month, date.day);
          expect(
            ethJdn(e['year']!, e['month']!, e['day']!),
            gregJdn(date),
            reason: '$date -> $e',
          );
          expect(toGC(e['year']!, e['month']!, e['day']!), {
            'year': date.year,
            'month': date.month,
            'day': date.day,
          });
          date = DateTime.utc(date.year, date.month, date.day + 1);
        }
      });
    }

    test('2000-01-01 is JDN 2451545', () {
      final e = toEC(2000, 1, 1);
      expect(ethJdn(e['year']!, e['month']!, e['day']!), 2451545);
    });
  });
}

bool _mapEq(dynamic a, Map<String, int> b) =>
    a is Map &&
    a['year'] == b['year'] &&
    a['month'] == b['month'] &&
    a['day'] == b['day'];
