import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../features/calendar/presentation/calendar_controller.dart';
import '../database/damchin_database.dart';
import '../l10n/damchin_formatters.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';
import 'damchin_surfaces.dart';

/// Opens a Jalali (شمسی) calendar dialog when the app locale is Persian,
/// and delegates to Material's Gregorian [showDatePicker] for English.
Future<DateTime?> showDamchinDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final isFa = Localizations.localeOf(context).languageCode == 'fa';
  if (!isFa) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  return showDialog<DateTime>(
    context: context,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => DamchinJalaliDatePickerDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class DamchinJalaliDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const DamchinJalaliDatePickerDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<DamchinJalaliDatePickerDialog> createState() =>
      _DamchinJalaliDatePickerDialogState();
}

class _DamchinJalaliDatePickerDialogState
    extends State<DamchinJalaliDatePickerDialog> {
  late final DateTime _firstDay;
  late final DateTime _lastDay;
  late DateTime _selectedDate;
  late Jalali _displayedMonth;

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _firstDay = _dayOnly(widget.firstDate);
    final rawLast = _dayOnly(widget.lastDate);
    _lastDay = rawLast.isBefore(_firstDay) ? _firstDay : rawLast;

    var init = _dayOnly(widget.initialDate);
    if (init.isBefore(_firstDay)) init = _firstDay;
    if (init.isAfter(_lastDay)) init = _lastDay;
    _selectedDate = init;

    final jInit = Jalali.fromDateTime(_selectedDate);
    _displayedMonth = Jalali(jInit.year, jInit.month, 1);
  }

  bool _isInRange(DateTime day) {
    final normalized = _dayOnly(day);
    return !normalized.isBefore(_firstDay) && !normalized.isAfter(_lastDay);
  }

  bool _canShiftMonth(int delta) {
    final candidate = _shiftJalaliMonth(_displayedMonth, delta);
    final firstJ = Jalali.fromDateTime(_firstDay);
    final lastJ = Jalali.fromDateTime(_lastDay);
    final candNum = candidate.year * 12 + candidate.month;
    final firstNum = firstJ.year * 12 + firstJ.month;
    final lastNum = lastJ.year * 12 + lastJ.month;
    return candNum >= firstNum && candNum <= lastNum;
  }

  Jalali _shiftJalaliMonth(Jalali base, int delta) {
    final total = (base.year * 12 + (base.month - 1)) + delta;
    final y = total ~/ 12;
    final m = (total % 12) + 1;
    return Jalali(y, m, 1);
  }

  void _shiftMonth(int delta) {
    if (!_canShiftMonth(delta)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _displayedMonth = _shiftJalaliMonth(_displayedMonth, delta);
    });
  }

  void _selectDate(DateTime day) {
    final normalized = _dayOnly(day);
    if (!_isInRange(normalized)) return;
    HapticFeedback.selectionClick();
    final j = Jalali.fromDateTime(normalized);
    setState(() {
      _selectedDate = normalized;
      _displayedMonth = Jalali(j.year, j.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final isDark = context.isDarkMode;
    final today = _dayOnly(DateTime.now());
    final canSelectToday = _isInRange(today);

    final jSelected = Jalali.fromDateTime(_selectedDate);
    final monthAnchor = _displayedMonth.toDateTime();
    final cells = DamchinCalendarGridBuilder.buildCells(
      anchorDate: monthAnchor,
      mode: CalendarViewMode.month,
      isFa: true,
      tasksByDateKey: const {},
    );
    final weekdayHeaders = DamchinCalendarGridBuilder.weekdayHeaders(isFa: true);
    final weeks = <List<CalendarDayCell>>[
      for (int i = 0; i < cells.length; i += 7)
        cells.sublist(i, (i + 7).clamp(0, cells.length)),
    ];

    final dialogRadius = BorderRadius.circular(DamchinRadius.xl);
    final outerBorderColor =
        isDark ? DamchinColors.darkOutlineVariant : tokens.neoCardBorder;
    final cardBg = isDark ? DamchinColors.darkSurfaceLow : tokens.lightZoneBg;
    final media = MediaQuery.sizeOf(context);
    final isCompactWidth = media.width < 360;

    return Dialog(
      key: const ValueKey('damchin_jalali_date_picker'),
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompactWidth ? 12 : 20,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 380,
          maxHeight: media.height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: dialogRadius,
            boxShadow: [
              BoxShadow(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.45),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: dialogRadius,
            border: Border.all(color: outerBorderColor, width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: dialogRadius,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Midnight Indigo Header showing Jalali year & full day
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: DamchinColors.violetBloom.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'انتخاب تاریخ • ${DamchinFormatters.formatDigits(context, jSelected.year)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: DamchinColors.lavenderMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (canSelectToday) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                key: const ValueKey('damchin_date_today_btn'),
                                onTap: () => _selectDate(today),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: DamchinColors.violetMid
                                        .withValues(alpha: 0.22),
                                    borderRadius:
                                        BorderRadius.circular(DamchinRadius.full),
                                    border: Border.all(
                                      color: DamchinColors.violetBloom
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    'امروز',
                                    style: context.textTheme.labelSmall?.copyWith(
                                      color: DamchinColors.pureWhite,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          DamchinFormatters.formatFullDayDate(
                            context,
                            _selectedDate,
                          ),
                          key: const ValueKey('damchin_date_selected_header'),
                          style: context.textTheme.headlineSmall?.copyWith(
                            color: DamchinColors.pureWhite,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Month Navigation Bar
                        Row(
                          children: [
                            IconButton(
                              key: const ValueKey('damchin_date_prev_month'),
                              visualDensity: VisualDensity.compact,
                              onPressed: _canShiftMonth(-1)
                                  ? () => _shiftMonth(-1)
                                  : null,
                              icon: Icon(
                                Icons.chevron_right_rounded,
                                color: _canShiftMonth(-1)
                                    ? tokens.lightZoneTextPrimary
                                    : tokens.lightZoneTextSecondary
                                        .withValues(alpha: 0.3),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                DamchinFormatters.formatMonthYear(
                                  context,
                                  monthAnchor,
                                ),
                                key: const ValueKey('damchin_date_month_label'),
                                textAlign: TextAlign.center,
                                style: context.textTheme.titleMedium?.copyWith(
                                  color: tokens.lightZoneTextPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('damchin_date_next_month'),
                              visualDensity: VisualDensity.compact,
                              onPressed: _canShiftMonth(1)
                                  ? () => _shiftMonth(1)
                                  : null,
                              icon: Icon(
                                Icons.chevron_left_rounded,
                                color: _canShiftMonth(1)
                                    ? tokens.lightZoneTextPrimary
                                    : tokens.lightZoneTextSecondary
                                        .withValues(alpha: 0.3),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        // Weekday Headers (ش ی د س چ پ ج)
                        Row(
                          children: List.generate(weekdayHeaders.length, (i) {
                            final isFriday = i == 6;
                            return Expanded(
                              child: Center(
                                child: Text(
                                  weekdayHeaders[i],
                                  style: context.textTheme.labelSmall?.copyWith(
                                    color: isFriday
                                        ? DamchinColors.urgentCoral
                                        : tokens.lightZoneTextSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 6),

                        // Jalali Month Grid
                        ...weeks.map((week) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: week.map((cell) {
                                final dayOnly = _dayOnly(cell.date);
                                final inRange = _isInRange(dayOnly);
                                final isSelected = dayOnly == _selectedDate;
                                final isToday = dayOnly == today;
                                final dayText = DamchinFormatters.formatDigits(
                                  context,
                                  cell.displayDay,
                                );

                                Color textColor;
                                if (isSelected) {
                                  textColor = DamchinColors.pureWhite;
                                } else if (!inRange) {
                                  textColor = tokens.lightZoneTextSecondary
                                      .withValues(alpha: 0.28);
                                } else if (!cell.isCurrentMonth) {
                                  textColor = tokens.lightZoneTextSecondary
                                      .withValues(alpha: 0.48);
                                } else if (cell.isWeekend) {
                                  textColor = DamchinColors.urgentCoral;
                                } else {
                                  textColor = tokens.lightZoneTextPrimary;
                                }

                                return Expanded(
                                  child: GestureDetector(
                                    key: ValueKey(
                                      'damchin_date_cell_${DamchinDatabase.toDateKey(dayOnly)}',
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: inRange
                                        ? () => _selectDate(dayOnly)
                                        : null,
                                    child: Center(
                                      child: AnimatedContainer(
                                        duration: DamchinMotion.tapFeedback,
                                        width: 38,
                                        height: 38,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: isSelected
                                              ? DamchinColors.brandGradient
                                              : null,
                                          border: !isSelected && isToday
                                              ? Border.all(
                                                  color: DamchinColors.violetMid,
                                                  width: 1.4,
                                                )
                                              : null,
                                        ),
                                        child: Text(
                                          dayText,
                                          style: context.textTheme.labelMedium
                                              ?.copyWith(
                                            color: textColor,
                                            fontWeight: isSelected || isToday
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          );
                        }),

                        const SizedBox(height: 12),

                        // Action Buttons
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final textScale = MediaQuery.textScalerOf(context)
                                    .scale(14) /
                                14.0;
                            final stack =
                                constraints.maxWidth < 250 || textScale >= 1.28;

                            final cancelBtn = OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                foregroundColor: tokens.lightZoneTextSecondary,
                                side: BorderSide(
                                  color: outerBorderColor,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(DamchinRadius.full),
                                ),
                              ),
                              child: const Text('انصراف'),
                            );

                            final confirmBtn = Damchin3DButton(
                              key: const ValueKey('damchin_date_confirm_btn'),
                              label: 'تایید تاریخ',
                              icon: const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: DamchinColors.pureWhite,
                              ),
                              onPressed: () =>
                                  Navigator.of(context).pop(_selectedDate),
                            );

                            if (stack) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  confirmBtn,
                                  const SizedBox(height: 8),
                                  cancelBtn,
                                ],
                              );
                            }

                            return Row(
                              children: [
                                Expanded(flex: 2, child: cancelBtn),
                                const SizedBox(width: 10),
                                Expanded(flex: 3, child: confirmBtn),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
