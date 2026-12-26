import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';

abstract final class DamchinFormatters {
  static const _faZero = 0x06F0;

  static String formatDigits(BuildContext context, Object input) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    return formatDigitsByLocale(input, isFa: isFa);
  }

  static String formatDigitsByLocale(Object input, {required bool isFa}) {
    final raw = input.toString();
    if (!isFa || raw.isEmpty) return raw;

    final len = raw.length;
    var hasAsciiDigit = false;
    for (var i = 0; i < len; i++) {
      final code = raw.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        hasAsciiDigit = true;
        break;
      }
    }
    if (!hasAsciiDigit) return raw;

    final codes = List<int>.filled(len, 0);
    for (var i = 0; i < len; i++) {
      final code = raw.codeUnitAt(i);
      codes[i] = (code >= 48 && code <= 57) ? _faZero + (code - 48) : code;
    }
    return String.fromCharCodes(codes);
  }

  /// Normalizes Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII (0-9).
  static String normalizeAsciiDigits(String input) {
    if (input.isEmpty) return input;
    final codes = List<int>.filled(input.length, 0);
    for (var i = 0; i < input.length; i++) {
      final c = input.codeUnitAt(i);
      if (c >= 0x06F0 && c <= 0x06F9) {
        codes[i] = 48 + (c - 0x06F0);
      } else if (c >= 0x0660 && c <= 0x0669) {
        codes[i] = 48 + (c - 0x0660);
      } else {
        codes[i] = c;
      }
    }
    return String.fromCharCodes(codes);
  }

  static String formatFullDayDate(BuildContext context, DateTime date) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    return formatFullDayDateByLocale(date, isFa: isFa);
  }

  static String formatFullDayDateByLocale(DateTime date, {required bool isFa}) {
    if (!isFa) {
      return DateFormat('EEE, MMM d').format(date);
    }
    final j = Jalali.fromDateTime(date);
    final f = j.formatter;
    return formatDigitsByLocale('${f.wN} ${j.day} ${f.mN}', isFa: true);
  }

  static String formatFullDateWithYearByLocale(DateTime date, {required bool isFa}) {
    if (!isFa) {
      return DateFormat('yyyy/MM/dd').format(date);
    }
    final j = Jalali.fromDateTime(date);
    final mm = j.month.toString().padLeft(2, '0');
    final dd = j.day.toString().padLeft(2, '0');
    return formatDigitsByLocale('${j.year}/$mm/$dd', isFa: true);
  }

  static String formatWeekdayShort(BuildContext context, DateTime date) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (!isFa) {
      return DateFormat('EEE').format(date);
    }
    return Jalali.fromDateTime(date).formatter.wN;
  }

  static String formatDayNumber(BuildContext context, DateTime date) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final dayNum = isFa ? Jalali.fromDateTime(date).day : date.day;
    return formatDigits(context, dayNum);
  }

  static String formatMonthYear(BuildContext context, DateTime date) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (!isFa) {
      return DateFormat('MMMM yyyy').format(date);
    }
    final j = Jalali.fromDateTime(date);
    return formatDigits(context, '${j.formatter.mN} ${j.year}');
  }

  static String formatTime(BuildContext context, DateTime time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return formatDigits(context, '$hh:$mm');
  }

  static String formatTimerSeconds(BuildContext context, int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final remMinutes = (safe % 3600) ~/ 60;
    final s = (safe % 60).toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      final mm = remMinutes.toString().padLeft(2, '0');
      return formatDigits(context, '$hh:$mm:$s');
    }
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    return formatDigits(context, '$m:$s');
  }

  static String formatDurationReadable(
    BuildContext context,
    int totalMinutes, {
    bool compact = false,
  }) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    return formatDurationReadableByLocale(
      totalMinutes,
      isFa: isFa,
      compact: compact,
    );
  }

  static String formatDurationReadableByLocale(
    int totalMinutes, {
    required bool isFa,
    bool compact = false,
  }) {
    final safeMinutes = totalMinutes < 0 ? 0 : totalMinutes;
    final hours = safeMinutes ~/ 60;
    final mins = safeMinutes % 60;
    if (!isFa) {
      if (hours == 0) return '${mins}m';
      if (mins == 0) return '${hours}h';
      return '${hours}h ${mins}m';
    }
    final hStr = formatDigitsByLocale(hours, isFa: true);
    final mStr = formatDigitsByLocale(mins, isFa: true);
    if (hours == 0) {
      return compact ? '$mStr د' : '$mStr دقیقه';
    }
    if (mins == 0) {
      return compact ? '$hStr س' : '$hStr ساعت';
    }
    return compact ? '$hStr س $mStr د' : '$hStr ساعت و $mStr دقیقه';
  }
}
