import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';

abstract final class DamchinFormatters {
  static const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static String formatDigits(BuildContext context, Object input) {
    final raw = input.toString();
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (!isFa) return raw;
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 48 && rune <= 57) {
        buffer.write(_faDigits[rune - 48]);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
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
