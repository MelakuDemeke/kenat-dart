## Unreleased

* Islamic holidays (Eid al-Fitr, Eid al-Adha, Moulid) now use the dates Ethiopia actually observed for 2018-2025 (new `ConfirmedIslamicHolidays` table) instead of the tabular calculation, which could be a day off (e.g. Eid al-Adha 2016 E.C. is Sene 9 / June 16, 2024, not Sene 10). Dates in other years are still calculated and carry the new `HolidayTags.estimated` tag. This applies to `getHoliday`, `getHolidaysInMonth`, `getHolidaysForYear`, `isHoliday` and `distanceToHoliday`.
* Ramadan (`FastingKeys.ramadan`) now ends the day before the observed Eid al-Fitr when that date is known (2016 E.C.: Megabit 2 to Miazia 1).
* Added the Downfall of the Derg holiday (`dergDownfall`, Ginbot 20 / May 28). It was a public holiday from 1992 until Proclamation No. 1334/2024, so it is only returned for Ethiopian years 1984-2016.
* The weekly Wednesday/Friday fast (`isTsomeDihnetFastDay`) is no longer kept on Genna or Timket.
* The Tsome Nebiyat description now says the fast ends on the eve of Genna (Tahsas 28, or Tahsas 27 in the year after a leap year).
* `toEC` is no longer limited to 1900-2100: it accepts any valid Gregorian date from the start of the Ethiopian era onward (e.g. `toEC(1800, 1, 1)` is Tahsas 24, 1792). Invalid dates and dates before the era still throw `InvalidGregorianDateError`.
* Fixed `Kenat.distanceToHoliday()` crashing with a `StateError` for holidays with no occurrence near today (e.g. `dergDownfall`). It now searches up to 200 years away, `direction: 'auto'` picks the closer occurrence that exists, and it throws `KenatError` when there is none (`UnknownHolidayError` for an unknown key). A new `today` option sets the reference date.
* Added the Hijri (Islamic) calendar, based on the Umm al-Qura calendar (1343-1500 AH, 1924-2077; the tabular Islamic calendar outside that range). The month table is the same in every Kenat port. New `Hijri` class and functions `toHijri`, `fromHijri`, `gregorianToHijriDate`, `hijriToGregorianDate`, `hijriMonthLength`, `hijriMonthName`, `formatHijri` and `hijriMonthNames` (English, Amharic, Arabic). Each takes an optional adjustment of -2..2 days for local moon sighting. The existing `getHijriYear`, `gregorianToHijri` and `hijriToGregorian` helpers keep their signatures and now use Umm al-Qura too.
* Islamic holidays and Ramadan are now calculated with Umm al-Qura instead of the tabular calendar (confirmed Ethiopian dates still win). `findHijriMonthRanges` takes an optional adjustment.
* Added `getIslamicObservances(ethYear, [ethMonth, options])`: Islamic New Year, Tasu'a, Ashura, Isra and Mi'raj, Mid-Sha'ban, Ramadan start and end, Laylat al-Qadr, six days of Shawwal (start/end), first ten of Dhul Hijjah (start/end), Day of Arafah, and Sunnah fasts (Mondays/Thursdays, Ayyam al-Bid), skipping Ramadan, Eid and the days of Tashriq. New tags `HolidayTags.observance` and `HolidayTags.sunnahFast`.
* `MonthGrid`: in `mode: 'muslim'` (or with `showHijri: true`) every day has a `hijri` date and the grid has `hijriMonths`, the Hijri months the Ethiopian month spans. Muslim mode also lists the observances. New `hijriAdjustment` option (-2..2) moves the Hijri labels and estimated Islamic holidays; invalid values throw `InvalidGridConfigError`.
* Orthodox fasts: added Gahad, the eves of Timket (`FastingKeys.gahad`) and Genna (`FastingKeys.gahadGenna`), kept every year. Filseta now runs Nehase 1-15 (the feast is Nehase 16). Added Great Lent's parts `tsomeHirkal` (8 days), `tsomeArba` (40) and `himamat` (7), and the optional `tsomeTsige` (Meskerem 26 to Hidar 6, tagged with the new `HolidayTags.optional`). The weekly Wednesday/Friday fast is also not kept on Meskel.
* Added `test/fixtures/reference-data.json`, expected values shared by every Kenat port, and a test that checks this port against it.

