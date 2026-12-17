/// Calendar grid generation for months
/// Creates calendar grids with holidays, saints, and various display options
library;

import 'conversions.dart';
import 'holidays.dart';
import 'geez_converter.dart';
import 'constants.dart';
import 'utils.dart';
import 'errors/error_handler.dart';
import 'saints.dart';
import 'hijri.dart';
import 'observances.dart';

/// MonthGrid class for generating calendar grids
class MonthGrid {
  late int year;
  late int month;
  late int weekStart;
  late bool useGeez;
  late String weekdayLang;
  late List<String>? holidayFilter;
  late String? mode;
  late bool showAllSaints;

  /// Show the Hijri date next to each day. On by default in 'muslim' mode.
  late bool showHijri;

  /// Shift the Hijri calendar by -2..2 days to match local moon sighting (see
  /// [Hijri]). Also moves calculated (estimated) Islamic holidays.
  late int hijriAdjustment;

  /// Constructor for MonthGrid
  ///
  /// [config] - Configuration options for the grid.
  MonthGrid([Map<String, dynamic>? config]) {
    config ??= {};
    _validateConfig(config);

    final current = DateTime.now();
    final currentEthiopian = Conversions.toEC(
      current.year,
      current.month,
      current.day,
    );

    year = config['year'] ?? currentEthiopian['year']!;
    month = config['month'] ?? currentEthiopian['month']!;
    weekStart = config['weekStart'] ?? 1;
    useGeez = config['useGeez'] ?? false;
    weekdayLang = config['weekdayLang'] ?? 'amharic';
    holidayFilter = config['holidayFilter'];
    mode = config['mode'];
    showAllSaints = config['showAllSaints'] ?? false;
    showHijri = config['showHijri'] ?? (mode == 'muslim');
    hijriAdjustment = config['hijriAdjustment'] ?? 0;
  }

  /// Validates the configuration parameters
  void _validateConfig(Map<String, dynamic> config) {
    final year = config['year'];
    final month = config['month'];
    final weekStart = config['weekStart'];
    final weekdayLang = config['weekdayLang'];

    if ((year != null && month == null) || (year == null && month != null)) {
      throw InvalidGridConfigError(
        'If providing year or month, both must be provided.',
      );
    }
    if (year != null) {
      validateNumericInputs('MonthGrid.constructor', {'year': year});
    }
    if (month != null) {
      validateNumericInputs('MonthGrid.constructor', {'month': month});
    }
    if (weekStart != null) {
      validateNumericInputs('MonthGrid.constructor', {'weekStart': weekStart});
      if (weekStart < 0 || weekStart > 6) {
        throw InvalidGridConfigError(
          'Invalid weekStart value: $weekStart. Must be between 0 and 6.',
        );
      }
    }
    if (weekdayLang != null) {
      if (weekdayLang is! String ||
          !['amharic', 'english'].contains(weekdayLang)) {
        throw InvalidGridConfigError(
          'Invalid weekdayLang: "$weekdayLang". Must be one of [amharic, english].',
        );
      }
    }
    final adjustment = config['hijriAdjustment'];
    if (adjustment != null &&
        (adjustment is! int || adjustment < -2 || adjustment > 2)) {
      throw InvalidGridConfigError(
        'Invalid hijriAdjustment: $adjustment. Must be an integer from -2 to 2.',
      );
    }
    final showHijri = config['showHijri'];
    if (showHijri != null && showHijri is! bool) {
      throw InvalidGridConfigError(
        'Invalid showHijri: $showHijri. Must be a boolean.',
      );
    }
  }

  /// Creates a new MonthGrid instance and generates the grid
  static Map<String, dynamic> create([Map<String, dynamic>? config]) {
    final instance = MonthGrid(config);
    return instance.generate();
  }

  /// Generates the calendar grid
  Map<String, dynamic> generate() {
    final rawDays = _getRawDays();
    final holidays = _getFilteredHolidays();
    final saints = _getSaintsMap();
    final hijriMonths = <Map<String, dynamic>>[];
    final paddedDays = _mergeDays(rawDays, holidays, saints, hijriMonths);
    final headers = _getWeekdayHeaders();
    final monthName = _getLocalizedMonthName();
    final yearLabel = _getLocalizedYear();

    return {
      'headers': headers,
      'days': paddedDays,
      'year': yearLabel,
      'month': month,
      'monthName': monthName,
      // The Hijri months this Ethiopian month spans, e.g. Ramadan and Shawwal.
      if (showHijri) 'hijriMonths': hijriMonths,
      'up': () => up().generate(),
      'down': () => down().generate(),
    };
  }

