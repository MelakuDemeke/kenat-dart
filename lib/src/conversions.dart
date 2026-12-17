/// Date conversion functions between Ethiopian and Gregorian calendars
/// Also includes Islamic/Hijri calendar conversions
library;

import 'errors/error_handler.dart';
import 'hijri.dart';
import 'utils.dart';

/// Ethiopian to Gregorian and Gregorian to Ethiopian date conversion functions
class Conversions {
  /// Validates that all provided date parts are numbers.
  ///
  /// [funcName] - The name of the function being validated.
  /// [dateParts] - A map where keys are param names and values are the inputs.
  ///
  /// Throws [InvalidInputTypeError] if any value is not a number.
  static void _validateNumericInputs(
    String funcName,
    Map<String, dynamic> dateParts,
  ) {
    for (final entry in dateParts.entries) {
      final name = entry.key;
      final value = entry.value;
      if (value is! num) {
        throw InvalidInputTypeError(funcName, name, 'number', value);
      }
    }
  }

  /// Converts an Ethiopian date to its corresponding Gregorian date.
  ///
  /// [ethYear] - The Ethiopian year.
  /// [ethMonth] - The Ethiopian month (1-13).
  /// [ethDay] - The Ethiopian day of the month.
  ///
  /// Returns a map with year, month, and day keys.
  /// Throws [InvalidInputTypeError] If any input is not a number.
  /// Throws [InvalidEthiopianDateError] If the provided Ethiopian date is invalid.
  static Map<String, int> toGC(int ethYear, int ethMonth, int ethDay) {
    // 1. Validate input types first
    _validateNumericInputs('toGC', {
      'ethYear': ethYear,
      'ethMonth': ethMonth,
      'ethDay': ethDay,
    });

    // 2. Validate date range
    if (ethMonth < 1 || ethMonth > 13) {
      throw InvalidEthiopianDateError(ethYear, ethMonth, ethDay);
    }
    final maxDay = ethMonth == 13 ? (isEthiopianLeapYear(ethYear) ? 6 : 5) : 30;
    if (ethDay < 1 || ethDay > maxDay) {
      throw InvalidEthiopianDateError(ethYear, ethMonth, ethDay);
    }

    // 3. Perform conversion
    final newYear = getGregorianDateOfEthiopianNewYear(ethYear);
    final daysSinceNewYear = (ethMonth - 1) * 30 + ethDay - 1;
    final newYearDOY = dayOfYear(
      newYear['gregorianYear']!,
      newYear['month']!,
      newYear['day']!,
    );
    int gregorianDOY = newYearDOY + daysSinceNewYear;
    int gregorianYear = newYear['gregorianYear']!;
    final yearLength = isGregorianLeapYear(gregorianYear) ? 366 : 365;

    if (gregorianDOY > yearLength) {
      gregorianDOY -= yearLength;
      gregorianYear += 1;
    }

    final monthDay = monthDayFromDayOfYear(gregorianYear, gregorianDOY);
    return {
      'year': gregorianYear,
      'month': monthDay['month']!,
      'day': monthDay['day']!,
    };
  }

  /// Converts a Gregorian date to the Ethiopian calendar (EC) date.
  ///
  /// [gYear] - The Gregorian year (e.g., 2024).
  /// [gMonth] - The Gregorian month (1-12).
  /// [gDay] - The Gregorian day of the month (1-31).
  ///
  /// Returns a map with year, month, and day keys.
  /// Throws [InvalidInputTypeError] If any input is not a number.
  /// Throws [InvalidGregorianDateError] If the input date is invalid or falls
  /// before the start of the Ethiopian era.
  static Map<String, int> toEC(int gYear, int gMonth, int gDay) {
    // 1. Validate input types first
    _validateNumericInputs('toEC', {
      'gYear': gYear,
      'gMonth': gMonth,
      'gDay': gDay,
    });

    // 2. Validate the date. Any valid Gregorian date works: the Ethiopian
    //    calendar is counted from a fixed anchor, so there is no 1900-2100
    //    limit. Dates before the Ethiopian era (year 1) are rejected below.
    bool isValidDate(int y, int m, int d) {
      try {
        final date = DateTime.utc(y, m, d);
        return date.year == y && date.month == m && date.day == d;
      } catch (e) {
        return false;
      }
    }

    if (!isValidDate(gYear, gMonth, gDay)) {
      throw InvalidGregorianDateError(gYear, gMonth, gDay);
    }

    // 3. Perform conversion
    const oneDay = 86400000;
    const oneYear = 365 * oneDay;
    const fourYears = 1461 * oneDay;
    final baseDate = DateTime.utc(1971, 9, 12);
    final inputDate = DateTime.utc(gYear, gMonth, gDay);
    final diff =
        inputDate.millisecondsSinceEpoch - baseDate.millisecondsSinceEpoch;
    final fourYearCycles = (diff / fourYears).floor();
    int remainingYears = ((diff - fourYearCycles * fourYears) / oneYear)
        .floor();

    if (remainingYears == 4) remainingYears = 3;

    final remainingMonths =
        ((diff - fourYearCycles * fourYears - remainingYears * oneYear) /
                (30 * oneDay))
            .floor();

    final remainingDays =
        ((diff -
                    fourYearCycles * fourYears -
                    remainingYears * oneYear -
                    remainingMonths * 30 * oneDay) /
                oneDay)
            .floor();

    final ethYear = 1964 + fourYearCycles * 4 + remainingYears;
    final month = remainingMonths + 1;
    final day = remainingDays + 1;

    if (ethYear < 1) {
      // Before the start of the Ethiopian era.
      throw InvalidGregorianDateError(gYear, gMonth, gDay);
    }

    return {'year': ethYear, 'month': month, 'day': day};
  }