## 2.0.5

* Fixed the Great Lent (Abiy Tsome) fasting period ending on Siklet (Good Friday), which made it 54 days. It now runs through the Saturday before Fasika, the full 55 days (e.g. 2016 E.C.: Megabit 2 to Miazia 26).
* Fixed `toArabic` adding ፼ groups instead of multiplying them, so `toArabic('፼፼')` returned 20000 instead of 100000000 and large numbers did not round-trip through `toGeez`.

## 2.0.4

* Fixed `Kenat.distanceToHoliday()` with `direction: 'past'` measuring to the holiday a year too early, which also made `direction: 'auto'` pick the next occurrence when the last one was closer. It now uses the most recent occurrence (e.g. four days after Enkutatash, `past` returns 4 days instead of 369).

## 2.0.3

* Fixed Genna (Ethiopian Christmas) being a day late in the year after an Ethiopian leap year. Genna is always on January 7, so in those years it falls on Tahsas 28, not Tahsas 29 (e.g. 2016 E.C.: January 7, 2024).

## 2.0.2

* Docs: new README banner.

## 2.0.1

* Fixed `toGC` (and the Ethiopian New Year helpers) being off by a day for Ethiopian years outside 1892-2091. The Ethiopian leap cycle has no century exception, so Meskerem 1 is now counted from a fixed anchor instead of the Gregorian leap rule. `getEthiopianNewYearForGregorian` also no longer returns Sept 11 when the date is Sept 12 (e.g. 2023).

## 2.0.0

* Rewrote the Orthodox saints data model to match the upstream `nigs.json` schema exactly (day-keyed, flat entries), fixing MonthGrid so Christian-mode calendars correctly gate saints by `negs`/`showAllSaints` instead of always showing every saint.
* Fixed `MonthGrid`'s `weekStart` default (Sunday → Monday, matching the JS/TS reference) and made an invalid `weekdayLang` throw `InvalidGridConfigError` instead of silently defaulting.
* Fixed `KenatError.toJson()`'s `type` field, which previously always reported `'KenatError'` regardless of the actual error subclass.
* Fixed the broken `gregorianToHijri` stub, which previously returned nonsense values.
* Added the distance-to-date API: `distanceTo`, `distanceFromToday`, `Kenat.distanceToHoliday`, `Kenat.formatDistance`, `Kenat.generateDateRange`.
* Added Gregorian-calendar rendering: `calendar: 'gregorian'` support in `format`/`getDate`/`toISOString`, plus `formatGregorianStandard/WithWeekday/WithTime` and `toGregorianISODateString`.
* Added static `Kenat.getStaticMonthCalendar`/`Kenat.getYearCalendar`, and a console `printThisMonth()` (backed by a new render module).
* Added `getDate`, `isSameMonth`, `isSameYear`, `toJson`, `isHoliday`, and `startOf`/`endOf('year')`.
* Fixed `setTime` to always return a new instance instead of mutating in place, and corrected `startOf('day')`'s time value.
* Corrected the Ramadan fasting description text and removed an undocumented Islamic-holiday-date fallback that had no basis in the reference implementation.

## 1.0.1

* Added `example/` folder to improve pub.dev score.
* Shortened pubspec description to comply with pub.dev limits.

## 1.0.0

* Initial release of the Kenat Ethiopian calendar library for Dart.
* Full Ethiopian ↔ Gregorian date conversion support.
* Holiday calculations: fixed public/state holidays, movable Christian feasts, and Islamic holidays (Eid al-Fitr, Eid al-Adha, Moulid).
* Fasting period calculations: Abiy Tsome, Nineveh, Filseta, Tsome Hawaryat, Tsome Dihenet, Ramadan.
* Bahire Hasab system for computing movable feasts from Ethiopian ecclesiastical calendar.
* Ethiopian time system (12-hour day/night period) with conversions to/from Gregorian.
* Ge'ez (Ethiopic) numeral conversions in both directions.
* Date arithmetic: add/subtract days, months, and years; diff calculations.
* Calendar month grid generation with holiday and saint data overlay.
* Orthodox Saints (Hagiography) data for all months.
* Multiple date formatting options: standard, Geez, with weekday, with time, short, and ISO-like.
* Comprehensive error handling with descriptive error types.
* 12 test suites covering all core modules.
