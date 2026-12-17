/// Islamic observances for Muslim mode: notable days and nights, Ramadan's
/// start and end, the first ten days of Dhul Hijjah, and Sunnah (voluntary)
/// fast days.
///
/// Hijri dates come from the Umm al-Qura calendar ([Hijri]), shifted by the
/// optional `hijriAdjustment` (-2..2). Days tied to an Eid (end of Ramadan,
/// six days of Shawwal, Day of Arafah, first ten of Dhul Hijjah) follow the
/// Eid date Kenat reports, so they use Ethiopia's observed Eid when it is
/// known.
library;

import 'constants.dart';
import 'conversions.dart';
import 'hijri.dart';
import 'holidays.dart';
import 'utils.dart';

const List<String> _observance = [
  HolidayTags.muslim,
  HolidayTags.religious,
  HolidayTags.observance,
];
const List<String> _sunnah = [
  HolidayTags.muslim,
  HolidayTags.religious,
  HolidayTags.sunnahFast,
];
const List<String> _both = [
  HolidayTags.muslim,
  HolidayTags.religious,
  HolidayTags.observance,
  HolidayTags.sunnahFast,
];

/// Observances on a fixed Hijri date: 'month-day' -> (key, kind, tags).
const Map<String, List<Object>> _byHijriDate = {
  '1-1': ['islamicNewYear', 'day', _observance],
  '1-9': ['tasua', 'fast', _sunnah],
  '1-10': ['ashura', 'day', _both],
  '7-27': ['israMiraj', 'night', _observance],
  '8-15': ['midShaban', 'night', _observance],
  '9-1': ['ramadanStart', 'start', _observance],
  '9-27': ['laylatAlQadr', 'night', _observance],
};

/// Islamic observance calculations.
class IslamicObservances {
  static DateTime _utc(int y, int m, int d) => DateTime.utc(y, m, d);

  static DateTime _addDays(DateTime d, int days) =>
      DateTime.utc(d.year, d.month, d.day + days);

  /// Gregorian dates of an Eid (its Hijri month and day) for Ethiopian years [firstYear]..[lastYear].
  /// A calculated (unconfirmed) date moves with the Hijri adjustment.
  static List<DateTime> _eidDates(
    int hijriMonth,
    int hijriDay,
    int firstYear,
    int lastYear,
    int adjustment,
  ) {
    final dates = <DateTime>{};
    for (var year = firstYear; year <= lastYear; year++) {
      for (final o in HolidayCalculator.findAllIslamicOccurrences(
        year,
        hijriMonth,
        hijriDay,
      )) {
        final g = o['gregorian'] as Map;
        var date = _utc(g['year'] as int, g['month'] as int, g['day'] as int);
        if (o['confirmed'] != true) date = _addDays(date, -adjustment);
        dates.add(date);
      }
    }
    return dates.toList()..sort();
  }

  static Map<String, dynamic> _entry(
    String key,
    String kind,
    List<String> tags,
    DateTime date,
    String lang,
    int adjustment,
  ) {
    final info = IslamicObservanceInfo.info[key]!;
    return {
      'key': key,
      'kind': kind,
      'name': info['name']![lang] ?? info['name']!['english'],
      'description':
          info['description']![lang] ?? info['description']!['english'],
      'tags': List<String>.from(tags),
      'ethiopian': Conversions.toEC(date.year, date.month, date.day),
      'gregorian': {'year': date.year, 'month': date.month, 'day': date.day},
      'hijri': Hijri.gregorianToHijri(date, adjustment),
    };
  }

