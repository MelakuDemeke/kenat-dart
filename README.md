# Kenat — Ethiopian Calendar for Dart 🗓️

![Kenat / ቀናት — Ethiopian calendar library for Dart & Flutter](assets/img/kenat-dart-banner.png)

[![pub package](https://img.shields.io/pub/v/kenat.svg)](https://pub.dev/packages/kenat)
[![Dart](https://img.shields.io/badge/Dart-%3E%3D3.0.0-blue)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

**Kenat** (ቀናት — "days" in Amharic) is a comprehensive pure-Dart library for the Ethiopian calendar system. It provides everything you need to work with Ethiopian dates, times, and cultural/religious data in your Dart or Flutter application.

---

## ✨ Features

- 🔄 **Date Conversions** — Seamless Ethiopian ↔ Gregorian conversions
- 📅 **Date Arithmetic** — Add/subtract days, months, and years; compute differences
- 📏 **Distance API** — Human-friendly "distance to date/holiday" breakdowns and strings
- 🕌🕍 **Holidays** — Fixed public holidays, movable Christian feasts, and Islamic holidays (Eid, Moulid)
- 🙏 **Fasting Periods** — Abiy Tsome, Nineveh, Filseta, Tsome Hawaryat, Tsome Nebiyat, Tsome Dihenet, Gahad, Ramadan
- 📖 **Bahire Hasab** — Full Ethiopian ecclesiastical computation system for movable feasts
- ⏰ **Ethiopian Time** — 12-hour day/night period system with Gregorian conversion
- 🔢 **Geez Numerals** — Convert Arabic ↔ Ethiopic (Geez) numerals
- 🗓️ **Calendar Grid** — Generate month/year grids with holiday and saint data overlays, `mode`-based filtering, and console printing
- 🏛️ **Orthodox Saints (Nigs)** — Monthly commemoration data sourced from the same `nigs.json` schema as the JS/TS library, gated by `negs`/`showAllSaints`
- 🌐 **Calendar Preference** — Render dates in Ethiopian or Gregorian on demand (`format`, `getDate`, `toISOString`)
- 🧾 **Serialization** — `toJson()` for clean `Kenat` → `Map`/JSON output
- 🌐 **Multilingual** — Amharic and English support throughout the API
- ⚠️ **Error Handling** — Descriptive, typed error classes (with `toJson()`) for all failure modes

---

## 📦 Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  kenat: ^1.0.0
```

Then run:

```bash
dart pub get
```

---

## 🚀 Quick Start

```dart
import 'package:kenat/kenat.dart';

void main() {
  // Today's Ethiopian date
  final today = Kenat.now();
  print(today.formatStandard());           // e.g. "ግንቦት 27 2016"
  print(today.formatStandard('english'));  // e.g. "Ginbot 27 2016"

  // Create from Ethiopian date
  final eth = Kenat.fromEthiopian(2016, 1, 1);
  print(eth.getGregorian());  // {year: 2023, month: 9, day: 11}

  // Create from Gregorian date
  final greg = Kenat.fromGregorian(2024, 5, 23);
  print(greg.getEthiopian()); // {year: 2016, month: 9, day: 15}
}
```

---

## 📖 API Reference

### `Kenat` — The Main Class

The primary class for all calendar operations. Can be constructed from a `DateTime`, an Ethiopian date map, or a date string.

#### Constructors & Factories

```dart
Kenat.now()                                      // Current date
Kenat.fromEthiopian(int year, int month, int day)
Kenat.fromGregorian(int year, int month, int day)
Kenat.fromString('2016/9/15')                    // "yyyy/mm/dd" or "yyyy-mm-dd"
```

#### Date Access

```dart
final d = Kenat.fromEthiopian(2016, 9, 15);

d.getEthiopian();  // {year: 2016, month: 9, day: 15}
d.getGregorian();  // {year: 2024, month: 5, day: 23}
d.getWeekday();    // 4  (0=Sunday … 6=Saturday)
d.getWeekdayName();         // "ሐሙስ" (Amharic)
d.getWeekdayName('english'); // "Thursday"
d.getDaysInMonth();  // 30
d.getDayOfYear();    // day number within the Ethiopian year
d.isLeapYear();      // false
d.isToday;           // bool
d.isWeekend;         // bool
```

#### Formatting

```dart
d.formatStandard();            // "ግንቦት 15 2016"
d.formatStandard('english');   // "Ginbot 15 2016"
d.formatInGeez();              // "ግንቦት ፲፭ ፳፻፲፮"
d.formatWithWeekday();         // "ሐሙስ, ግንቦት 15 2016"
d.formatWithWeekday('english', true); // with Geez numerals
d.formatShort();               // "2016/09/15"
d.toISODateString();           // "2016-09-15"

// Unified format() supports lang, showWeekday, useGeez, includeTime, and calendar
d.format(lang: 'english', showWeekday: true, includeTime: true);
```

#### Calendar Preference (Ethiopian / Gregorian)

If your app lets users choose between the Ethiopian and Gregorian calendar, pass `calendar: 'gregorian'` to `format()`, `getDate()`, or `toISOString()` instead of branching at every call site:

```dart
final date = Kenat('2016/1/1');
const userPref = 'gregorian'; // e.g. from a user setting

date.format(calendar: userPref);      // → "September 12, 2023"
date.getDate(calendar: userPref);     // → {year: 2023, month: 9, day: 12}
date.toISOString(calendar: userPref); // → "2023-09-12T06:00" (standard ISO 8601)

date.format(); // → defaults to 'ethiopian': "መስከረም 1 2016"
```

#### Serialization

`Kenat` instances serialize cleanly via `toJson()`:

```dart
final date = Kenat('2017/1/15');
print(date.toJson());
// → {
//     ethiopian: {year: 2017, month: 1, day: 15},
//     gregorian: {year: 2024, month: 9, day: 25},
//     time: {hour: 12, minute: 0, period: 'day'}
//   }
```

Custom exceptions (`InvalidEthiopianDateError`, `UnknownHolidayError`, etc.) also expose `toJson()`, with a `type` field that correctly reflects the concrete error class, for structured error handling/logging.

#### Date Arithmetic

```dart
d.addDays(10);      // new Kenat 10 days later
d.addMonths(2);     // 2 months later
d.addYears(1);      // 1 year later

d.add(5, 'days');      // generic add
d.subtract(3, 'months');

d.diffInDays(other);    // int
d.diffInMonths(other);  // int
d.diffInYears(other);   // int
d.diffBreakdown(other); // {years, months, days}
```

#### Distance API

Human-friendly "distance to a date or holiday" helpers built on `diffBreakdown`:

```dart
final a = Kenat.fromEthiopian(2015, 5, 15);
final b = Kenat.fromEthiopian(2012, 5, 15);

print(a.distanceTo(b, {'units': ['years', 'months', 'days'], 'output': 'string'}));
// → "3 years 0 months 0 days"

print(Kenat.fromEthiopian(2018, 1, 1).distanceFromToday({'output': 'string'}));

// Distance to the nearest occurrence of a holiday (past or future)
print(Kenat.distanceToHoliday('fasika', {
  'direction': 'future',
  'units': ['days'],
  'output': 'string',
}));
```

#### Date Comparison

```dart
d.isBefore(other);   // bool
d.isAfter(other);    // bool
d.isSameDay(other);  // bool
d.isSameMonth(other); // bool
d.isSameYear(other);  // bool
d == other;          // equality by date
```

#### Navigation

```dart
d.startOf('month');   // first day of month
d.startOf('day');     // same day, time set to 1:00 day
d.endOf('month');     // last day of month
d.endOf('day');       // same day, time set to 12:00 night
d.startOfMonth();     // convenience alias
d.endOfMonth();       // convenience alias
```

---

### Holidays

```dart
// Get a specific holiday for a year
final meskel = getHoliday('meskel', 2016);
// {key: 'meskel', name: 'መስቀል', ethiopian: {year: 2016, month: 1, day: 17}, ...}

// All holidays in a month
final holidays = getHolidaysInMonth(2016, 1);
// Optional language option
final holidaysEn = getHolidaysInMonth(2016, 1, {'lang': 'english'});

// Filter by tag
final publicHolidays = getHolidaysInMonth(2016, 1, {'filter': 'public'});
final christianOnly = getHolidaysInMonth(2016, 1, {'filter': 'christian'});
final islamicOnly   = getHolidaysInMonth(2016, 1, {'filter': 'muslim'});

// All holidays for a year
final yearHolidays = getHolidaysForYear(2016);
```

**Holiday keys:** `enkutatash`, `meskel`, `gena`, `timket`, `adwa`, `labour`, `patriots`, `dergDownfall`, `martyrsDay`, `beherbehereseb`, `nineveh`, `abiyTsome`, `debreZeit`, `hosanna`, `siklet`, `fasika`, `rikbeKahnat`, `erget`, `paraclete`, `tsomeHawaryat`, `tsomeDihnet`, `eidFitr`, `eidAdha`, `moulid`

**Holiday tags:** `public`, `state`, `religious`, `christian`, `orthodox`, `muslim`, `cultural`, `memorial`, `estimated`

`public` returns the 12 days off set by Proclamation No. 1334/2024. Martyrs' Day and Nations, Nationalities and Peoples' Day are tagged `memorial` (commemorated, not a day off).

#### Islamic Holidays

Eid al-Fitr, Eid al-Adha and Moulid use the dates Ethiopia actually observed for
2018-2025 (Gregorian, see `ConfirmedIslamicHolidays`). Other years are calculated
with the tabular Islamic calendar and tagged `HolidayTags.estimated`, because the
real date depends on moon sighting and can differ by a day.

```dart
getHoliday('eidAdha', 2016)!['ethiopian']; // {year: 2016, month: 10, day: 9} (June 16, 2024)
getHoliday('eidFitr', 2022)!['tags'];      // [public, religious, muslim, estimated]
```

#### Holidays That Changed Over Time

Downfall of the Derg (Ginbot 20, May 28) was a public holiday from 1992 until
Proclamation No. 1334/2024, so `getHoliday('dergDownfall', year)` returns it only
for Ethiopian years 1984-2016 (and it is left out of month/year lists otherwise).

---

### Bahire Hasab

The Bahire Hasab is the Ethiopian Orthodox system for computing movable feasts.

```dart
final bh = getBahireHasab(2016);

print(bh['ameteAlem']);     // Age of the world (e.g. 7516)
print(bh['evangelist']);    // {name: 'ዮሐንስ', remainder: 3}
print(bh['newYear']);       // {dayName: 'ቅዳሜ', tinteQemer: 5}
print(bh['medeb']);         // Metonic cycle position
print(bh['nineveh']);       // {year: 2016, month: 5, day: 17}
print(bh['movableFeasts']); // Map of all movable feasts

// Get a single movable holiday
final fasika = getMovableHoliday('fasika', 2016);
// {year: 2016, month: 8, day: 27}
```

**Movable feast keys:** `nineveh`, `abiyTsome`, `debreZeit`, `hosanna`, `siklet`, `fasika`, `rikbeKahnat`, `erget`, `paraclete`, `tsomeHawaryat`, `tsomeDihnet`

---

### Fasting Periods

```dart
import 'package:kenat/kenat.dart';

// Get start and end dates of a fasting period (Great Lent: 55 days, through
// the Saturday before Fasika)
final period = getFastingPeriod(FastingKeys.abiyTsome, 2016);
// {start: {year: 2016, month: 7, day: 2}, end: {year: 2016, month: 8, day: 26}}

// Get full fasting info with name and description
final info = getFastingInfo(FastingKeys.filseta, 2016, {'lang': 'english'});
// {key: 'FILSETA', name: 'Filseta', description: '...', tags: [...], period: {...}}

// Days of a fast that fall in a given month (Nineveh 2016 is Yekatit 18-20)
final days = getFastingDays(FastingKeys.nineveh, 2016, 6); // [18, 19, 20]

// Weekly Wednesday/Friday fast. Not kept in the 50 days after Fasika, or on
// Genna and Timket when they fall on a Wednesday or Friday.
isTsomeDihnetFastDay({'year': 2016, 'month': 1, 'day': 2}); // true (a Wednesday)
isTsomeDihnetFastDay({'year': 2016, 'month': 1, 'day': 5}); // false (a Saturday)

// Gahad: when Timket falls on a Wednesday or Friday, its eve (Tir 10) is a fast.
getFastingPeriod(FastingKeys.gahad, 2014); // {start: {year: 2014, month: 5, day: 10}, end: {...same}}
getFastingPeriod(FastingKeys.gahad, 2016); // null
```

Ramadan ends the day before Eid al-Fitr; when Ethiopia's observed Eid date is
known, the end follows it (2016: Megabit 2 to Miazia 1).

**Fasting keys (via `FastingKeys` class):**

| Key | Description |
|---|---|
| `FastingKeys.abiyTsome` | Lent (Great Fast) |
| `FastingKeys.nineveh` | Fast of Nineveh |
| `FastingKeys.tsomeNebiyat` | Fast of the Prophets |
| `FastingKeys.filseta` | Fast of the Assumption (Nehase 1–14) |
| `FastingKeys.tsomeHawaryat` | Fast of the Apostles |
| `FastingKeys.tsomeDihenet` | Weekly fasting (Wed & Fri) |
| `FastingKeys.gahad` | Gahad, the eve of Timket (Tir 10) when Timket is on a Wed or Fri |
| `FastingKeys.ramadan` | Islamic Ramadan |

---

### Ethiopian Time (`Time`)

The Ethiopian time system uses a 12-hour clock shifted by 6 hours from the Gregorian clock (6 AM = 12:00 "day", 6 PM = 12:00 "night").

```dart
// Create from Ethiopian hour/minute/period
final t = Time(6, 30, 'day');        // 6:30 AM Ethiopian = 12:30 PM Gregorian

// Create from Gregorian 24h time
final t2 = Time.fromGregorian(14, 0); // 2:00 PM = 8:00 "day" Ethiopian

// Create from string
final t3 = Time.fromString('6:30 night'); // or "፮:፴ ማታ"

// Convert back to Gregorian
print(t.toGregorian()); // {hour: 12, minute: 30}

// Format
print(t.format());                          // "፮:፴ ጠዋት"
print(t.format({'useGeez': false}));        // "06:30 day"
print(t.format({'lang': 'english'}));       // "06:30 day"

// Arithmetic
final later = t.add({'hours': 2, 'minutes': 30});
final earlier = t.subtract({'hours': 1});
final difference = t.diff(t2); // {hours: 1, minutes: 30}

// Kenat with time
final d = Kenat.fromEthiopian(2016, 9, 15);
final withTime = d.setTime(6, 30, 'day');
print(withTime.formatWithTime()); // "ግንቦት 15 2016 06:30 ጠዋት"
```

---

### Geez (Ethiopic) Numerals

```dart
toGeez(15);      // "፲፭"
toGeez(2016);    // "፳፻፲፮"
toGeez(10000);   // "፼"

toArabic('፲፭');   // 15
toArabic('፳፻፲፮'); // 2016
```

---

### Calendar Month Grid

Generate a structured calendar grid for UI rendering, with optional holidays, saints, and Geez numeral support.

```dart
final grid = createMonthGrid({
  'year': 2016,
  'month': 9,
  'useGeez': false,
  'weekdayLang': 'amharic', // or 'english'
  'weekStart': 1,           // 0=Sunday, 1=Monday(default), ...
  'mode': 'public',         // 'public' | 'christian' | 'orthodox' | 'muslim'
});

print(grid['monthName']); // "ግንቦት"
print(grid['year']);      // "2016"
print(grid['headers']);   // ["እሑድ","ሰኞ","ማክሰኞ",...]

// Each entry in grid['days'] is either null (padding) or:
// {
//   ethiopian: {year, month, day},
//   gregorian: {year, month, day},
//   weekday: 4,
//   weekdayName: "ሐሙስ",
//   isToday: false,
//   holidays: [ {key, name, description, tags, ...} ]
// }

// Navigate months
final nextMonth = grid['up']();
final prevMonth = grid['down']();
```

#### Orthodox Saints (Nigs)

With `mode: 'christian'`, each day's `holidays` list is enriched with Orthodox monthly commemoration ("Nigs") entries sourced from the same day-keyed `nigs.json` schema as the JS/TS library. A saint only appears if the requested month is one of its major-feast months (its `negs` list) — pass `showAllSaints: true` to list every saint recurring on that day-of-month, every month:

```dart
final christianGrid = createMonthGrid({
  'year': 2016,
  'month': 9,
  'mode': 'christian',
});

final allSaintsGrid = createMonthGrid({
  'year': 2016,
  'month': 9,
  'mode': 'christian',
  'showAllSaints': true,
});

// Saint entries look like:
// { key, name, description, major, isNigs, tags: ['religious', 'christian', 'NIGS' | 'SAINT_DAY'] }
```

#### Static Calendar Methods

```dart
final monthCalendar = Kenat.getStaticMonthCalendar(2017, 1, {
  'useGeez': false,
  'weekdayLang': 'amharic',
});

final yearCalendar = Kenat.getYearCalendar(2017); // List of 13 month objects

final start = Kenat.fromEthiopian(2017, 1, 1);
final end = Kenat.fromEthiopian(2017, 1, 10);
final range = Kenat.generateDateRange(start, end); // List<Kenat>, inclusive

// Print the current month as an ASCII grid to the console
Kenat.now().printThisMonth();
```

---

### Standalone Utility Functions

All major operations are also available as top-level functions for convenience:

```dart
// Conversions
toEC(2024, 5, 23);  // Ethiopian: {year: 2016, month: 9, day: 15}
toGC(2016, 9, 15);  // Gregorian: {year: 2024, month: 5, day: 23}
// toEC accepts any Gregorian date from the start of the Ethiopian era onward
// (not only 1900-2100); invalid or earlier dates throw InvalidGregorianDateError.
toEC(1800, 1, 1);   // {year: 1792, month: 4, day: 24}

// Date arithmetic
addDays({'year': 2016, 'month': 1, 'day': 1}, 10);
addMonths({'year': 2016, 'month': 1, 'day': 1}, 2);
addYears({'year': 2016, 'month': 1, 'day': 1}, 1);
diffInDays(date1, date2);
diffInMonths(date1, date2);
diffInYears(date1, date2);

// Calendar grid
createMonthGrid({'year': 2016, 'month': 9});

// Format
formatStandard({'year': 2016, 'month': 9, 'day': 15});         // "ግንቦት 15 2016"
formatInGeezAmharic({'year': 2016, 'month': 9, 'day': 15});   // "ግንቦት ፲፭ ፳፻፲፮"
formatShort({'year': 2016, 'month': 9, 'day': 15});           // "2016/09/15"
formatWithWeekday({'year': 2016, 'month': 9, 'day': 15});
```

---

## 🗺️ Ethiopian Calendar Basics

| Feature | Details |
|---|---|
| **Months** | 13 months: 12 × 30 days + Pagume (5 or 6 days) |
| **Leap Year** | Every 4th year (year % 4 == 3), Pagume has 6 days |
| **Year Offset** | Ethiopian year is ~7–8 years behind Gregorian |
| **New Year** | Enkutatash — Meskerem 1 (≈ Sept 11/12) |
| **Time System** | Day starts at 6:00 AM (Ethiopian 12:00 day) |

**Ethiopian Month Names:**

| # | Amharic | English |
|---|---|---|
| 1 | መስከረም | Meskerem |
| 2 | ጥቅምት | Tikimt |
| 3 | ኅዳር | Hidar |
| 4 | ታኅሣሥ | Tahsas |
| 5 | ጥር | Tir |
| 6 | የካቲት | Yekatit |
| 7 | መጋቢት | Megabit |
| 8 | ሚያዚያ | Miyazia |
| 9 | ግንቦት | Ginbot |
| 10 | ሰኔ | Sene |
| 11 | ሐምሌ | Hamle |
| 12 | ነሐሴ | Nehase |
| 13 | ጳጉሜ | Pagume |

---

## 🧪 Testing

The library ships with 17 test suites covering all modules:

```bash
dart test
```

---

## 📄 License

[MIT License](LICENSE) © Melaku Demeke

---

## 🙋 Contributing

Pull requests and issues are welcome on [GitHub](https://github.com/MelakuDemeke/kenat-dart). Please open an issue before submitting large changes.