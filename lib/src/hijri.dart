/// Hijri (Islamic) calendar support based on the Umm al-Qura calendar.
///
/// The same month table is embedded in every Kenat port, so all of them show
/// the same Hijri date for a given day. It covers 1 Muharram 1343 AH
/// (1 August 1924) to the end of 1500 AH (October 2077). Outside that range
/// the tabular (arithmetic) Islamic calendar is used.
///
/// The real start of a Hijri month depends on moon sighting and can differ
/// from Umm al-Qura by a day or two locally. Every function takes an optional
/// `adjustment` (-2..2): the number of days to shift the Hijri calendar by.
/// With `adjustment = -1` the Hijri date shown for a day is the previous
/// day's Umm al-Qura date (the month starts one day later).
library;

import 'conversions.dart';
import 'errors/error_handler.dart';

/// Hijri calendar functions (Umm al-Qura, tabular outside its range).
class Hijri {
  /// First Hijri year covered by the Umm al-Qura table.
  static const int ummAlQuraFirstYear = 1343;

  /// Last Hijri year covered by the Umm al-Qura table.
  static const int ummAlQuraLastYear = 1500;

  /// One digit per month from Muharram 1343 (1 August 1924) to Dhu al-Hijjah
  /// 1500: month length - 28 (so 1 = 29 days, 2 = 30 days; a few early months
  /// are 28 or 31 days long).
  static const String ummAlQuraMonthLengths =
      '212212220222112121212121212131202212112212211221112212212211212121221130212121222032121211212212'
      '212121112212212121212121212212122112121212212121212121212212112121221121212121212122221211211221'
      '222121121121212121212122212121212121212121212121212121212122212121202221212121212122212121212121'
      '212121212121212121212122212121221221212121212121212112121222121212112122121212121212212121221122'
      '212121211221121122212121211212122122212121212121121212121212212121212121212212112121212212211212'
      '121221212121212121212121212211212221221121212122112121212122122121212121212121212122212121221211'
      '212121212122112121212122212111212122212121211221212212112121212221211212121221212121212121221212'
      '121212121221221211212122121212112121222121211212122212121121122122212112112212212121212121212212'
      '121212121212212121211212212212121121212221212112121221221211211221222121121122122122112112122212'
      '121211212212212121211212212122121211212122212121121212212212121121222212112111222212211211122212'
      '212121121212212212112121212212122121121212212212112121221221211211222122121121122122122112121212'
      '122121212112122212121211212212212121121212212211212121212212121212121212212211212112212221121121'
      '212221212112121222121211212122122121121212122121212121212122121221121212122212112112122212211211'
      '212221212121121221221212112121221221212112121221221211212121222121121212122211212121122212121212'
      '112212122121211212122212121121122122212112112212221211211221221212121122121221212121212121212212'
      '121121221221212112121222121211211222212121121212212212112121212212121212112212212211211221212221'
      '121121221221212121121221212212112121221221211212121222121121121222122112112122122211211212212212'
      '121121212212122112121212122122121121212212212112112212221211211221221221121122121222112121212122'
      '121212112122122121211212122212121121212212212112121212212122112121212212211212112212221121121212'
      '221212112121222121211212122122112121212122121212121212121221221121121222';

  /// Hijri month names in English, Amharic and Arabic.
  static const Map<String, List<String>> monthNames = {
    'english': [
      'Muharram',
      'Safar',
      "Rabi' al-Awwal",
      "Rabi' al-Thani",
      'Jumada al-Ula',
      'Jumada al-Akhirah',
      'Rajab',
      "Sha'ban",
      'Ramadan',
      'Shawwal',
      "Dhu al-Qa'dah",
      'Dhu al-Hijjah',
    ],
    'amharic': [
      'ሙሐረም',
      'ሰፈር',
      'ረቢዑል አወል',
      'ረቢዑል አኺር',
      'ጁማደል ኡላ',
      'ጁማደል አኺራ',
      'ረጀብ',
      'ሻዕባን',
      'ረመዳን',
      'ሸዋል',
      'ዙልቂዕዳ',
      'ዙልሒጃ',
    ],
    'arabic': [
      'محرم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ],
  };

  // JDN of the first day of each Umm al-Qura month, plus the day after the last.
  static final List<int> _monthStarts = _buildMonthStarts();

  static List<int> _buildMonthStarts() {
    // 1 August 1924 (1 Muharram 1343).
    var jdn = _jdnFromDate(DateTime.utc(1924, 8, 1));
    final starts = <int>[];
    for (final unit in ummAlQuraMonthLengths.codeUnits) {
      starts.add(jdn);
      jdn += 28 + (unit - 0x30);
    }
    starts.add(jdn);
    return starts;
  }

  // Tabular (civil) Islamic calendar, used outside the Umm al-Qura range.
  static const int _tabularEpoch = 1948440; // JDN of 1 Muharram 1 AH

  static const int _unixEpochJdn = 2440588; // JDN of 1970-01-01

  static int _jdnFromDate(DateTime date) =>
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(1970, 1, 1)).inDays +
      _unixEpochJdn;