  /// Gets raw days for the month
  List<Map<String, dynamic>> _getRawDays() {
    final daysInMonth = EthiopianCalendarUtils.getEthiopianDaysInMonth(
      year,
      month,
    );
    final days = <Map<String, dynamic>>[];

    for (int day = 1; day <= daysInMonth; day++) {
      final ethiopian = {'year': year, 'month': month, 'day': day};
      final gregorian = Conversions.toGC(year, month, day);
      days.add({'ethiopian': ethiopian, 'gregorian': gregorian});
    }

    return days;
  }

  /// Gets filtered holidays for the month
  List<Map<String, dynamic>> _getFilteredHolidays() {
    List<String>? filter = holidayFilter;
    if (mode == 'christian') filter = [HolidayTags.christian];
    if (mode == 'orthodox') filter = [HolidayTags.orthodox, HolidayTags.christian];
    if (mode == 'muslim') filter = [HolidayTags.muslim];
    if (mode == 'public') filter = [HolidayTags.public];

    if (hijriAdjustment == 0) {
      return HolidayCalculator.getHolidaysInMonth(year, month, {
        'lang': weekdayLang,
        'filter': filter,
      });
    }

    // With a Hijri adjustment, calculated Islamic holidays move by that many
    // days, so they can cross into this month from the months either side.
    final result = <Map<String, dynamic>>[];
    final neighbours = [
      month > 1 ? [year, month - 1] : [year - 1, 13],
      [year, month],
      month < 13 ? [year, month + 1] : [year + 1, 1],
    ];
    for (final ym in neighbours) {
      final holidays = HolidayCalculator.getHolidaysInMonth(ym[0], ym[1], {
        'lang': weekdayLang,
        'filter': filter,
      });
      for (var h in holidays) {
        final estimated = (h['tags'] as List? ?? const []).contains(
          HolidayTags.estimated,
        );
        if (estimated) {
          final g = h['gregorian'] as Map;
          final moved = DateTime.utc(
            g['year'] as int,
            g['month'] as int,
            (g['day'] as int) - hijriAdjustment,
          );
          h = {
            ...h,
            'gregorian': {
              'year': moved.year,
              'month': moved.month,
              'day': moved.day,
            },
            'ethiopian': Conversions.toEC(moved.year, moved.month, moved.day),
          };
        }
        if (h['ethiopian']['year'] == year &&
            h['ethiopian']['month'] == month) {
          result.add(h);
        } else if (ym[0] == year && ym[1] == month && !estimated) {
          result.add(h);
        }
      }
    }
    return result;
  }

  /// Gets saints map for the month
  Map<int, List<Map<String, dynamic>>> _getSaintsMap() {
    if (mode != 'christian' && mode != 'orthodox') return {};
    return OrthodoxSaints.getSaintsForMonth(month, weekdayLang, showAllSaints);
  }