  /// Islamic observances in an Ethiopian year, or in one month of it.
  ///
  /// [ethYear] - Ethiopian year.
  /// [ethMonth] - Ethiopian month (1-13), or null for the whole year.
  /// [options] - `lang` ('amharic' (default) or 'english') and
  ///   `hijriAdjustment` (-2..2, default 0; see [Hijri]).
  ///
  /// Returns entries sorted by date (then key). Each has 'key', 'kind'
  /// ('day', 'night', 'fast', 'start' or 'end'), 'name', 'description',
  /// 'tags', 'ethiopian', 'gregorian' and 'hijri'. Sunnah fast days carry the
  /// 'sunnah-fast' tag; notable days, nights and period markers carry
  /// 'observance'. Sunnah fasts are not marked in Ramadan, on Eid al-Fitr, or
  /// on Eid al-Adha and the days of Tashriq.
  static List<Map<String, dynamic>> getIslamicObservances(
    dynamic ethYear, [
    dynamic ethMonth,
    Map<String, dynamic>? options,
  ]) {
    validateNumericInputs('getIslamicObservances', {'ethYear': ethYear});
    final int year = ethYear;
    options ??= {};
    final String lang = options['lang'] ?? 'amharic';
    final dynamic adjustmentInput = options['hijriAdjustment'] ?? 0;

    final DateTime start;
    final DateTime end;
    if (ethMonth == null) {
      start = Conversions.toGCDate(year, 1, 1);
      end = _addDays(Conversions.toGCDate(year + 1, 1, 1), -1);
    } else {
      validateNumericInputs('getIslamicObservances', {'ethMonth': ethMonth});
      start = Conversions.toGCDate(year, ethMonth as int, 1);
      end = _addDays(
        start,
        EthiopianCalendarUtils.getEthiopianDaysInMonth(year, ethMonth) - 1,
      );
    }
    Hijri.validateAdjustment(adjustmentInput);
    final int adjustment = adjustmentInput;

    final found = <String, Map<String, dynamic>>{}; // 'date|key' -> entry
    final foundDates = <String, DateTime>{};

    void add(String key, String kind, List<String> tags, DateTime date) {
      if (date.isBefore(start) || date.isAfter(end)) return;
      final id = '${date.toIso8601String()}|$key';
      found[id] = _entry(key, kind, tags, date, lang, adjustment);
      foundDates[id] = date;
    }

    // Days that depend on an Eid follow Kenat's Eid dates.
    final noSunnahFast = <DateTime>{};
    for (final eid in _eidDates(10, 1, year - 1, year + 1, adjustment)) {
      add('ramadanEnd', 'end', _observance, _addDays(eid, -1));
      add('shawwalSixStart', 'start', _sunnah, _addDays(eid, 1));
      add('shawwalSixEnd', 'end', _sunnah, _addDays(eid, 6));
      noSunnahFast.add(eid);
    }
    for (final eid in _eidDates(12, 10, year - 1, year + 1, adjustment)) {
      add('dhulHijjahStart', 'start', _observance, _addDays(eid, -9));
      add('arafah', 'day', _both, _addDays(eid, -1));
      add('dhulHijjahEnd', 'end', _observance, eid);
      // Eid al-Adha and the three days of Tashriq are not fast days.
      for (var i = 0; i < 4; i++) {
        noSunnahFast.add(_addDays(eid, i));
      }
    }

    for (var day = start; !day.isAfter(end); day = _addDays(day, 1)) {
      final h = Hijri.gregorianToHijri(day, adjustment);
      final fixed = _byHijriDate['${h['month']}-${h['day']}'];
      if (fixed != null) {
        add(
          fixed[0] as String,
          fixed[1] as String,
          fixed[2] as List<String>,
          day,
        );
      }
      // Ramadan is an obligatory fast, so Sunnah fasts are not marked in it.
      if (h['month'] != 9 && !noSunnahFast.contains(day)) {
        if (h['day'] == 13 || h['day'] == 14 || h['day'] == 15) {
          add('ayyamAlBid', 'fast', _sunnah, day);
        }
        if (day.weekday == DateTime.monday ||
            day.weekday == DateTime.thursday) {
          add('mondayThursdayFast', 'fast', _sunnah, day);
        }
      }
    }

    final ids = found.keys.toList()
      ..sort((a, b) {
        final byDate = foundDates[a]!.compareTo(foundDates[b]!);
        if (byDate != 0) return byDate;
        return a.split('|')[1].compareTo(b.split('|')[1]);
      });
    return [for (final id in ids) found[id]!];
  }
}

/// Islamic observances in an Ethiopian year, or in one month of it (see
/// [IslamicObservances.getIslamicObservances]).
List<Map<String, dynamic>> getIslamicObservances(
  dynamic ethYear, [
  dynamic ethMonth,
  Map<String, dynamic>? options,
]) {
  return IslamicObservances.getIslamicObservances(ethYear, ethMonth, options);
}
