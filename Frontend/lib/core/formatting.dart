import 'package:intl/intl.dart';

/// Display formats. Dates are formatted by hand, so no intl date symbol data
/// has to be loaded. Numbers, amounts and numeric dates keep the German format
/// in both languages (they match the German invoices); weekday and month names
/// and the time suffix follow the app language ([setFormattingLanguage]).

String _language = 'de';

/// Called by LocaleProvider whenever the app language changes.
void setFormattingLanguage(String code) => _language = code == 'en' ? 'en' : 'de';

/// 2027-01-05 → "05.01.2027"
String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

final NumberFormat _number = NumberFormat('#,##0.##', 'de');

/// 1234.5 → "1.234,5", 24.0 → "24"
String formatNumber(num n) => _number.format(n);

/// 2516582 → "2,4 MB", 850000 → "830 KB"
String formatBytes(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${NumberFormat('0.0', 'de').format(bytes / (1024 * 1024))} MB';
  }
  return '${(bytes / 1024).ceil()} KB';
}

/// Today at 00:00 local time.
DateTime today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

final NumberFormat _euro = NumberFormat('#,##0.00', 'de');

/// 104370 → "1.043,70 €" (normal space; NumberFormat.currency would insert a
/// non-breaking one, which looks the same but differs from all other texts).
String formatEuro(int cents) => '${_euro.format(cents / 100)} €';

/// 500 (hundredths) → "5", 1950 → "19,5"
String formatPercent(int hundredths) => formatNumber(hundredths / 100);

/// 08:05
String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

const _weekdaysDe = ['Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.', 'So.'];
const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Mi., 03.12.2026" / "Wed, 03.12.2026"
String formatWeekdayDate(DateTime d) => '${weekdayShortNames[d.weekday - 1]}, ${formatDate(d)}';

/// Short weekday names, Monday first ("Mo." … "So." / "Mon" … "Sun").
List<String> get weekdayShortNames => _language == 'en' ? _weekdaysEn : _weekdaysDe;

const _monthsDe = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// "Dezember 2026" / "December 2026"
String formatMonthYear(DateTime d) => '${(_language == 'en' ? _monthsEn : _monthsDe)[d.month - 1]} ${d.year}';

/// "08:00–12:00 Uhr" / "08:00–12:00"
String formatClockRange(DateTime start, DateTime end) =>
    '${formatTime(start)}–${formatTime(end)}${_language == 'en' ? '' : ' Uhr'}';

/// "30.11."
String formatDayMonth(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.';

/// "Mi., 03.12.2026, 08:00–12:00 Uhr" (same text as the server's notifications) /
/// "Wed, 03.12.2026, 08:00–12:00"
String formatTimeRange(DateTime start, DateTime end) => '${formatWeekdayDate(start)}, ${formatClockRange(start, end)}';

/// Monday 00:00 of the week containing [d].
DateTime startOfWeek(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// ISO 8601 week number (weeks start on Monday, week 1 contains January 4th).
int isoWeekNumber(DateTime d) {
  final thursday = DateTime(d.year, d.month, d.day - (d.weekday - 1) + 3);
  final firstThursday = DateTime(thursday.year, 1, 4);
  final week1Monday = DateTime(firstThursday.year, 1, 4 - (firstThursday.weekday - 1));
  return 1 + (DateTime(thursday.year, thursday.month, thursday.day).difference(week1Monday).inHours / (24 * 7)).floor();
}

/// "2026-12-03T08:00" (the API's input format for appointment times).
String formatApiDateTime(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}T${formatTime(d)}';
