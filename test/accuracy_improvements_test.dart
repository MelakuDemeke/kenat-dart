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

    test('Timket on a Wednesday or Friday is not a weekly fast day', () {
      final years = yearsWhere(5, 11, [3, 5]);
      expect(years, isNotEmpty);
      for (final year in years) {
        expect(
          isTsomeDihnetFastDay({'year': year, 'month': 5, 'day': 11}),
          isFalse,
          reason: '$year',
        );
      }
    });

    test('Meskel on a Wednesday or Friday is not a weekly fast day', () {
      final years = yearsWhere(1, 17, [3, 5]);
      expect(years, isNotEmpty);
      for (final year in years) {
        expect(
          isTsomeDihnetFastDay({'year': year, 'month': 1, 'day': 17}),
          isFalse,
          reason: '$year',
        );
      }
    });

    test('Gahad is the eve of Timket and Genna every year', () {
      for (var year = 1990; year < 2060; year++) {
        final eve = {'year': year, 'month': 5, 'day': 10};
        expect(getFastingPeriod(FastingKeys.gahad, year), {
          'start': eve,
          'end': eve,
        });
        expect(getFastingDays(FastingKeys.gahad, year, 5), [10]);
        expect(getFastingDays(FastingKeys.gahad, year, 4), isEmpty);
        final gennaEve = year % 4 == 0 ? 27 : 28;
        expect(getFastingPeriod(FastingKeys.gahadGenna, year)!['start'], {
          'year': year,
          'month': 4,
          'day': gennaEve,
        });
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
      for (final key in [FastingKeys.gahad, FastingKeys.gahadGenna]) {
        final info = getFastingInfo(key, 2018, {'lang': 'english'});
        expect(info, isNotNull);
        expect(info!['name'], startsWith('Gahad'));
        expect(info['tags'], [HolidayTags.religious, HolidayTags.christian]);
      }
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

  group('Hijri calendar', () {
    test('toHijri and fromHijri', () {
      // 17 December 2026 = Tahsas 8, 2019 = 8 Rajab 1448 (Umm al-Qura).
      expect(toHijri(2019, 4, 8), {'year': 1448, 'month': 7, 'day': 8});
      expect(fromHijri(1448, 7, 8), {'year': 2019, 'month': 4, 'day': 8});
      expect(toHijri(2019, 4, 8, -1), {'year': 1448, 'month': 7, 'day': 7});
      expect(fromHijri(1448, 7, 7, -1), {'year': 2019, 'month': 4, 'day': 8});
      expect(
        formatHijri({'year': 1447, 'month': 9, 'day': 1}, 'english'),
        '1 Ramadan 1447 AH',
      );
      expect(
        formatHijri({'year': 1447, 'month': 9, 'day': 1}, 'amharic'),
        'ረመዳን 1 1447',
      );
      expect(
        formatHijri({'year': 1447, 'month': 9, 'day': 1}, 'arabic'),
        '1 رمضان 1447 هـ',
      );
      expect(hijriMonthName(12, 'english'), 'Dhu al-Hijjah');
      expect(hijriMonthNames['english']!.length, 12);
    });

    for (final adjustment in <dynamic>[3, -3, 1.5, true, '1']) {
      test('adjustment $adjustment is rejected', () {
        expect(
          () => toHijri(2019, 4, 8, adjustment),
          throwsA(isA<InvalidInputTypeError>()),
        );
      });
    }

    test('invalid Hijri dates throw KenatError', () {
      expect(
        () => hijriToGregorianDate(1447, 13, 1),
        throwsA(isA<KenatError>()),
      );
      expect(
        () => hijriToGregorianDate(1447, 9, 31),
        throwsA(isA<KenatError>()),
      );
      expect(() => hijriToGregorianDate(0, 1, 1), throwsA(isA<KenatError>()));
    });

    test('dates outside the Umm al-Qura range round trip', () {
      for (final year in [1200, 1320, 1600]) {
        for (final month in [1, 6, 12]) {
          final g = hijriToGregorianDate(year, month, 1);
          expect(gregorianToHijriDate(g), {
            'year': year,
            'month': month,
            'day': 1,
          });
        }
      }
    });

    test('month lengths are 29 or 30 days in the Umm al-Qura range', () {
      for (var y = 1400; y <= 1500; y++) {
        for (var m = 1; m <= 12; m++) {
          expect([29, 30], contains(hijriMonthLength(y, m)), reason: '$y/$m');
        }
      }
    });

    test('older Hijri helpers use Umm al-Qura', () {
      expect(gregorianToHijri(DateTime.utc(2026, 12, 17)), {
        'hijriYear': 1448,
        'hijriMonth': 7,
        'hijriDay': 8,
      });
      expect(getHijriYear(DateTime.utc(2026, 12, 17)), 1448);
      expect(hijriToGregorian(1447, 9, 1, 2026), DateTime.utc(2026, 2, 18));
      expect(hijriToGregorian(1447, 9, 1, 2025), isNull);
    });
  });

  group('Islamic observances', () {
    DateTime greg(Map<String, dynamic> h) {
      final g = h['gregorian'] as Map;
      return DateTime.utc(g['year'] as int, g['month'] as int, g['day'] as int);
    }

    DateTime plus(DateTime d, int days) =>
        DateTime.utc(d.year, d.month, d.day + days);

    test('observances in 2018', () {
      final obs = {
        for (final o in getIslamicObservances(2018, null, {'lang': 'english'}))
          if (o['kind'] != 'fast') o['key'] as String: o,
      };
      expect(greg(obs['ramadanStart']!), DateTime.utc(2026, 2, 18));
      // Ramadan ends the day before Eid al-Fitr; Arafah is the day before
      // Eid al-Adha.
      final eidFitr = greg(getHoliday('eidFitr', 2018)!);
      final eidAdha = greg(getHoliday('eidAdha', 2018)!);
      expect(greg(obs['ramadanEnd']!), plus(eidFitr, -1));
      expect(greg(obs['shawwalSixStart']!), plus(eidFitr, 1));
      expect(greg(obs['shawwalSixEnd']!), plus(eidFitr, 6));
      expect(greg(obs['arafah']!), plus(eidAdha, -1));
      expect(greg(obs['dhulHijjahStart']!), plus(eidAdha, -9));
      expect(greg(obs['dhulHijjahEnd']!), eidAdha);
      expect(obs['laylatAlQadr']!['hijri']['month'], 9);
      expect(obs['laylatAlQadr']!['hijri']['day'], 27);
      expect(obs['islamicNewYear']!['hijri'], {
        'year': 1448,
        'month': 1,
        'day': 1,
      });
      expect(obs['ramadanStart']!['name'], 'Ramadan begins');
      expect(obs['ramadanStart']!['tags'], contains(HolidayTags.observance));
    });

    test('Sunnah fasts skip Ramadan, Eid and Tashriq', () {
      final fasts = getIslamicObservances(2018, null, {'lang': 'english'})
          .where((o) => ['ayyamAlBid', 'mondayThursdayFast'].contains(o['key']))
          .toList();
      expect(fasts, isNotEmpty);
      final eidFitr = greg(getHoliday('eidFitr', 2018)!);
      final eidAdha = greg(getHoliday('eidAdha', 2018)!);
      final blocked = {eidFitr, for (var i = 0; i < 4; i++) plus(eidAdha, i)};
      for (final o in fasts) {
        expect(o['hijri']['month'], isNot(9));
        expect(blocked.contains(greg(o)), isFalse);
        expect(o['tags'], contains(HolidayTags.sunnahFast));
      }
    });

    test('a single month and sorted by date', () {
      final month = getIslamicObservances(2018, 7, {'lang': 'english'});
      expect(month, isNotEmpty);
      for (final o in month) {
        expect(o['ethiopian']['month'], 7);
      }
      for (var i = 1; i < month.length; i++) {
        expect(greg(month[i]).isBefore(greg(month[i - 1])), isFalse);
      }
    });

    test('an invalid adjustment is rejected', () {
      expect(
        () => getIslamicObservances(2018, null, {'hijriAdjustment': 5}),
        throwsA(isA<InvalidInputTypeError>()),
      );
    });
  });

  group('Muslim mode MonthGrid', () {
    Map<String, dynamic> grid([Map<String, dynamic> extra = const {}]) =>
        MonthGrid.create({
          'year': 2018,
          'month': 7,
          'mode': 'muslim',
          'weekdayLang': 'english',
          ...extra,
        });

    List<Map<String, dynamic>> days(Map<String, dynamic> g) =>
        (g['days'] as List).whereType<Map<String, dynamic>>().toList();

    List<String> keys(Map<String, dynamic> day) =>
        (day['holidays'] as List).map((h) => h['key'] as String).toList();

    test('shows the Hijri date and observances', () {
      final g = grid();
      expect((g['hijriMonths'] as List).map((m) => m['month']), [9, 10]);
      expect(g['hijriMonths'][0]['monthName'], 'Ramadan');
      final all = days(g);
      expect(all.every((d) => d.containsKey('hijri')), isTrue);
      final byDay = {for (final d in all) d['ethiopian']['day'] as int: d};
      expect(byDay[11]!['hijri']['day'], 1);
      expect(byDay[11]!['hijri']['monthName'], 'Shawwal');
      expect(keys(byDay[11]!), containsAll(['eidFitr', 'jummah']));
      expect(keys(byDay[10]!), contains('ramadanEnd'));
      // Holidays first, then observances, then Jummah.
      expect(keys(byDay[11]!).last, 'jummah');
    });

    test('hijriAdjustment moves labels and the estimated Eid', () {
      List<int> eidDays(Map<String, dynamic> g) => [
        for (final d in days(g))
          if (keys(d).contains('eidFitr')) d['ethiopian']['day'] as int,
      ];
      final base = grid();
      final later = grid({'hijriAdjustment': -1});
      expect(eidDays(base), [11]);
      expect(eidDays(later), [12]); // estimated (2026) Eid moves a day later
      expect(
        days(later).first['hijri']['day'],
        days(base).first['hijri']['day'] - 1,
      );
    });

    test('up() and down() keep the Hijri options', () {
      final g = MonthGrid({
        'year': 2018,
        'month': 7,
        'mode': 'muslim',
        'hijriAdjustment': 1,
      });
      final next = g.up();
      expect(next.showHijri, isTrue);
      expect(next.hijriAdjustment, 1);
      expect(next.generate().containsKey('hijriMonths'), isTrue);
    });

    test('other modes have no Hijri dates unless asked', () {
      expect(
        MonthGrid.create({
          'year': 2018,
          'month': 7,
          'mode': 'christian',
        }).containsKey('hijriMonths'),
        isFalse,
      );
      final g = MonthGrid.create({'year': 2018, 'month': 7, 'showHijri': true});
      expect(g.containsKey('hijriMonths'), isTrue);
      expect(days(g).first['hijri'], isNotNull);
    });

    test('an invalid hijriAdjustment throws InvalidGridConfigError', () {
      for (final bad in <dynamic>[5, -3, 1.5, '1']) {
        expect(
          () => MonthGrid.create({
            'year': 2018,
            'month': 7,
            'mode': 'muslim',
            'hijriAdjustment': bad,
          }),
          throwsA(isA<InvalidGridConfigError>()),
        );
      }
    });
  });

  group('new Orthodox fasts', () {
    test("Great Lent's three parts cover it", () {
      final lent = getFastingPeriod(FastingKeys.abiyTsome, 2018)!;
      final hirkal = getFastingPeriod(FastingKeys.tsomeHirkal, 2018)!;
      final arba = getFastingPeriod(FastingKeys.tsomeArba, 2018)!;
      final himamat = getFastingPeriod(FastingKeys.himamat, 2018)!;
      expect(hirkal['start'], lent['start']);
      expect(himamat['end'], lent['end']);
      expect(
        [
          for (final p in [hirkal, arba, himamat])
            diffInDays(p['end']!, p['start']!) + 1,
        ],
        [8, 40, 7],
      );
      expect(addDays(hirkal['end']!, 1), arba['start']);
      expect(addDays(arba['end']!, 1), himamat['start']);
      final hosanna = getBahireHasab(
        2018,
      )['movableFeasts']['hosanna']['ethiopian'];
      expect(himamat['start'], hosanna);
    });

    test('Filseta and Tsome Tsige', () {
      expect(getFastingPeriod(FastingKeys.filseta, 2018)!['end'], {
        'year': 2018,
        'month': 12,
        'day': 15,
      });
      expect(getFastingPeriod(FastingKeys.tsomeTsige, 2018), {
        'start': {'year': 2018, 'month': 1, 'day': 26},
        'end': {'year': 2018, 'month': 3, 'day': 6},
      });
      expect(getFastingDays(FastingKeys.tsomeTsige, 2018, 1), [
        for (var d = 26; d <= 30; d++) d,
      ]);
      expect(getFastingDays(FastingKeys.tsomeTsige, 2018, 2), [
        for (var d = 1; d <= 30; d++) d,
      ]);
      expect(getFastingDays(FastingKeys.tsomeTsige, 2018, 3), [
        for (var d = 1; d <= 6; d++) d,
      ]);
      final info = getFastingInfo(FastingKeys.tsomeTsige, 2018, {
        'lang': 'english',
      })!;
      expect(info['tags'], contains(HolidayTags.optional));
      expect(info['name'], 'Tsome Tsige (Fast of Flowers)');
    });
  });
}

bool _mapEq(dynamic a, Map<String, int> b) =>
    a is Map &&
    a['year'] == b['year'] &&
    a['month'] == b['month'] &&
    a['day'] == b['day'];