  /// Merges days with holidays and saints
  List<Map<String, dynamic>?> _mergeDays(
    List<Map<String, dynamic>> rawDays,
    List<Map<String, dynamic>> holidaysList,
    Map<int, List<Map<String, dynamic>>> saintsMap, [
    List<Map<String, dynamic>>? hijriMonths,
  ]) {
    final today = DateTime.now();
    final todayEthiopian = Conversions.toEC(today.year, today.month, today.day);

    final labels = weekdayLang == 'english'
        ? DaysOfWeek.english
        : DaysOfWeek.amharic;
    final monthLabels = weekdayLang == 'english'
        ? MonthNames.english
        : MonthNames.amharic;

    final holidayMap = <String, List<Map<String, dynamic>>>{};
    for (final h in holidaysList) {
      final key =
          '${h['ethiopian']['year']}-${h['ethiopian']['month']}-${h['ethiopian']['day']}';
      holidayMap.putIfAbsent(key, () => []).add(h);
    }

    final observanceMap = <int, List<Map<String, dynamic>>>{};
    if (mode == 'muslim') {
      for (final o in IslamicObservances.getIslamicObservances(year, month, {
        'lang': weekdayLang,
        'hijriAdjustment': hijriAdjustment,
      })) {
        observanceMap.putIfAbsent(o['ethiopian']['day'], () => []).add(o);
      }
    }

    final mapped = rawDays.map((day) {
      final eth = day['ethiopian'];
      final greg = day['gregorian'];
      final weekday = getWeekday(eth['year']!, eth['month']!, eth['day']!);
      final key = '${eth['year']}-${eth['month']}-${eth['day']}';
      List<Map<String, dynamic>> holidays = holidayMap[key] ?? [];

      if (mode == 'christian' || mode == 'orthodox') {
        holidays = [...holidays, ...(saintsMap[eth['day']] ?? [])];
      }

      if (mode == 'muslim') {
        holidays = [...holidays, ...(observanceMap[eth['day']] ?? [])];
      }

      if (mode == 'muslim' && weekday == 5) {
        final j = Holidays.jummah;
        holidays.add({
          'key': 'jummah',
          'name': j.name[weekdayLang] ?? j.name['english'],
          'description': j.description[weekdayLang] ?? j.description['english'],
          'tags': [HolidayTags.religious, HolidayTags.muslim],
        });
      }

      Map<String, dynamic>? hijri;
      if (showHijri) {
        hijri = <String, dynamic>{
          ...Hijri.gregorianToHijri(
            DateTime.utc(greg['year']!, greg['month']!, greg['day']!),
            hijriAdjustment,
          ),
        };
        hijri['monthName'] = Hijri.monthName(hijri['month'], weekdayLang);
        if (hijriMonths != null &&
            (hijriMonths.isEmpty ||
                hijriMonths.last['year'] != hijri['year'] ||
                hijriMonths.last['month'] != hijri['month'])) {
          hijriMonths.add({
            'year': hijri['year'],
            'month': hijri['month'],
            'monthName': hijri['monthName'],
          });
        }
      }

      return {
        'ethiopian': {
          'year': useGeez ? toGeez(eth['year']) : eth['year'],
          'month': useGeez ? monthLabels[eth['month'] - 1] : eth['month'],
          'day': useGeez ? toGeez(eth['day']) : eth['day'],
        },
        'gregorian': greg,
        'weekday': weekday,
        'weekdayName': labels[weekday],
        'isToday':
            eth['year'] == todayEthiopian['year'] &&
            eth['month'] == todayEthiopian['month'] &&
            eth['day'] == todayEthiopian['day'],
        'holidays': holidays,
        if (hijri != null) 'hijri': hijri,
      };
    }).toList();

    // Add padding for proper calendar grid alignment
    final firstDayWeekday = mapped.isNotEmpty ? mapped.first['weekday'] : 0;
    final offset = ((firstDayWeekday - weekStart + 7) % 7);
    final padded = List<Map<String, dynamic>?>.filled(
      offset,
      null,
      growable: true,
    );
    padded.addAll(mapped);

    return padded;
  }

  /// Gets weekday headers
  List<String> _getWeekdayHeaders() {
    final labels = weekdayLang == 'english'
        ? DaysOfWeek.english
        : DaysOfWeek.amharic;
    final result = <String>[];
    result.addAll(labels.sublist(weekStart));
    result.addAll(labels.sublist(0, weekStart));
    return result;
  }

  /// Gets localized month name
  String _getLocalizedMonthName() {
    final labels = weekdayLang == 'english'
        ? MonthNames.english
        : MonthNames.amharic;
    return labels[month - 1];
  }

  /// Gets localized year
  String _getLocalizedYear() {
    return useGeez ? toGeez(year) : year.toString();
  }

  /// Moves to the next month
  MonthGrid up() {
    if (month == 13) {
      month = 1;
      year++;
    } else {
      month++;
    }
    return this;
  }

  /// Moves to the previous month
  MonthGrid down() {
    if (month == 1) {
      month = 13;
      year--;
    } else {
      month--;
    }
    return this;
  }
}

/// Convenience function to create a MonthGrid
Map<String, dynamic> createMonthGrid([Map<String, dynamic>? config]) {
  return MonthGrid.create(config);
}