  static DateTime _dateFromJdn(int jdn) =>
      DateTime.utc(1970, 1, 1 + jdn - _unixEpochJdn);

  /// Floor division that rounds toward negative infinity, like Python's `//`.
  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }

  static int _tabularToJdn(int year, int month, int day) =>
      day +
      _floorDiv(59 * (month - 1) + 1, 2) +
      354 * (year - 1) +
      _floorDiv(3 + 11 * year, 30) +
      _tabularEpoch -
      1;

  static List<int> _tabularFromJdn(int jdn) {
    final year = _floorDiv(30 * (jdn - _tabularEpoch) + 10646, 10631);
    // ceil(2 * (jdn - 29 - start of year) / 59) + 1, clamped to 1..12
    final x = jdn - 29 - _tabularToJdn(year, 1, 1);
    var month = -_floorDiv(-x * 2, 59) + 1;
    if (month > 12) month = 12;
    if (month < 1) month = 1;
    final day = jdn - _tabularToJdn(year, month, 1) + 1;
    return [year, month, day];
  }

  static bool _inUmmAlQura(int year) =>
      year >= ummAlQuraFirstYear && year <= ummAlQuraLastYear;

  /// Throws [InvalidInputTypeError] unless [adjustment] is an integer from
  /// -2 to 2.
  static void validateAdjustment(dynamic adjustment) {
    if (adjustment is! int || adjustment < -2 || adjustment > 2) {
      throw InvalidInputTypeError(
        'hijri',
        'adjustment',
        'integer from -2 to 2',
        adjustment,
      );
    }
  }

  /// Number of days (29 or 30) in a Hijri month.
  static int monthLength(int year, int month) {
    if (_inUmmAlQura(year)) {
      final unit = ummAlQuraMonthLengths.codeUnitAt(
        (year - ummAlQuraFirstYear) * 12 + month - 1,
      );
      return 28 + (unit - 0x30);
    }
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    return _tabularToJdn(nextYear, nextMonth, 1) -
        _tabularToJdn(year, month, 1);
  }

  static Map<String, int> _hijriFromJdn(int jdn) {
    if (jdn >= _monthStarts.first && jdn < _monthStarts.last) {
      // Last month start <= jdn.
      var lo = 0;
      var hi = _monthStarts.length - 2;
      while (lo < hi) {
        final mid = (lo + hi + 1) ~/ 2;
        if (_monthStarts[mid] <= jdn) {
          lo = mid;
        } else {
          hi = mid - 1;
        }
      }
      return {
        'year': ummAlQuraFirstYear + lo ~/ 12,
        'month': lo % 12 + 1,
        'day': jdn - _monthStarts[lo] + 1,
      };
    }
    final t = _tabularFromJdn(jdn);
    return {'year': t[0], 'month': t[1], 'day': t[2]};
  }

  static int _jdnFromHijri(int year, int month, int day) {
    if (_inUmmAlQura(year)) {
      return _monthStarts[(year - ummAlQuraFirstYear) * 12 + month - 1] +
          day -
          1;
    }
    return _tabularToJdn(year, month, day);
  }

  /// Hijri date `{year, month, day}` of a Gregorian date.
  static Map<String, int> gregorianToHijri(
    DateTime date, [
    dynamic adjustment = 0,
  ]) {
    validateAdjustment(adjustment);
    return _hijriFromJdn(_jdnFromDate(date) + (adjustment as int));
  }

  /// Gregorian date (UTC [DateTime]) of a Hijri date.
  ///
  /// Throws [KenatError] for an invalid Hijri date (year < 1, month not
  /// 1..12, or day beyond the month's length).
  static DateTime hijriToGregorian(
    int year,
    int month,
    int day, [
    dynamic adjustment = 0,
  ]) {
    validateAdjustment(adjustment);
    if (year < 1 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > monthLength(year, month)) {
      throw KenatError('Invalid Hijri date: $year/$month/$day');
    }
    return _dateFromJdn(_jdnFromHijri(year, month, day) - (adjustment as int));
  }

  /// Hijri date `{year, month, day}` of an Ethiopian date.
  static Map<String, int> toHijri(
    int ethYear,
    int ethMonth,
    int ethDay, [
    dynamic adjustment = 0,
  ]) {
    return gregorianToHijri(
      Conversions.toGCDate(ethYear, ethMonth, ethDay),
      adjustment,
    );
  }

  /// Ethiopian date `{year, month, day}` of a Hijri date.
  static Map<String, int> fromHijri(
    int hYear,
    int hMonth,
    int hDay, [
    dynamic adjustment = 0,
  ]) {
    final g = hijriToGregorian(hYear, hMonth, hDay, adjustment);
    return Conversions.toEC(g.year, g.month, g.day);
  }

  /// Name of a Hijri month (1-12) in 'english', 'amharic' or 'arabic'.
  static String monthName(int month, [String lang = 'english']) {
    final names = monthNames[lang] ?? monthNames['english']!;
    return names[month - 1];
  }

  /// Formats a Hijri date, e.g. '1 Ramadan 1447 AH' (english),
  /// 'ረመዳን 1 1447' (amharic) or '1 رمضان 1447 هـ' (arabic).
  static String format(Map<String, dynamic> hijri, [String lang = 'english']) {
    final name = monthName(hijri['month'] as int, lang);
    if (lang == 'amharic') return '$name ${hijri['day']} ${hijri['year']}';
    if (lang == 'arabic') return '${hijri['day']} $name ${hijri['year']} هـ';
    return '${hijri['day']} $name ${hijri['year']} AH';
  }
}