  /// Converts an Ethiopian date to a Gregorian Calendar DateTime object (UTC).
  ///
  /// [ethYear] - The Ethiopian year.
  /// [ethMonth] - The Ethiopian month (1-based).
  /// [ethDay] - The Ethiopian day.
  ///
  /// Returns a DateTime object representing the equivalent Gregorian date in UTC.
  static DateTime toGCDate(int ethYear, int ethMonth, int ethDay) {
    final gregorian = toGC(ethYear, ethMonth, ethDay);
    return DateTime.utc(
      gregorian['year']!,
      gregorian['month']!,
      gregorian['day']!,
    );
  }

  /// Converts a DateTime object to the Ethiopian Calendar (EC) date representation.
  ///
  /// [dateObj] - The DateTime object to convert.
  ///
  /// Returns the Ethiopian Calendar date, as returned by the `toEC` function.
  static Map<String, int> fromDateToEC(DateTime dateObj) {
    return toEC(dateObj.year, dateObj.month, dateObj.day);
  }
}

/// Islamic/Hijri calendar conversion functions
///
/// These older helpers are kept for compatibility. They now use the Umm
/// al-Qura calendar from [Hijri] (tabular Islamic calendar outside
/// 1343-1500 AH), the same table every Kenat port uses. For new code prefer
/// [Hijri], [toHijri], [fromHijri], [gregorianToHijriDate] and
/// [hijriToGregorianDate].
class IslamicConversions {
  /// Hijri year of a Gregorian date.
  static int getHijriYear(DateTime date) {
    return Hijri.gregorianToHijri(date)['year']!;
  }

  /// Converts a Hijri date to the corresponding Gregorian date within a given
  /// Gregorian year.
  ///
  /// [hYear] - Hijri year (e.g., 1445)
  /// [hMonth] - Hijri month (1–12)
  /// [hDay] - Hijri day (1–30)
  /// [gregorianYear] - The Gregorian year the date must fall in
  ///
  /// Returns the Gregorian date (UTC), or null if the Hijri date is invalid
  /// or does not fall in [gregorianYear].
  static DateTime? hijriToGregorian(
    int hYear,
    int hMonth,
    int hDay,
    int gregorianYear,
  ) {
    final DateTime date;
    try {
      date = Hijri.hijriToGregorian(hYear, hMonth, hDay);
    } on KenatError {
      return null;
    }
    return date.year == gregorianYear ? date : null;
  }

  /// Converts a Gregorian date to a Hijri date.
  ///
  /// [gregorianDate] - The Gregorian date to convert
  ///
  /// Returns a map with hijriYear, hijriMonth, and hijriDay.
  static Map<String, int> gregorianToHijri(DateTime gregorianDate) {
    final h = Hijri.gregorianToHijri(gregorianDate);
    return {
      'hijriYear': h['year']!,
      'hijriMonth': h['month']!,
      'hijriDay': h['day']!,
    };
  }
}

/// Convenience functions that match the original JavaScript API
/// These provide static access to the conversion functions

/// Converts an Ethiopian date to its corresponding Gregorian date.
Map<String, int> toGC(int ethYear, int ethMonth, int ethDay) {
  return Conversions.toGC(ethYear, ethMonth, ethDay);
}

/// Converts a Gregorian date to the Ethiopian calendar (EC) date.
Map<String, int> toEC(int gYear, int gMonth, int gDay) {
  return Conversions.toEC(gYear, gMonth, gDay);
}

/// Converts an Ethiopian date to a Gregorian Calendar DateTime object (UTC).
DateTime toGCDate(int ethYear, int ethMonth, int ethDay) {
  return Conversions.toGCDate(ethYear, ethMonth, ethDay);
}

/// Converts a DateTime object to the Ethiopian Calendar (EC) date representation.
Map<String, int> fromDateToEC(DateTime dateObj) {
  return Conversions.fromDateToEC(dateObj);
}

/// Get Hijri year from a Gregorian date
int getHijriYear(DateTime date) {
  return IslamicConversions.getHijriYear(date);
}

/// Converts a Hijri date to the corresponding Gregorian date within a given Gregorian year.
DateTime? hijriToGregorian(int hYear, int hMonth, int hDay, int gregorianYear) {
  return IslamicConversions.hijriToGregorian(
    hYear,
    hMonth,
    hDay,
    gregorianYear,
  );
}

/// Converts a Gregorian date to Hijri date
Map<String, int> gregorianToHijri(DateTime gregorianDate) {
  return IslamicConversions.gregorianToHijri(gregorianDate);
}
