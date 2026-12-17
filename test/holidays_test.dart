import 'package:test/test.dart';

import 'package:kenat/src/holidays.dart';
import 'package:kenat/src/conversions.dart';
import 'package:kenat/src/bahire_hasab.dart';
import 'package:kenat/src/constants.dart';
import 'package:kenat/src/errors/error_handler.dart';

void main() {
  group('Holiday Calculation', () {
    group('getHolidaysInMonth', () {
      test('should return fixed and movable holidays for a given month', () {
        final holidays = getHolidaysInMonth(2016, 1);
        final holidayKeys = holidays.map((h) => h['key']).toList();

        expect(holidayKeys, contains('enkutatash'));
        expect(holidayKeys, contains('meskel'));
      });

      test(
        'should correctly calculate and include movable Christian holidays',
        () {
          final holidays = getHolidaysInMonth(2016, 8);
          final fasikaList = holidays
              .where((h) => h['key'] == 'fasika')
              .toList();
          final sikletList = holidays
              .where((h) => h['key'] == 'siklet')
              .toList();

          expect(fasikaList, isNotEmpty);
          final fasika = fasikaList.first;
          expect(fasika['ethiopian']['day'], 27);

          expect(sikletList, isNotEmpty);
          final siklet = sikletList.first;
          expect(siklet['ethiopian']['day'], 25);
        },
      );
    });

    group('getMovableHoliday (Bahire Hasab)', () {
      test(
        'should return correct Fasika (Tinsaye) date for Ethiopian years 2012 to 2016',
        () {
          expect(getMovableHoliday('TINSAYE', 2012), {
            'year': 2012,
            'month': 8,
            'day': 11,
          });
          expect(getMovableHoliday('TINSAYE', 2013), {
            'year': 2013,
            'month': 8,
            'day': 24,
          });
          expect(getMovableHoliday('TINSAYE', 2014), {
            'year': 2014,
            'month': 8,
            'day': 16,
          });
          expect(getMovableHoliday('TINSAYE', 2015), {
            'year': 2015,
            'month': 8,
            'day': 8,
          });
          expect(getMovableHoliday('TINSAYE', 2016), {
            'year': 2016,
            'month': 8,
            'day': 27,
          });
        },
      );

      test(
        'should return correct Siklet (Good Friday) date for Ethiopian years 2012 to 2016',
        () {
          expect(getMovableHoliday('SIKLET', 2012), {
            'year': 2012,
            'month': 8,
            'day': 9,
          });
          expect(getMovableHoliday('SIKLET', 2013), {
            'year': 2013,
            'month': 8,
            'day': 22,
          });
          expect(getMovableHoliday('SIKLET', 2014), {
            'year': 2014,
            'month': 8,
            'day': 14,
          });
          expect(getMovableHoliday('SIKLET', 2015), {
            'year': 2015,
            'month': 8,
            'day': 6,
          });
          expect(getMovableHoliday('SIKLET', 2016), {
            'year': 2016,
            'month': 8,
            'day': 25,
          });
        },
      );
    });

    group('Error Handling', () {
      test('getHolidaysInMonth should throw for invalid input types', () {
        final dyn1 = getHolidaysInMonth as dynamic;
        expect(() => dyn1('2016', 1), throwsA(isA<InvalidInputTypeError>()));
        expect(() => dyn1(2016, 'one'), throwsA(isA<InvalidInputTypeError>()));
      });

      test('getHolidaysInMonth should throw for out-of-range month', () {
        expect(
          () => getHolidaysInMonth(2016, 0),
          throwsA(isA<InvalidInputTypeError>()),
        );
        expect(
          () => getHolidaysInMonth(2016, 14),
          throwsA(isA<InvalidInputTypeError>()),
        );
      });

      test('getMovableHoliday should throw for invalid input type', () {
        final dyn = getMovableHoliday as dynamic;
        expect(
          () => dyn('TINSAYE', null),
          throwsA(isA<InvalidInputTypeError>()),
        );
        expect(
          () => dyn('TINSAYE', '2016'),
          throwsA(isA<InvalidInputTypeError>()),
        );
      });

      test('getMovableHoliday should throw for unknown holiday key', () {
        expect(
          () => getMovableHoliday('UNKNOWN_HOLIDAY', 2016),
          throwsA(isA<UnknownHolidayError>()),
        );
      });
    });

    group('Movable Muslim Holidays', () {
      test('should return correct date for Moulid in 2016', () {
        // Observed in Ethiopia on 27 September 2023 (confirmed date).
        final holiday = getHoliday('moulid', 2016);
        expect(holiday, isNotNull);
        expect(holiday!['ethiopian'], {'year': 2016, 'month': 1, 'day': 16});
        expect(holiday['tags'], isNot(contains(HolidayTags.estimated)));
      });

      test('should return correct date for Eid al-Fitr in 2016', () {
        // Observed in Ethiopia on 10 April 2024.
        final holiday = getHoliday('eidFitr', 2016);
        expect(holiday, isNotNull);
        expect(holiday!['ethiopian'], {'year': 2016, 'month': 8, 'day': 2});
        expect(holiday['tags'], isNot(contains(HolidayTags.estimated)));
      });

      test('should return correct date for Eid al-Adha in 2016', () {
        // Observed in Ethiopia on 16 June 2024 (the tabular calculation gives
        // a day later).
        final holiday = getHoliday('eidAdha', 2016);
        expect(holiday, isNotNull);
        expect(holiday!['ethiopian'], {'year': 2016, 'month': 10, 'day': 9});
        expect(holiday['tags'], isNot(contains(HolidayTags.estimated)));
      });
    });

    group('Genna (Ethiopian Christmas)', () {
      test('is on Tahsas 29 (January 7) in most years', () {
        final genna = getHoliday('gena', 2015)!;
        expect(genna['ethiopian'], {'year': 2015, 'month': 4, 'day': 29});
        expect(toGC(2015, 4, 29), {'year': 2023, 'month': 1, 'day': 7});
      });

      test('is on Tahsas 28 (January 7) in the year after a leap year', () {
        // 2015 E.C. has Pagume 6, so 2016 starts on September 12 and
        // Tahsas 29, 2016 is January 8, 2024. Genna was on January 7, 2024.
        final genna = getHoliday('gena', 2016)!;
        expect(genna['ethiopian'], {'year': 2016, 'month': 4, 'day': 28});
        expect(toGC(2016, 4, 28), {'year': 2024, 'month': 1, 'day': 7});
      });

      test('always falls on January 7 for 1900-2099', () {
        for (var year = 1893; year <= 2091; year++) {
          final e = getHoliday('gena', year)!['ethiopian'] as Map;
          expect(toGC(year, e['month'] as int, e['day'] as int),
              {'year': year + 8, 'month': 1, 'day': 7},
              reason: 'Genna $year');
        }
      });

      test('is listed under Tahsas 28 by getHolidaysInMonth in 2016', () {
        final genna =
            getHolidaysInMonth(2016, 4).firstWhere((h) => h['key'] == 'gena');
        expect(genna['ethiopian']['day'], 28);
      });
    });
  });

  group('public holiday tags', () {
    // Proclamation No. 1334/2024: 12 public holidays (days off); Martyrs' Day and Nations, Nationalities and Peoples' Day are memorial days only.
    test('the public filter returns exactly the 12 legal days off', () {
      final keys = getHolidaysForYear(2018, {'filter': 'public'})
          .map((h) => h['key'] as String)
          .toList()
        ..sort();
      expect(keys, equals(['enkutatash', 'meskel', 'gena', 'timket', 'adwa', 'labour', 'patriots', 'siklet', 'fasika', 'eidFitr', 'eidAdha', 'moulid']..sort()));
    });

    test('memorial days are not public', () {
      final keys = getHolidaysForYear(2018, {'filter': 'memorial'})
          .map((h) => h['key'] as String)
          .toList()
        ..sort();
      expect(keys, equals(['beherbehereseb', 'martyrsDay']));
    });
  });
}