/// Hijri month names in English, Amharic and Arabic.
const Map<String, List<String>> hijriMonthNames = Hijri.monthNames;

/// Hijri date `{year, month, day}` of an Ethiopian date (Umm al-Qura, shifted
/// by [adjustment] days, -2..2).
Map<String, int> toHijri(
  int ethYear,
  int ethMonth,
  int ethDay, [
  dynamic adjustment = 0,
]) => Hijri.toHijri(ethYear, ethMonth, ethDay, adjustment);

/// Ethiopian date `{year, month, day}` of a Hijri date.
Map<String, int> fromHijri(
  int hYear,
  int hMonth,
  int hDay, [
  dynamic adjustment = 0,
]) => Hijri.fromHijri(hYear, hMonth, hDay, adjustment);

/// Hijri date `{year, month, day}` of a Gregorian date. (The older
/// [gregorianToHijri] returns `{hijriYear, hijriMonth, hijriDay}`.)
Map<String, int> gregorianToHijriDate(
  DateTime date, [
  dynamic adjustment = 0,
]) => Hijri.gregorianToHijri(date, adjustment);

/// Gregorian date of a Hijri date. (The older [hijriToGregorian] only looks
/// within one Gregorian year.)
DateTime hijriToGregorianDate(
  int year,
  int month,
  int day, [
  dynamic adjustment = 0,
]) => Hijri.hijriToGregorian(year, month, day, adjustment);

/// Number of days (29 or 30) in a Hijri month.
int hijriMonthLength(int year, int month) => Hijri.monthLength(year, month);

/// Name of a Hijri month (1-12) in 'english', 'amharic' or 'arabic'.
String hijriMonthName(int month, [String lang = 'english']) =>
    Hijri.monthName(month, lang);

/// Formats a Hijri date, e.g. '1 Ramadan 1447 AH'.
String formatHijri(Map<String, dynamic> hijri, [String lang = 'english']) =>
    Hijri.format(hijri, lang);
