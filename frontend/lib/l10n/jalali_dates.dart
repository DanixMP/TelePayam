import 'package:shamsi_date/shamsi_date.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

/// Convert the caller's calendar day without changing its time zone.
Jalali jalaliDay(DateTime date) =>
    Gregorian(date.year, date.month, date.day).toJalali();

DateTime jalaliMonthStart(DateTime date) =>
    jalaliDay(date).withDay(1).toDateTime();

/// Public profiles only supply a Gregorian month and day. Never convert the
/// placeholder birth year, or reveal the user's actual year.
DateTime nextBirthday(DateTime birthday, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  for (var year = today.year; ; year++) {
    final date = DateTime(year, birthday.month, birthday.day);
    // February 29 is not March 1.
    if (date.month == birthday.month && !date.isBefore(today)) return date;
  }
}

extension JalaliDates on AppLocalizations {
  String calendarNumber(int value) => localeName == 'fa'
      ? String.fromCharCodes(
          value.toString().codeUnits.map((c) => c + 0x06f0 - 48),
        )
      : value.toString();

  String monthName(Jalali date) =>
      localeName == 'fa' ? date.formatter.mN : date.formatter.mNFn;

  String jalaliMonth(DateTime value) {
    final date = jalaliDay(value);
    return '${monthName(date)} ${calendarNumber(date.year)}';
  }

  String jalaliDate(DateTime value, {bool showYear = true}) {
    final date = jalaliDay(value);
    final day = '${calendarNumber(date.day)} ${monthName(date)}';
    return showYear ? '$day ${calendarNumber(date.year)}' : day;
  }
}
