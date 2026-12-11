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

  static String formatFullDayDate(BuildContext context, DateTime date) {
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (!isFa) {
      return DateFormat('EEE, MMM d').format(date);
    }
    final j = Jalali.fromDateTime(date);
    final f = j.formatter;
    return formatDigits(context, '${f.wN} ${j.day} ${f.mN}');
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
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return formatDigits(context, '$m:$s');
  }
}
