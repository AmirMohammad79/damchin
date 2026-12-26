import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../database/damchin_database.dart';
import '../l10n/damchin_formatters.dart';
import '../providers/damchin_providers.dart';

class PdfExportOutcome {
  final File appCopyFile;
  final String? userSavedPath;
  final Uint8List bytes;

  const PdfExportOutcome({
    required this.appCopyFile,
    required this.userSavedPath,
    required this.bytes,
  });

  bool get savedViaDialog => userSavedPath != null && userSavedPath!.isNotEmpty;
}

class HistoryPdfService {
  final DamchinDatabase _db;

  HistoryPdfService(this._db);

  static pw.Font? _cachedRegularFont;
  static pw.Font? _cachedBoldFont;

  static Future<(pw.Font regular, pw.Font bold)> _loadFonts() async {
    if (_cachedRegularFont != null && _cachedBoldFont != null) {
      return (_cachedRegularFont!, _cachedBoldFont!);
    }
    final regularBytes = await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf');
    final boldBytes = await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf');
    _cachedRegularFont = pw.Font.ttf(regularBytes);
    _cachedBoldFont = pw.Font.ttf(boldBytes);
    return (_cachedRegularFont!, _cachedBoldFont!);
  }

  // Damchin Dual-Tone PDF Palette
  static const _midnightDeep = PdfColor.fromInt(0xFF121428);
  static const _midnightIndigo = PdfColor.fromInt(0xFF191C38);
  static const _midnightNavy = PdfColor.fromInt(0xFF21244A);
  static const _violetMid = PdfColor.fromInt(0xFF6D5AE6);
  static const _violetBloom = PdfColor.fromInt(0xFF8E76FA);
  static const _lavenderMist = PdfColor.fromInt(0xFFF3F2FF);
  static const _lavenderSoft = PdfColor.fromInt(0xFFE9E7FC);
  static const _lavenderBorder = PdfColor.fromInt(0xFFD7D2F5);
  static const _doneEmerald = PdfColor.fromInt(0xFF16A34A);
  static const _routineAmber = PdfColor.fromInt(0xFFD97706);
  static const _urgentCoral = PdfColor.fromInt(0xFFE11D48);
  static const _cyanAccent = PdfColor.fromInt(0xFF0EA5E9);
  static const _textPrimary = PdfColor.fromInt(0xFF191C38);
  static const _textSecondary = PdfColor.fromInt(0xFF5D6180);
  static const _mutedOnDark = PdfColor.fromInt(0xFFC4C2EA);

  static String _sanitizeForPdf(String input) {
    // Strip zero-width joiners/non-joiners that would render as .notdef boxes in raw TTF,
    // while keeping normal spaces so pdf's arabic shaper keeps words well-formed.
    return input.replaceAll('\u200C', ' ').replaceAll('\u200D', '').trim();
  }

  static List<pw.Widget> _dirChildren(List<pw.Widget> ltrOrder, bool isFa) =>
      isFa ? ltrOrder.reversed.toList() : ltrOrder;

  static String _fmtNum(Object value, bool isFa) =>
      DamchinFormatters.formatDigitsByLocale(value, isFa: isFa);

  static String _weekdayShort(DateTime date, bool isFa) {
    const faLetters = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    const enLetters = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];
    final idx = (date.weekday + 1) % 7;
    return (isFa ? faLetters : enLetters)[idx];
  }

  static String _weekdayFull(DateTime date, bool isFa) {
    const faNames = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه شنبه',
      'چهارشنبه',
      'پنج شنبه',
      'جمعه',
    ];
    const enNames = [
      'Saturday',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    ];
    final idx = (date.weekday + 1) % 7;
    return (isFa ? faNames : enNames)[idx];
  }

  Future<Uint8List> buildHistoryReportBytes({
    required LocalVaultStats stats,
    required List<SpaceWithCount> spaces,
    required List<HabitWithLogs> habits,
    required bool isFa,
  }) async {
    final (regularFont, boldFont) = await _loadFonts();
    final allSessions = await _db.getAllFocusSessions();
    final allTimeFocusMinutes =
        allSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);

    final doc = pw.Document(
      title: isFa ? 'گزارش سوابق و تحلیل رفتار دم‌چین' : 'Damchin Activity & Behavioral Report',
      author: 'Damchin',
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    final now = DateTime.now();
    final dir = isFa ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final align = isFa ? pw.TextAlign.right : pw.TextAlign.left;
    final completedList = stats.allCompletedTasks;

    // Behavioral analytics across ALL completed history
    final weekdayCounts = List<int>.filled(7, 0);
    for (final item in completedList) {
      final dt = item.task.completedAt ?? item.task.scheduledDate ?? item.task.createdAt;
      weekdayCounts[(dt.weekday + 1) % 7]++;
    }
    var bestAllTimeWeekdayIdx = 0;
    for (var i = 1; i < 7; i++) {
      if (weekdayCounts[i] > weekdayCounts[bestAllTimeWeekdayIdx]) {
        bestAllTimeWeekdayIdx = i;
      }
    }
    const faWeekFull = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه شنبه',
      'چهارشنبه',
      'پنج شنبه',
      'جمعه',
    ];
    const enWeekFull = [
      'Saturday',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    ];
    final bestAllTimeWeekdayName = completedList.isEmpty
        ? (isFa ? 'بدون داده' : 'No data')
        : (isFa ? faWeekFull : enWeekFull)[bestAllTimeWeekdayIdx];

    final timeTotal = stats.morningCompletedCount +
        stats.afternoonCompletedCount +
        stats.eveningCompletedCount;
    final morningPct =
        timeTotal == 0 ? 0 : ((stats.morningCompletedCount / timeTotal) * 100).round();
    final afternoonPct =
        timeTotal == 0 ? 0 : ((stats.afternoonCompletedCount / timeTotal) * 100).round();
    final eveningPct =
        timeTotal == 0 ? 0 : ((stats.eveningCompletedCount / timeTotal) * 100).round();

    String peakWindowLabel;
    int peakWindowPct;
    if (stats.morningCompletedCount >= stats.afternoonCompletedCount &&
        stats.morningCompletedCount >= stats.eveningCompletedCount) {
      peakWindowLabel = isFa ? 'صبح (قبل از ۱۲)' : 'Morning (< 12:00)';
      peakWindowPct = morningPct;
    } else if (stats.afternoonCompletedCount >= stats.eveningCompletedCount) {
      peakWindowLabel = isFa ? 'ظهر (۱۲ تا ۱۷)' : 'Afternoon (12:00-17:00)';
      peakWindowPct = afternoonPct;
    } else {
      peakWindowLabel = isFa ? 'عصر و شب (بعد از ۱۷)' : 'Evening (17:00+)';
      peakWindowPct = eveningPct;
    }

    // Top focus / completed space
    final activeSpaces =
        spaces.where((s) => s.space.systemKey != 'archive').toList();
    SpaceWithCount? topSpace;
    var topSpaceScore = -1;
    for (final sp in activeSpaces) {
      final done = stats.completedCountBySpaceId[sp.space.id] ?? 0;
      final mins = stats.minutesBySpaceId[sp.space.id] ?? 0;
      final score = done * 100 + mins;
      if (score > topSpaceScore) {
        topSpaceScore = score;
        topSpace = sp;
      }
    }
    final topSpaceName = topSpace == null
        ? (isFa ? 'همه فضاها' : 'All Spaces')
        : _sanitizeForPdf(isFa ? topSpace.space.titleFa : topSpace.space.titleEn);

    final totalDoneMinutes = completedList.fold<int>(
      0,
      (sum, e) => sum + e.task.durationMinutes,
    );
    final avgTaskMinutes =
        completedList.isEmpty ? 0 : (totalDoneMinutes / completedList.length).round();

    final points = stats.last7Days;
    final maxBarMetric = points.fold<int>(1, (best, p) {
      final bigger = p.completedTasks > p.completedHabits
          ? p.completedTasks
          : p.completedHabits;
      return bigger > best ? bigger : best;
    });
    final peak7dPoint = points[stats.peakDayIndex.clamp(0, points.length - 1)];

    final maxSpaceMinutes = stats.minutesBySpaceId.values
        .fold<int>(1, (best, v) => v > best ? v : best);

    final generatedDateStr =
        DamchinFormatters.formatFullDateWithYearByLocale(now, isFa: isFa);
    final generatedTimeStr =
        _fmtNum('${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}', isFa);

    final completionPct = (stats.weeklyCompletionRate * 100).round();
    final habitPct = (stats.habitConsistencyRate * 100).round();
    final focusHours = allTimeFocusMinutes ~/ 60;
    final focusRemMins = allTimeFocusMinutes % 60;

    pw.Widget txt(
      String text, {
      double size = 10,
      bool bold = false,
      PdfColor color = _textPrimary,
      pw.TextAlign? textAlign,
      int? maxLines,
    }) {
      return pw.Text(
        _sanitizeForPdf(text),
        textDirection: dir,
        textAlign: textAlign ?? align,
        maxLines: maxLines,
        style: pw.TextStyle(
          font: bold ? boldFont : regularFont,
          fontSize: size,
          color: color,
          lineSpacing: 2.5,
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 28),
        textDirection: dir,
        header: (context) {
          if (context.pageNumber == 1) return pw.SizedBox();
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: pw.BoxDecoration(
              color: _midnightIndigo,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: _dirChildren([
                txt(
                  isFa
                      ? 'دم چین • ادامه گزارش کامل سوابق'
                      : 'Damchin • Full Activity Log (Cont.)',
                  size: 9.5,
                  bold: true,
                  color: PdfColors.white,
                ),
                txt(
                  generatedDateStr,
                  size: 8.5,
                  color: _mutedOnDark,
                ),
              ], isFa),
            ),
          );
        },
        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _lavenderBorder, width: 0.8),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: _dirChildren([
                txt(
                  isFa
                      ? 'تولید شده به صورت آفلاین توسط اپلیکیشن دم چین'
                      : 'Generated offline by Damchin',
                  size: 8,
                  color: _textSecondary,
                ),
                txt(
                  isFa
                      ? 'صفحه ${_fmtNum(context.pageNumber, true)} از ${_fmtNum(context.pagesCount, true)}'
                      : 'Page ${context.pageNumber} of ${context.pagesCount}',
                  size: 8,
                  bold: true,
                  color: _violetMid,
                ),
              ], isFa),
            ),
          );
        },
        build: (context) => [
          // 1. Midnight Indigo Hero Header Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: _midnightIndigo,
              borderRadius: pw.BorderRadius.circular(16),
              border: pw.Border.all(color: _violetBloom, width: 1.2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: _dirChildren([
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: isFa
                            ? pw.CrossAxisAlignment.end
                            : pw.CrossAxisAlignment.start,
                        children: [
                          txt(
                            isFa
                                ? 'گزارش جامع عملکرد و تحلیل رفتار'
                                : 'Behavioral & Productivity Report',
                            size: 16,
                            bold: true,
                            color: PdfColors.white,
                          ),
                          pw.SizedBox(height: 4),
                          txt(
                            isFa
                                ? 'خروجی کامل سوابق کارها، عادت ها و جلسات تمرکز در دم چین'
                                : 'Complete archive of completed tasks, habits, and focus sessions',
                            size: 9.5,
                            color: _mutedOnDark,
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: pw.BoxDecoration(
                        color: _midnightNavy,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: _violetMid, width: 1),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          txt(
                            isFa ? 'تاریخ گزارش' : 'Report Date',
                            size: 7.5,
                            color: _mutedOnDark,
                            textAlign: pw.TextAlign.center,
                          ),
                          pw.SizedBox(height: 2),
                          txt(
                            '$generatedDateStr • $generatedTimeStr',
                            size: 9,
                            bold: true,
                            color: PdfColors.white,
                            textAlign: pw.TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _midnightDeep,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: _dirChildren([
                      txt(
                        isFa
                            ? 'کل سوابق ثبت شده: ${_fmtNum(completedList.length, true)} کار تکمیل شده'
                            : 'Total Archive: ${completedList.length} completed tasks',
                        size: 9,
                        bold: true,
                        color: _violetBloom,
                      ),
                      txt(
                        isFa
                            ? 'سوابق ۷ روز اخیر: ${_fmtNum(stats.last7DaysCompletedTasks.length, true)} کار'
                            : 'Last 7 Days: ${stats.last7DaysCompletedTasks.length} tasks',
                        size: 9,
                        bold: true,
                        color: _doneEmerald,
                      ),
                    ], isFa),
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // 2. 4 KPI Summary Cards
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'نرخ تکمیل کارها' : 'Task Completion',
                  value: '${_fmtNum(completionPct, isFa)}%',
                  sub:
                      '${_fmtNum(stats.completedTasksCount, isFa)} / ${_fmtNum(stats.totalTasksCount, isFa)}',
                  accent: _violetMid,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'ثبات عادت ها' : 'Habit Consistency',
                  value: '${_fmtNum(habitPct, isFa)}%',
                  sub: isFa
                      ? 'رکورد: ${_fmtNum(stats.bestHabitStreak, true)} روز'
                      : 'Best streak: ${stats.bestHabitStreak}d',
                  accent: _doneEmerald,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'کل زمان تمرکز' : 'Total Focus Time',
                  value: isFa
                      ? '${_fmtNum(focusHours, true)} ساعت ${_fmtNum(focusRemMins, true)} د'
                      : '${focusHours}h ${focusRemMins}m',
                  sub: isFa
                      ? '${_fmtNum(allSessions.length, true)} جلسه ثبت شده'
                      : '${allSessions.length} sessions',
                  accent: _cyanAccent,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'اوج هفته اخیر' : '7-Day Peak Day',
                  value: _weekdayFull(peak7dPoint.date, isFa),
                  sub: isFa
                      ? '${_fmtNum(peak7dPoint.totalActions, true)} فعالیت'
                      : '${peak7dPoint.totalActions} actions',
                  accent: _routineAmber,
                  txt: txt,
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 14),

          // 3. Behavioral Analysis Card
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _lavenderMist,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: _lavenderBorder, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: isFa
                      ? pw.MainAxisAlignment.end
                      : pw.MainAxisAlignment.start,
                  children: _dirChildren([
                    pw.Container(
                      width: 4,
                      height: 16,
                      decoration: pw.BoxDecoration(
                        color: _violetMid,
                        borderRadius: pw.BorderRadius.circular(2),
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    txt(
                      isFa
                          ? 'تحلیل الگوهای رفتاری و بهره‌وری شما'
                          : 'Behavioral & Productivity Insights',
                      size: 11.5,
                      bold: true,
                      color: _midnightIndigo,
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  children: _dirChildren([
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'بازه طلایی عملکرد' : 'Peak Time Window',
                        body: isFa
                            ? '$peakWindowLabel (${_fmtNum(peakWindowPct, true)}% کارها)'
                            : '$peakWindowLabel ($peakWindowPct% of tasks)',
                        dotColor: _violetMid,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'قوی ترین روز هفته (کل سوابق)' : 'Best Weekday (All-Time)',
                        body: completedList.isEmpty
                            ? bestAllTimeWeekdayName
                            : (isFa
                                ? '$bestAllTimeWeekdayName (${_fmtNum(weekdayCounts[bestAllTimeWeekdayIdx], true)} کار)'
                                : '$bestAllTimeWeekdayName (${weekdayCounts[bestAllTimeWeekdayIdx]} tasks)'),
                        dotColor: _routineAmber,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: _dirChildren([
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'اصلی ترین فضای فعالیت' : 'Primary Focus Space',
                        body: topSpaceName,
                        dotColor: _doneEmerald,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'میانگین زمان هر کار' : 'Avg Task Duration',
                        body: isFa
                            ? '${_fmtNum(avgTaskMinutes, true)} دقیقه به ازای هر کار'
                            : '$avgTaskMinutes min per task',
                        dotColor: _cyanAccent,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                  ], isFa),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // 4. Progress & Analytics Charts Row (7-Day Chart + Time-of-Day Breakdown)
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Chart A: 7-Day Dual Bar Chart
              pw.Expanded(
                flex: 3,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(13),
                  decoration: pw.BoxDecoration(
                    color: _midnightIndigo,
                    borderRadius: pw.BorderRadius.circular(12),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: _dirChildren([
                          txt(
                            isFa ? 'نمودار روند ۷ روز اخیر' : '7-Day Activity Pulse',
                            size: 10.5,
                            bold: true,
                            color: PdfColors.white,
                          ),
                          pw.Row(
                            children: _dirChildren([
                              pw.Container(
                                width: 7,
                                height: 7,
                                decoration: const pw.BoxDecoration(
                                  color: _violetBloom,
                                  shape: pw.BoxShape.circle,
                                ),
                              ),
                              pw.SizedBox(width: 4),
                              txt(
                                isFa ? 'کارها' : 'Tasks',
                                size: 8,
                                color: _mutedOnDark,
                              ),
                              pw.SizedBox(width: 8),
                              pw.Container(
                                width: 7,
                                height: 7,
                                decoration: const pw.BoxDecoration(
                                  color: _doneEmerald,
                                  shape: pw.BoxShape.circle,
                                ),
                              ),
                              pw.SizedBox(width: 4),
                              txt(
                                isFa ? 'عادت ها' : 'Habits',
                                size: 8,
                                color: _mutedOnDark,
                              ),
                            ], isFa),
                          ),
                        ], isFa),
                      ),
                      pw.SizedBox(height: 12),
                      pw.SizedBox(
                        height: 104,
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: List.generate(points.length, (i) {
                            final p = points[i];
                            final taskH = p.completedTasks == 0
                                ? 5.0
                                : 10.0 + ((p.completedTasks / maxBarMetric) * 58.0);
                            final habitH = p.completedHabits == 0
                                ? 5.0
                                : 10.0 + ((p.completedHabits / maxBarMetric) * 58.0);
                            final isPeak =
                                i == stats.peakDayIndex && p.totalActions > 0;
                            return pw.Expanded(
                              child: pw.Column(
                                mainAxisAlignment: pw.MainAxisAlignment.end,
                                children: [
                                  txt(
                                    _fmtNum(p.totalActions, isFa),
                                    size: 8,
                                    bold: isPeak,
                                    color: isPeak ? _violetBloom : _mutedOnDark,
                                    textAlign: pw.TextAlign.center,
                                  ),
                                  pw.SizedBox(height: 4),
                                  pw.Row(
                                    mainAxisAlignment: pw.MainAxisAlignment.center,
                                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                                    children: [
                                      pw.Container(
                                        width: 8,
                                        height: taskH,
                                        decoration: pw.BoxDecoration(
                                          color: p.completedTasks > 0
                                              ? _violetBloom
                                              : _midnightNavy,
                                          borderRadius: pw.BorderRadius.circular(3),
                                        ),
                                      ),
                                      pw.SizedBox(width: 3),
                                      pw.Container(
                                        width: 8,
                                        height: habitH,
                                        decoration: pw.BoxDecoration(
                                          color: p.completedHabits > 0
                                              ? _doneEmerald
                                              : _midnightNavy,
                                          borderRadius: pw.BorderRadius.circular(3),
                                        ),
                                      ),
                                    ],
                                  ),
                                  pw.SizedBox(height: 5),
                                  txt(
                                    _weekdayShort(p.date, isFa),
                                    size: 8.5,
                                    bold: isPeak,
                                    color: isPeak ? PdfColors.white : _mutedOnDark,
                                    textAlign: pw.TextAlign.center,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 10),
              // Chart B: Time-of-day productivity pattern
              pw.Expanded(
                flex: 2,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(13),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(12),
                    border: pw.Border.all(color: _lavenderBorder, width: 1),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      txt(
                        isFa ? 'الگوی ساعات انجام کار' : 'Time-of-Day Pattern',
                        size: 10,
                        bold: true,
                        color: _midnightIndigo,
                      ),
                      pw.SizedBox(height: 10),
                      _buildHorizontalRatioBar(
                        label: isFa ? 'صبح' : 'Morning',
                        countText: '${_fmtNum(stats.morningCompletedCount, isFa)} (${_fmtNum(morningPct, isFa)}%)',
                        ratio: timeTotal == 0 ? 0.0 : stats.morningCompletedCount / timeTotal,
                        color: _routineAmber,
                        isFa: isFa,
                        txt: txt,
                      ),
                      pw.SizedBox(height: 9),
                      _buildHorizontalRatioBar(
                        label: isFa ? 'ظهر' : 'Afternoon',
                        countText: '${_fmtNum(stats.afternoonCompletedCount, isFa)} (${_fmtNum(afternoonPct, isFa)}%)',
                        ratio: timeTotal == 0 ? 0.0 : stats.afternoonCompletedCount / timeTotal,
                        color: _violetMid,
                        isFa: isFa,
                        txt: txt,
                      ),
                      pw.SizedBox(height: 9),
                      _buildHorizontalRatioBar(
                        label: isFa ? 'عصر و شب' : 'Evening',
                        countText: '${_fmtNum(stats.eveningCompletedCount, isFa)} (${_fmtNum(eveningPct, isFa)}%)',
                        ratio: timeTotal == 0 ? 0.0 : stats.eveningCompletedCount / timeTotal,
                        color: _midnightIndigo,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 12),

          // 5. Chart C: Space Performance Bars
          if (activeSpaces.isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(13),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(12),
                border: pw.Border.all(color: _lavenderBorder, width: 1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  txt(
                    isFa
                        ? 'توزیع زمان و تکمیل کارها بر اساس فضا'
                        : 'Time & Completion by Space',
                    size: 10.5,
                    bold: true,
                    color: _midnightIndigo,
                  ),
                  pw.SizedBox(height: 10),
                  ...activeSpaces.map((entry) {
                    final sp = entry.space;
                    final mins = stats.minutesBySpaceId[sp.id] ?? 0;
                    final done = stats.completedCountBySpaceId[sp.id] ?? 0;
                    final total = stats.totalCountBySpaceId[sp.id] ?? 0;
                    final ratio = mins == 0 ? 0.04 : (mins / maxSpaceMinutes);
                    final hours = (mins / 60).toStringAsFixed(1);
                    final barColor = PdfColor.fromInt(sp.accentColorHex);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 7),
                      child: pw.Row(
                        children: _dirChildren([
                          pw.SizedBox(
                            width: 68,
                            child: txt(
                              isFa ? sp.titleFa : sp.titleEn,
                              size: 9,
                              bold: true,
                              maxLines: 1,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Expanded(
                            child: _buildPdfProgressTrack(
                              ratio: ratio,
                              color: barColor,
                              height: 8,
                              isFa: isFa,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.SizedBox(
                            width: 44,
                            child: txt(
                              '${_fmtNum(done, isFa)} / ${_fmtNum(total, isFa)}',
                              size: 8.5,
                              color: _textSecondary,
                              textAlign: pw.TextAlign.center,
                            ),
                          ),
                          pw.SizedBox(width: 6),
                          pw.SizedBox(
                            width: 52,
                            child: txt(
                              isFa
                                  ? '${_fmtNum(hours, true)} ساعت'
                                  : '${hours}h',
                              size: 8.5,
                              bold: true,
                              textAlign: isFa
                                  ? pw.TextAlign.left
                                  : pw.TextAlign.right,
                            ),
                          ),
                        ], isFa),
                      ),
                    );
                  }),
                ],
              ),
            ),

          pw.SizedBox(height: 16),

          // 6. Full Recorded History Table Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: _dirChildren([
              txt(
                isFa
                    ? 'فهرست کامل سوابق کارهای انجام شده'
                    : 'Complete History of Completed Tasks',
                size: 11.5,
                bold: true,
                color: _midnightIndigo,
              ),
              txt(
                isFa
                    ? 'تعداد کل: ${_fmtNum(completedList.length, true)} مورد'
                    : 'Total: ${completedList.length} items',
                size: 9,
                bold: true,
                color: _violetMid,
              ),
            ], isFa),
          ),
          pw.SizedBox(height: 8),

          if (completedList.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: _lavenderMist,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: _lavenderBorder),
              ),
              child: txt(
                isFa
                    ? 'هنوز هیچ کار انجام شده ای ثبت نشده است.'
                    : 'No completed tasks have been recorded yet.',
                size: 9.5,
                color: _textSecondary,
                textAlign: pw.TextAlign.center,
              ),
            )
          else
            _buildHistoryTable(
              items: completedList,
              isFa: isFa,
              regularFont: regularFont,
              boldFont: boldFont,
              dir: dir,
              align: align,
            ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _buildPdfKpiCard({
    required String label,
    required String value,
    required String sub,
    required PdfColor accent,
    required pw.Widget Function(
      String text, {
      double size,
      bool bold,
      PdfColor color,
      pw.TextAlign? textAlign,
      int? maxLines,
    }) txt,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _lavenderBorder, width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            height: 3,
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(height: 7),
          txt(label, size: 8, color: _textSecondary, maxLines: 1),
          pw.SizedBox(height: 4),
          txt(value, size: 12, bold: true, color: _midnightIndigo, maxLines: 1),
          pw.SizedBox(height: 3),
          txt(sub, size: 8, bold: true, color: accent, maxLines: 1),
        ],
      ),
    );
  }

  pw.Widget _buildInsightTile({
    required String title,
    required String body,
    required PdfColor dotColor,
    required bool isFa,
    required pw.Widget Function(
      String text, {
      double size,
      bool bold,
      PdfColor color,
      pw.TextAlign? textAlign,
      int? maxLines,
    }) txt,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _lavenderSoft, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment:
                isFa ? pw.MainAxisAlignment.end : pw.MainAxisAlignment.start,
            children: _dirChildren([
              pw.Container(
                width: 6,
                height: 6,
                decoration: pw.BoxDecoration(
                  color: dotColor,
                  shape: pw.BoxShape.circle,
                ),
              ),
              pw.SizedBox(width: 5),
              pw.Expanded(
                child: txt(title, size: 8, color: _textSecondary, maxLines: 1),
              ),
            ], isFa),
          ),
          pw.SizedBox(height: 4),
          txt(body, size: 9, bold: true, color: _midnightIndigo, maxLines: 2),
        ],
      ),
    );
  }

  pw.Widget _buildHorizontalRatioBar({
    required String label,
    required String countText,
    required double ratio,
    required PdfColor color,
    required bool isFa,
    required pw.Widget Function(
      String text, {
      double size,
      bool bold,
      PdfColor color,
      pw.TextAlign? textAlign,
      int? maxLines,
    }) txt,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: _dirChildren([
            txt(label, size: 8.5, bold: true, color: _textPrimary),
            txt(countText, size: 8, color: _textSecondary),
          ], isFa),
        ),
        pw.SizedBox(height: 4),
        _buildPdfProgressTrack(
          ratio: ratio,
          color: color,
          height: 7,
          isFa: isFa,
        ),
      ],
    );
  }

  pw.Widget _buildPdfProgressTrack({
    required double ratio,
    required PdfColor color,
    required double height,
    required bool isFa,
  }) {
    final filledFlex = (ratio.clamp(0.05, 1.0) * 100).round().clamp(5, 100);
    final emptyFlex = 100 - filledFlex;
    final children = <pw.Widget>[
      pw.Expanded(
        flex: filledFlex,
        child: pw.Container(
          height: height,
          decoration: pw.BoxDecoration(
            color: color,
            borderRadius: pw.BorderRadius.circular(height / 2),
          ),
        ),
      ),
      if (emptyFlex > 0) pw.Spacer(flex: emptyFlex),
    ];

    return pw.Container(
      height: height,
      decoration: pw.BoxDecoration(
        color: _lavenderSoft,
        borderRadius: pw.BorderRadius.circular(height / 2),
      ),
      child: pw.Row(children: _dirChildren(children, isFa)),
    );
  }

  pw.Widget _buildHistoryTable({
    required List<TaskWithDetails> items,
    required bool isFa,
    required pw.Font regularFont,
    required pw.Font boldFont,
    required pw.TextDirection dir,
    required pw.TextAlign align,
  }) {
    String priorityLabel(TaskWithDetails item) {
      if (item.task.isRoutine) return isFa ? 'روتین' : 'Routine';
      return switch (item.task.priority) {
        TaskPriority.urgent => isFa ? 'فوری' : 'Urgent',
        TaskPriority.high => isFa ? 'بالا' : 'High',
        TaskPriority.medium => isFa ? 'متوسط' : 'Medium',
        TaskPriority.low => isFa ? 'کم' : 'Low',
      };
    }

    pw.Widget cellText(
      String s, {
      bool bold = false,
      PdfColor color = _textPrimary,
      pw.TextAlign? cellAlign,
      double size = 8.5,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: pw.Text(
          _sanitizeForPdf(s),
          textDirection: dir,
          textAlign: cellAlign ?? align,
          style: pw.TextStyle(
            font: bold ? boldFont : regularFont,
            fontSize: size,
            color: color,
          ),
        ),
      );
    }

    final headerCells = isFa
        ? [
            cellText('تاریخ و ساعت تکمیل', bold: true, color: PdfColors.white),
            cellText('مدت', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('اولویت', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('فضا', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('عنوان کار', bold: true, color: PdfColors.white),
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
          ]
        : [
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Task Title', bold: true, color: PdfColors.white),
            cellText('Space', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Priority', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Duration', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Completed At', bold: true, color: PdfColors.white),
          ];

    final columnWidths = isFa
        ? const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(2.1),
            1: pw.FlexColumnWidth(0.95),
            2: pw.FlexColumnWidth(1.0),
            3: pw.FlexColumnWidth(1.2),
            4: pw.FlexColumnWidth(3.1),
            5: pw.FlexColumnWidth(0.55),
          }
        : const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(0.55),
            1: pw.FlexColumnWidth(3.1),
            2: pw.FlexColumnWidth(1.2),
            3: pw.FlexColumnWidth(1.0),
            4: pw.FlexColumnWidth(0.95),
            5: pw.FlexColumnWidth(2.1),
          };

    final rows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _midnightIndigo),
        children: headerCells,
      ),
    ];

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final t = item.task;
      final doneAt = t.completedAt ?? t.scheduledDate ?? t.createdAt;
      final dateStr =
          DamchinFormatters.formatFullDateWithYearByLocale(doneAt, isFa: isFa);
      final timeStr = _fmtNum(
        '${doneAt.hour.toString().padLeft(2, '0')}:${doneAt.minute.toString().padLeft(2, '0')}',
        isFa,
      );
      final spaceTitle = isFa ? item.space.titleFa : item.space.titleEn;
      final durText = isFa
          ? '${_fmtNum(t.durationMinutes, true)} د'
          : '${t.durationMinutes}m';
      final pColor = t.priority == TaskPriority.urgent
          ? _urgentCoral
          : (t.isRoutine ? _routineAmber : _textSecondary);
      final rowBg = i.isEven ? PdfColors.white : _lavenderMist;

      final rowCells = isFa
          ? [
              cellText('$dateStr • $timeStr', size: 8, color: _textSecondary),
              cellText(
                durText,
                size: 8,
                bold: true,
                color: _doneEmerald,
                cellAlign: pw.TextAlign.center,
              ),
              cellText(
                priorityLabel(item),
                size: 8,
                bold: true,
                color: pColor,
                cellAlign: pw.TextAlign.center,
              ),
              cellText(spaceTitle, size: 8, cellAlign: pw.TextAlign.center),
              cellText(t.title, bold: true, size: 8.5),
              cellText(
                _fmtNum(i + 1, true),
                size: 8,
                color: _textSecondary,
                cellAlign: pw.TextAlign.center,
              ),
            ]
          : [
              cellText('${i + 1}', size: 8, color: _textSecondary, cellAlign: pw.TextAlign.center),
              cellText(t.title, bold: true, size: 8.5),
              cellText(spaceTitle, size: 8, cellAlign: pw.TextAlign.center),
              cellText(
                priorityLabel(item),
                size: 8,
                bold: true,
                color: pColor,
                cellAlign: pw.TextAlign.center,
              ),
              cellText(
                durText,
                size: 8,
                bold: true,
                color: _doneEmerald,
                cellAlign: pw.TextAlign.center,
              ),
              cellText('$dateStr • $timeStr', size: 8, color: _textSecondary),
            ];

      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: rowBg),
          children: rowCells,
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _lavenderBorder, width: 0.6),
      columnWidths: columnWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  Future<Uint8List> buildFocusReportBytes({
    required List<FocusSession> sessions,
    required List<TaskWithDetails> allTasks,
    required List<SpaceWithCount> spaces,
    required bool isFa,
  }) async {
    final (regularFont, boldFont) = await _loadFonts();
    final orderedSessions = [...sessions]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final doc = pw.Document(
      title: isFa
          ? 'گزارش تحلیلی پومودورو و تمرکز دم‌چین'
          : 'Damchin Focus & Pomodoro Analytics Report',
      author: 'Damchin',
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    final now = DateTime.now();
    final dir = isFa ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final align = isFa ? pw.TextAlign.right : pw.TextAlign.left;

    final taskById = <String, TaskWithDetails>{
      for (final item in allTasks) item.task.id: item,
    };
    final spaceById = <String, Space>{
      for (final entry in spaces) entry.space.id: entry.space,
    };

    String presetLabel(FocusPreset preset) => switch (preset) {
          FocusPreset.classic25 => isFa ? 'پومودورو ۲۵/۵' : 'Classic 25/5',
          FocusPreset.deep50 => isFa ? 'عمیق ۵۰/۱۰' : 'Deep 50/10',
          FocusPreset.freeflow => isFa ? 'جریان آزاد' : 'Freeflow',
          FocusPreset.custom => isFa ? 'تایمر شخصی‌سازی‌شده' : 'Custom Timer',
        };

    final totalMinutes =
        orderedSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final totalSessions = orderedSessions.length;
    final avgSessionMins =
        totalSessions == 0 ? 0 : (totalMinutes / totalSessions).round();
    final longestSessionMins = orderedSessions.fold<int>(
      0,
      (best, s) => s.durationMinutes > best ? s.durationMinutes : best,
    );
    final linkedTasksCount =
        orderedSessions.where((s) => s.taskId != null).length;

    // Group sessions by calendar day across ALL recorded days
    final sessionsByDayKey = <String, List<FocusSession>>{};
    final minutesByDayKey = <String, int>{};
    final dayDateByKey = <String, DateTime>{};
    final presetCounts = <FocusPreset, int>{
      FocusPreset.classic25: 0,
      FocusPreset.deep50: 0,
      FocusPreset.freeflow: 0,
      FocusPreset.custom: 0,
    };
    final presetMinutes = <FocusPreset, int>{
      FocusPreset.classic25: 0,
      FocusPreset.deep50: 0,
      FocusPreset.freeflow: 0,
      FocusPreset.custom: 0,
    };
    final spaceMinutes = <String, int>{};
    final spaceSessions = <String, int>{};
    final weekdayMinutes = List<int>.filled(7, 0);
    int morningCount = 0;
    int afternoonCount = 0;
    int eveningCount = 0;

    for (final s in orderedSessions) {
      final dt = s.completedAt;
      final day = DateTime(dt.year, dt.month, dt.day);
      final dayKey = DamchinDatabase.toDateKey(day);
      dayDateByKey.putIfAbsent(dayKey, () => day);
      sessionsByDayKey.putIfAbsent(dayKey, () => []).add(s);
      minutesByDayKey.update(
        dayKey,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );

      presetCounts.update(s.preset, (v) => v + 1, ifAbsent: () => 1);
      presetMinutes.update(
        s.preset,
        (v) => v + s.durationMinutes,
        ifAbsent: () => s.durationMinutes,
      );

      final resolvedSpaceId = s.spaceId ??
          (s.taskId != null ? taskById[s.taskId!]?.space.id : null);
      if (resolvedSpaceId != null) {
        spaceMinutes.update(
          resolvedSpaceId,
          (v) => v + s.durationMinutes,
          ifAbsent: () => s.durationMinutes,
        );
        spaceSessions.update(resolvedSpaceId, (v) => v + 1, ifAbsent: () => 1);
      }

      weekdayMinutes[(dt.weekday + 1) % 7] += s.durationMinutes;
      final minuteOfDay = dt.hour * 60 + dt.minute;
      if (minuteOfDay < 12 * 60) {
        morningCount++;
      } else if (minuteOfDay < 17 * 60) {
        afternoonCount++;
      } else {
        eveningCount++;
      }
    }

    final sortedDayKeysDesc = dayDateByKey.keys.toList()
      ..sort((a, b) => dayDateByKey[b]!.compareTo(dayDateByKey[a]!));
    final activeDaysCount = sortedDayKeysDesc.length;
    final avgPerActiveDay =
        activeDaysCount == 0 ? 0 : (totalMinutes / activeDaysCount).round();

    String? bestDayKey;
    int bestDayMins = 0;
    for (final key in sortedDayKeysDesc) {
      final mins = minutesByDayKey[key] ?? 0;
      if (mins > bestDayMins) {
        bestDayMins = mins;
        bestDayKey = key;
      }
    }

    int bestWeekdayIdx = 0;
    for (var i = 1; i < 7; i++) {
      if (weekdayMinutes[i] > weekdayMinutes[bestWeekdayIdx]) {
        bestWeekdayIdx = i;
      }
    }
    const faWeekFull = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه شنبه',
      'چهارشنبه',
      'پنج شنبه',
      'جمعه',
    ];
    const enWeekFull = [
      'Saturday',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    ];

    final morningPct =
        totalSessions == 0 ? 0 : ((morningCount / totalSessions) * 100).round();
    final afternoonPct = totalSessions == 0
        ? 0
        : ((afternoonCount / totalSessions) * 100).round();
    final eveningPct =
        totalSessions == 0 ? 0 : ((eveningCount / totalSessions) * 100).round();

    String peakWindowLabel;
    int peakWindowPct;
    if (morningCount >= afternoonCount && morningCount >= eveningCount) {
      peakWindowLabel = isFa ? 'صبح (قبل از ۱۲)' : 'Morning (< 12:00)';
      peakWindowPct = morningPct;
    } else if (afternoonCount >= eveningCount) {
      peakWindowLabel = isFa ? 'ظهر (۱۲ تا ۱۷)' : 'Afternoon (12:00-17:00)';
      peakWindowPct = afternoonPct;
    } else {
      peakWindowLabel = isFa ? 'عصر و شب (بعد از ۱۷)' : 'Evening (17:00+)';
      peakWindowPct = eveningPct;
    }

    var dominantPreset = FocusPreset.classic25;
    var dominantCount = -1;
    for (final entry in presetCounts.entries) {
      if (entry.value > dominantCount) {
        dominantCount = entry.value;
        dominantPreset = entry.key;
      }
    }
    final dominantPct = totalSessions == 0
        ? 0
        : ((dominantCount / totalSessions) * 100).round();

    String? topSpaceId;
    var topSpaceMins = -1;
    for (final entry in spaceMinutes.entries) {
      if (entry.value > topSpaceMins) {
        topSpaceMins = entry.value;
        topSpaceId = entry.key;
      }
    }
    final topSpaceObj = topSpaceId == null ? null : spaceById[topSpaceId];
    final topSpaceLabel = topSpaceObj == null
        ? (isFa ? 'تمرکز عمومی' : 'General Focus')
        : (isFa ? topSpaceObj.titleFa : topSpaceObj.titleEn);

    // Chart points: up to last 10 days (either last 10 active days chronologically, or last 7 days if empty)
    final chartDays = sortedDayKeysDesc.isEmpty
        ? List.generate(7, (i) {
            final d = DateTime(now.year, now.month, now.day)
                .subtract(Duration(days: 6 - i));
            return d;
          })
        : sortedDayKeysDesc
            .take(10)
            .toList()
            .reversed
            .map((k) => dayDateByKey[k]!)
            .toList();
    final maxChartDayMins = chartDays.fold<int>(1, (best, d) {
      final mins = minutesByDayKey[DamchinDatabase.toDateKey(d)] ?? 0;
      return mins > best ? mins : best;
    });

    final activeSpaces =
        spaces.where((s) => s.space.systemKey != 'archive').toList();
    final maxSpaceMins =
        spaceMinutes.values.fold<int>(1, (best, v) => v > best ? v : best);

    final totalHours = totalMinutes ~/ 60;
    final totalRemMins = totalMinutes % 60;
    final generatedDateStr =
        DamchinFormatters.formatFullDateWithYearByLocale(now, isFa: isFa);
    final generatedTimeStr = _fmtNum(
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      isFa,
    );

    pw.Widget txt(
      String text, {
      double size = 10,
      bool bold = false,
      PdfColor color = _textPrimary,
      pw.TextAlign? textAlign,
      int? maxLines,
    }) {
      return pw.Text(
        _sanitizeForPdf(text),
        textDirection: dir,
        textAlign: textAlign ?? align,
        maxLines: maxLines,
        style: pw.TextStyle(
          font: bold ? boldFont : regularFont,
          fontSize: size,
          color: color,
          lineSpacing: 2.4,
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 28),
        textDirection: dir,
        header: (context) {
          if (context.pageNumber == 1) return pw.SizedBox();
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: pw.BoxDecoration(
              color: _midnightIndigo,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: _dirChildren([
                txt(
                  isFa
                      ? 'دم چین • ادامه گزارش تحلیلی تمرکز و پومودورو'
                      : 'Damchin • Focus Analytics Report (Cont.)',
                  size: 9.5,
                  bold: true,
                  color: PdfColors.white,
                ),
                txt(generatedDateStr, size: 8.5, color: _mutedOnDark),
              ], isFa),
            ),
          );
        },
        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _lavenderBorder, width: 0.8),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: _dirChildren([
                txt(
                  isFa
                      ? 'گزارش آفلاین تمرکز عمیق • اپلیکیشن دم چین'
                      : 'Generated offline by Damchin Focus Room',
                  size: 8,
                  color: _textSecondary,
                ),
                txt(
                  isFa
                      ? 'صفحه ${_fmtNum(context.pageNumber, true)} از ${_fmtNum(context.pagesCount, true)}'
                      : 'Page ${context.pageNumber} of ${context.pagesCount}',
                  size: 8,
                  bold: true,
                  color: _violetMid,
                ),
              ], isFa),
            ),
          );
        },
        build: (context) => [
          // 1. Midnight Indigo Hero Header Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: _midnightIndigo,
              borderRadius: pw.BorderRadius.circular(16),
              border: pw.Border.all(color: _violetBloom, width: 1.2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: _dirChildren([
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: isFa
                            ? pw.CrossAxisAlignment.end
                            : pw.CrossAxisAlignment.start,
                        children: [
                          txt(
                            isFa
                                ? 'گزارش جامع تمرکز و پومودورو'
                                : 'Focus & Pomodoro Analytics Report',
                            size: 16,
                            bold: true,
                            color: PdfColors.white,
                          ),
                          pw.SizedBox(height: 4),
                          txt(
                            isFa
                                ? 'تحلیل آماری جلسات تمرکز در تمام روزهای ثبت شده در دم چین'
                                : 'Statistical analysis across every recorded Pomodoro day in Damchin',
                            size: 9.5,
                            color: _mutedOnDark,
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: pw.BoxDecoration(
                        color: _midnightNavy,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: _violetMid, width: 1),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          txt(
                            isFa ? 'تاریخ گزارش' : 'Report Date',
                            size: 7.5,
                            color: _mutedOnDark,
                            textAlign: pw.TextAlign.center,
                          ),
                          pw.SizedBox(height: 2),
                          txt(
                            '$generatedDateStr • $generatedTimeStr',
                            size: 9,
                            bold: true,
                            color: PdfColors.white,
                            textAlign: pw.TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _midnightDeep,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: _dirChildren([
                      txt(
                        isFa
                            ? 'کل روزهای فعال پومودورو: ${_fmtNum(activeDaysCount, true)} روز'
                            : 'Active Focus Days: $activeDaysCount days',
                        size: 9,
                        bold: true,
                        color: _violetBloom,
                      ),
                      txt(
                        isFa
                            ? 'کل جلسات ثبت شده: ${_fmtNum(totalSessions, true)} جلسه'
                            : 'Total Sessions: $totalSessions sprints',
                        size: 9,
                        bold: true,
                        color: _doneEmerald,
                      ),
                    ], isFa),
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // 2. 4 KPI Summary Cards
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'مجموع زمان تمرکز' : 'Total Focus Time',
                  value: isFa
                      ? '${_fmtNum(totalHours, true)} س ${_fmtNum(totalRemMins, true)} د'
                      : '${totalHours}h ${totalRemMins}m',
                  sub: isFa
                      ? '${_fmtNum(totalMinutes, true)} دقیقه کل'
                      : '$totalMinutes total min',
                  accent: _violetMid,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'تعداد کل جلسات' : 'Total Sessions',
                  value: _fmtNum(totalSessions, isFa),
                  sub: isFa
                      ? '${_fmtNum(linkedTasksCount, true)} متصل به کار'
                      : '$linkedTasksCount task-linked',
                  accent: _doneEmerald,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'میانگین هر جلسه' : 'Avg Sprint Length',
                  value: isFa
                      ? '${_fmtNum(avgSessionMins, true)} دقیقه'
                      : '${avgSessionMins}m',
                  sub: isFa
                      ? 'طولانی ترین: ${_fmtNum(longestSessionMins, true)} د'
                      : 'Best: ${longestSessionMins}m',
                  accent: _cyanAccent,
                  txt: txt,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildPdfKpiCard(
                  label: isFa ? 'میانگین روز فعال' : 'Daily Focus Avg',
                  value: isFa
                      ? '${_fmtNum(avgPerActiveDay, true)} دقیقه'
                      : '${avgPerActiveDay}m',
                  sub: isFa
                      ? 'اوج روزانه: ${_fmtNum(bestDayMins, true)} د'
                      : 'Peak day: ${bestDayMins}m',
                  accent: _routineAmber,
                  txt: txt,
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 14),

          // 3. Behavioral Focus Insights Card
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _lavenderMist,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: _lavenderBorder, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: isFa
                      ? pw.MainAxisAlignment.end
                      : pw.MainAxisAlignment.start,
                  children: _dirChildren([
                    pw.Container(
                      width: 4,
                      height: 16,
                      decoration: pw.BoxDecoration(
                        color: _violetMid,
                        borderRadius: pw.BorderRadius.circular(2),
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    txt(
                      isFa
                          ? 'تحلیل رفتاری و الگوی تمرکز شما'
                          : 'Focus Behavioral Analysis',
                      size: 11.5,
                      bold: true,
                      color: _midnightIndigo,
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  children: _dirChildren([
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'ساعت طلایی تمرکز' : 'Golden Focus Window',
                        body: totalSessions == 0
                            ? (isFa ? 'بدون داده' : 'No data')
                            : (isFa
                                ? '$peakWindowLabel (${_fmtNum(peakWindowPct, true)}% جلسات)'
                                : '$peakWindowLabel ($peakWindowPct% sessions)'),
                        dotColor: _violetMid,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa
                            ? 'پربازده ترین روز و تاریخ'
                            : 'Peak Focus Day',
                        body: bestDayKey == null
                            ? (isFa ? 'بدون داده' : 'No data')
                            : (isFa
                                ? '${DamchinFormatters.formatFullDateWithYearByLocale(dayDateByKey[bestDayKey]!, isFa: true)} (${_fmtNum(bestDayMins, true)} د)'
                                : '${DamchinFormatters.formatFullDateWithYearByLocale(dayDateByKey[bestDayKey]!, isFa: false)} (${bestDayMins}m)'),
                        dotColor: _routineAmber,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                  ], isFa),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: _dirChildren([
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa ? 'تکنیک پرکاربرد' : 'Primary Technique',
                        body: totalSessions == 0
                            ? (isFa ? 'بدون داده' : 'No data')
                            : (isFa
                                ? '${presetLabel(dominantPreset)} (${_fmtNum(dominantPct, true)}%)'
                                : '${presetLabel(dominantPreset)} ($dominantPct%)'),
                        dotColor: _doneEmerald,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: _buildInsightTile(
                        title: isFa
                            ? 'اصلی ترین فضای تمرکز و روز هفته'
                            : 'Top Space & Weekday',
                        body: totalSessions == 0
                            ? (isFa ? 'بدون داده' : 'No data')
                            : '$topSpaceLabel • ${(isFa ? faWeekFull : enWeekFull)[bestWeekdayIdx]}',
                        dotColor: _cyanAccent,
                        isFa: isFa,
                        txt: txt,
                      ),
                    ),
                  ], isFa),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // 4. Charts Row: Daily Focus Minutes Pulse + Technique / Time-of-Day Breakdown
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(13),
                  decoration: pw.BoxDecoration(
                    color: _midnightIndigo,
                    borderRadius: pw.BorderRadius.circular(12),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: _dirChildren([
                          txt(
                            isFa
                                ? 'نمودار دقایق تمرکز روزانه'
                                : 'Daily Focus Minutes Pulse',
                            size: 10.5,
                            bold: true,
                            color: PdfColors.white,
                          ),
                          txt(
                            isFa ? 'روزهای ثبت شده' : 'Recorded Days',
                            size: 8,
                            color: _mutedOnDark,
                          ),
                        ], isFa),
                      ),
                      pw.SizedBox(height: 12),
                      pw.SizedBox(
                        height: 108,
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: List.generate(chartDays.length, (i) {
                            final d = chartDays[i];
                            final key = DamchinDatabase.toDateKey(d);
                            final mins = minutesByDayKey[key] ?? 0;
                            final isPeak = key == bestDayKey && mins > 0;
                            final barH = mins == 0
                                ? 6.0
                                : 12.0 + ((mins / maxChartDayMins) * 58.0);
                            return pw.Expanded(
                              child: pw.Column(
                                mainAxisAlignment: pw.MainAxisAlignment.end,
                                children: [
                                  txt(
                                    _fmtNum(mins, isFa),
                                    size: 7.5,
                                    bold: isPeak,
                                    color: isPeak
                                        ? _routineAmber
                                        : _mutedOnDark,
                                    textAlign: pw.TextAlign.center,
                                  ),
                                  pw.SizedBox(height: 4),
                                  pw.Container(
                                    width: chartDays.length > 7 ? 12 : 16,
                                    height: barH,
                                    decoration: pw.BoxDecoration(
                                      color: mins == 0
                                          ? _midnightNavy
                                          : (isPeak
                                              ? _doneEmerald
                                              : _violetBloom),
                                      borderRadius: pw.BorderRadius.circular(4),
                                    ),
                                  ),
                                  pw.SizedBox(height: 5),
                                  txt(
                                    _weekdayShort(d, isFa),
                                    size: 8,
                                    bold: isPeak,
                                    color: isPeak
                                        ? PdfColors.white
                                        : _mutedOnDark,
                                    textAlign: pw.TextAlign.center,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                flex: 2,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(13),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(12),
                    border: pw.Border.all(color: _lavenderBorder, width: 1),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      txt(
                        isFa ? 'توزیع تکنیک و ساعت' : 'Technique & Time Split',
                        size: 10,
                        bold: true,
                        color: _midnightIndigo,
                      ),
                      pw.SizedBox(height: 9),
                      _buildHorizontalRatioBar(
                        label: presetLabel(FocusPreset.classic25),
                        countText: isFa
                            ? '${_fmtNum(presetCounts[FocusPreset.classic25] ?? 0, true)} (${_fmtNum(presetMinutes[FocusPreset.classic25] ?? 0, true)} د)'
                            : '${presetCounts[FocusPreset.classic25] ?? 0} (${presetMinutes[FocusPreset.classic25] ?? 0}m)',
                        ratio: totalSessions == 0
                            ? 0.0
                            : (presetCounts[FocusPreset.classic25] ?? 0) /
                                totalSessions,
                        color: _violetMid,
                        isFa: isFa,
                        txt: txt,
                      ),
                      pw.SizedBox(height: 7),
                      _buildHorizontalRatioBar(
                        label: presetLabel(FocusPreset.deep50),
                        countText: isFa
                            ? '${_fmtNum(presetCounts[FocusPreset.deep50] ?? 0, true)} (${_fmtNum(presetMinutes[FocusPreset.deep50] ?? 0, true)} د)'
                            : '${presetCounts[FocusPreset.deep50] ?? 0} (${presetMinutes[FocusPreset.deep50] ?? 0}m)',
                        ratio: totalSessions == 0
                            ? 0.0
                            : (presetCounts[FocusPreset.deep50] ?? 0) /
                                totalSessions,
                        color: _doneEmerald,
                        isFa: isFa,
                        txt: txt,
                      ),
                      pw.SizedBox(height: 7),
                      _buildHorizontalRatioBar(
                        label: presetLabel(FocusPreset.freeflow),
                        countText: isFa
                            ? '${_fmtNum(presetCounts[FocusPreset.freeflow] ?? 0, true)} (${_fmtNum(presetMinutes[FocusPreset.freeflow] ?? 0, true)} د)'
                            : '${presetCounts[FocusPreset.freeflow] ?? 0} (${presetMinutes[FocusPreset.freeflow] ?? 0}m)',
                        ratio: totalSessions == 0
                            ? 0.0
                            : (presetCounts[FocusPreset.freeflow] ?? 0) /
                                totalSessions,
                        color: _cyanAccent,
                        isFa: isFa,
                        txt: txt,
                      ),
                      if ((presetCounts[FocusPreset.custom] ?? 0) > 0) ...[
                        pw.SizedBox(height: 7),
                        _buildHorizontalRatioBar(
                          label: presetLabel(FocusPreset.custom),
                          countText: isFa
                              ? '${_fmtNum(presetCounts[FocusPreset.custom] ?? 0, true)} (${_fmtNum(presetMinutes[FocusPreset.custom] ?? 0, true)} د)'
                              : '${presetCounts[FocusPreset.custom] ?? 0} (${presetMinutes[FocusPreset.custom] ?? 0}m)',
                          ratio: totalSessions == 0
                              ? 0.0
                              : (presetCounts[FocusPreset.custom] ?? 0) /
                                  totalSessions,
                          color: _routineAmber,
                          isFa: isFa,
                          txt: txt,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 12),

          // 5. Focus Minutes by Space
          if (activeSpaces.isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(13),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(12),
                border: pw.Border.all(color: _lavenderBorder, width: 1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  txt(
                    isFa
                        ? 'توزیع زمان تمرکز بر اساس فضاها'
                        : 'Focus Time Breakdown by Space',
                    size: 10.5,
                    bold: true,
                    color: _midnightIndigo,
                  ),
                  pw.SizedBox(height: 9),
                  ...activeSpaces.map((entry) {
                    final sp = entry.space;
                    final mins = spaceMinutes[sp.id] ?? 0;
                    final cnt = spaceSessions[sp.id] ?? 0;
                    final ratio = mins == 0 ? 0.04 : (mins / maxSpaceMins);
                    final barColor = PdfColor.fromInt(sp.accentColorHex);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 7),
                      child: pw.Row(
                        children: _dirChildren([
                          pw.SizedBox(
                            width: 68,
                            child: txt(
                              isFa ? sp.titleFa : sp.titleEn,
                              size: 9,
                              bold: true,
                              maxLines: 1,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Expanded(
                            child: _buildPdfProgressTrack(
                              ratio: ratio,
                              color: barColor,
                              height: 8,
                              isFa: isFa,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.SizedBox(
                            width: 52,
                            child: txt(
                              isFa
                                  ? '${_fmtNum(cnt, true)} جلسه'
                                  : '$cnt spr',
                              size: 8.5,
                              color: _textSecondary,
                              textAlign: pw.TextAlign.center,
                            ),
                          ),
                          pw.SizedBox(width: 6),
                          pw.SizedBox(
                            width: 56,
                            child: txt(
                              isFa
                                  ? '${_fmtNum(mins, true)} دقیقه'
                                  : '${mins}m',
                              size: 8.5,
                              bold: true,
                              textAlign: isFa
                                  ? pw.TextAlign.left
                                  : pw.TextAlign.right,
                            ),
                          ),
                        ], isFa),
                      ),
                    );
                  }),
                ],
              ),
            ),

          pw.SizedBox(height: 14),

          // 6. All Active Focus Days Summary Table
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: _dirChildren([
              txt(
                isFa
                    ? 'خلاصه عملکرد در تمام روزهای تمرکز'
                    : 'Daily Summary Across All Focus Days',
                size: 11,
                bold: true,
                color: _midnightIndigo,
              ),
              txt(
                isFa
                    ? '${_fmtNum(activeDaysCount, true)} روز ثبت شده'
                    : '$activeDaysCount active days',
                size: 9,
                bold: true,
                color: _violetMid,
              ),
            ], isFa),
          ),
          pw.SizedBox(height: 7),

          if (sortedDayKeysDesc.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: _lavenderMist,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: _lavenderBorder),
              ),
              child: txt(
                isFa
                    ? 'هنوز هیچ جلسه تمرکزی در برنامه ثبت نشده است.'
                    : 'No focus sessions have been recorded yet.',
                size: 9.5,
                color: _textSecondary,
                textAlign: pw.TextAlign.center,
              ),
            )
          else ...[
            _buildFocusDailySummaryTable(
              dayKeys: sortedDayKeysDesc,
              dayDateByKey: dayDateByKey,
              sessionsByDayKey: sessionsByDayKey,
              minutesByDayKey: minutesByDayKey,
              presetLabel: presetLabel,
              isFa: isFa,
              regularFont: regularFont,
              boldFont: boldFont,
              dir: dir,
              align: align,
            ),
            pw.SizedBox(height: 14),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: _dirChildren([
                txt(
                  isFa
                      ? 'فهرست کامل جلسات تمرکز پومودورو'
                      : 'Complete Log of Focus Sessions',
                  size: 11,
                  bold: true,
                  color: _midnightIndigo,
                ),
                txt(
                  isFa
                      ? 'تعداد کل: ${_fmtNum(totalSessions, true)} جلسه'
                      : 'Total: $totalSessions sessions',
                  size: 9,
                  bold: true,
                  color: _doneEmerald,
                ),
              ], isFa),
            ),
            pw.SizedBox(height: 7),
            _buildFocusSessionsTable(
              sessions: orderedSessions,
              taskById: taskById,
              spaceById: spaceById,
              presetLabel: presetLabel,
              isFa: isFa,
              regularFont: regularFont,
              boldFont: boldFont,
              dir: dir,
              align: align,
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _buildFocusDailySummaryTable({
    required List<String> dayKeys,
    required Map<String, DateTime> dayDateByKey,
    required Map<String, List<FocusSession>> sessionsByDayKey,
    required Map<String, int> minutesByDayKey,
    required String Function(FocusPreset) presetLabel,
    required bool isFa,
    required pw.Font regularFont,
    required pw.Font boldFont,
    required pw.TextDirection dir,
    required pw.TextAlign align,
  }) {
    pw.Widget cellText(
      String s, {
      bool bold = false,
      PdfColor color = _textPrimary,
      pw.TextAlign? cellAlign,
      double size = 8.5,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: pw.Text(
          _sanitizeForPdf(s),
          textDirection: dir,
          textAlign: cellAlign ?? align,
          style: pw.TextStyle(
            font: bold ? boldFont : regularFont,
            fontSize: size,
            color: color,
          ),
        ),
      );
    }

    final headers = isFa
        ? [
            cellText('تکنیک ها', bold: true, color: PdfColors.white),
            cellText('مجموع تمرکز', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('جلسات', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('روز و تاریخ', bold: true, color: PdfColors.white),
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
          ]
        : [
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Day & Date', bold: true, color: PdfColors.white),
            cellText('Sessions', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Focus Time', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Techniques', bold: true, color: PdfColors.white),
          ];

    final widths = isFa
        ? const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(2.4),
            1: pw.FlexColumnWidth(1.2),
            2: pw.FlexColumnWidth(0.9),
            3: pw.FlexColumnWidth(2.2),
            4: pw.FlexColumnWidth(0.5),
          }
        : const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(0.5),
            1: pw.FlexColumnWidth(2.2),
            2: pw.FlexColumnWidth(0.9),
            3: pw.FlexColumnWidth(1.2),
            4: pw.FlexColumnWidth(2.4),
          };

    final rows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _midnightIndigo),
        children: headers,
      ),
    ];

    for (var i = 0; i < dayKeys.length; i++) {
      final key = dayKeys[i];
      final day = dayDateByKey[key]!;
      final daySessions = sessionsByDayKey[key] ?? const [];
      final mins = minutesByDayKey[key] ?? 0;
      final dateStr = DamchinFormatters.formatFullDateWithYearByLocale(day, isFa: isFa);
      final weekDay = _weekdayFull(day, isFa);
      final usedPresets = daySessions.map((s) => presetLabel(s.preset)).toSet().join(' • ');
      final durStr = isFa ? '${_fmtNum(mins, true)} دقیقه' : '${mins}m';
      final rowBg = i.isEven ? PdfColors.white : _lavenderMist;

      final cells = isFa
          ? [
              cellText(usedPresets, size: 8, color: _textSecondary),
              cellText(durStr, size: 8.5, bold: true, color: _doneEmerald, cellAlign: pw.TextAlign.center),
              cellText(_fmtNum(daySessions.length, true), size: 8.5, bold: true, cellAlign: pw.TextAlign.center),
              cellText('$weekDay • $dateStr', size: 8.5, bold: true),
              cellText(_fmtNum(i + 1, true), size: 8, color: _textSecondary, cellAlign: pw.TextAlign.center),
            ]
          : [
              cellText('${i + 1}', size: 8, color: _textSecondary, cellAlign: pw.TextAlign.center),
              cellText('$weekDay • $dateStr', size: 8.5, bold: true),
              cellText('${daySessions.length}', size: 8.5, bold: true, cellAlign: pw.TextAlign.center),
              cellText(durStr, size: 8.5, bold: true, color: _doneEmerald, cellAlign: pw.TextAlign.center),
              cellText(usedPresets, size: 8, color: _textSecondary),
            ];
      rows.add(pw.TableRow(decoration: pw.BoxDecoration(color: rowBg), children: cells));
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _lavenderBorder, width: 0.6),
      columnWidths: widths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  pw.Widget _buildFocusSessionsTable({
    required List<FocusSession> sessions,
    required Map<String, TaskWithDetails> taskById,
    required Map<String, Space> spaceById,
    required String Function(FocusPreset) presetLabel,
    required bool isFa,
    required pw.Font regularFont,
    required pw.Font boldFont,
    required pw.TextDirection dir,
    required pw.TextAlign align,
  }) {
    pw.Widget cellText(
      String s, {
      bool bold = false,
      PdfColor color = _textPrimary,
      pw.TextAlign? cellAlign,
      double size = 8.5,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: pw.Text(
          _sanitizeForPdf(s),
          textDirection: dir,
          textAlign: cellAlign ?? align,
          style: pw.TextStyle(
            font: bold ? boldFont : regularFont,
            fontSize: size,
            color: color,
          ),
        ),
      );
    }

    final headers = isFa
        ? [
            cellText('تاریخ و ساعت', bold: true, color: PdfColors.white),
            cellText('مدت', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('تکنیک', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('فضا', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('کار مرتبط / موضوع', bold: true, color: PdfColors.white),
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
          ]
        : [
            cellText('#', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Task / Topic', bold: true, color: PdfColors.white),
            cellText('Space', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Technique', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Duration', bold: true, color: PdfColors.white, cellAlign: pw.TextAlign.center),
            cellText('Date & Time', bold: true, color: PdfColors.white),
          ];

    final widths = isFa
        ? const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(2.1),
            1: pw.FlexColumnWidth(0.9),
            2: pw.FlexColumnWidth(1.3),
            3: pw.FlexColumnWidth(1.1),
            4: pw.FlexColumnWidth(2.8),
            5: pw.FlexColumnWidth(0.5),
          }
        : const <int, pw.TableColumnWidth>{
            0: pw.FlexColumnWidth(0.5),
            1: pw.FlexColumnWidth(2.8),
            2: pw.FlexColumnWidth(1.1),
            3: pw.FlexColumnWidth(1.3),
            4: pw.FlexColumnWidth(0.9),
            5: pw.FlexColumnWidth(2.1),
          };

    final rows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _midnightIndigo),
        children: headers,
      ),
    ];

    for (var i = 0; i < sessions.length; i++) {
      final s = sessions[i];
      final linked = s.taskId == null ? null : taskById[s.taskId!];
      final space = (s.spaceId != null ? spaceById[s.spaceId!] : null) ?? linked?.space;
      final title = linked?.task.title ??
          (isFa ? 'جلسه تمرکز پومودورو' : 'Pomodoro Focus Sprint');
      final spaceTitle = space == null
          ? (isFa ? 'عمومی' : 'General')
          : (isFa ? space.titleFa : space.titleEn);
      final dateStr =
          DamchinFormatters.formatFullDateWithYearByLocale(s.completedAt, isFa: isFa);
      final timeStr = _fmtNum(
        '${s.completedAt.hour.toString().padLeft(2, '0')}:${s.completedAt.minute.toString().padLeft(2, '0')}',
        isFa,
      );
      final durText = isFa
          ? '${_fmtNum(s.durationMinutes, true)} د'
          : '${s.durationMinutes}m';
      final pColor = switch (s.preset) {
        FocusPreset.classic25 => _violetMid,
        FocusPreset.deep50 => _doneEmerald,
        FocusPreset.freeflow => _cyanAccent,
        FocusPreset.custom => _routineAmber,
      };
      final rowBg = i.isEven ? PdfColors.white : _lavenderMist;

      final cells = isFa
          ? [
              cellText('$dateStr • $timeStr', size: 8, color: _textSecondary),
              cellText(durText, size: 8, bold: true, color: _doneEmerald, cellAlign: pw.TextAlign.center),
              cellText(presetLabel(s.preset), size: 8, bold: true, color: pColor, cellAlign: pw.TextAlign.center),
              cellText(spaceTitle, size: 8, cellAlign: pw.TextAlign.center),
              cellText(title, bold: true, size: 8.5),
              cellText(_fmtNum(i + 1, true), size: 8, color: _textSecondary, cellAlign: pw.TextAlign.center),
            ]
          : [
              cellText('${i + 1}', size: 8, color: _textSecondary, cellAlign: pw.TextAlign.center),
              cellText(title, bold: true, size: 8.5),
              cellText(spaceTitle, size: 8, cellAlign: pw.TextAlign.center),
              cellText(presetLabel(s.preset), size: 8, bold: true, color: pColor, cellAlign: pw.TextAlign.center),
              cellText(durText, size: 8, bold: true, color: _doneEmerald, cellAlign: pw.TextAlign.center),
              cellText('$dateStr • $timeStr', size: 8, color: _textSecondary),
            ];
      rows.add(pw.TableRow(decoration: pw.BoxDecoration(color: rowBg), children: cells));
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _lavenderBorder, width: 0.6),
      columnWidths: widths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  Future<PdfExportOutcome> exportAndDownloadHistoryPdf({
    required LocalVaultStats stats,
    required List<SpaceWithCount> spaces,
    required List<HabitWithLogs> habits,
    required bool isFa,
  }) async {
    final bytes = await buildHistoryReportBytes(
      stats: stats,
      spaces: spaces,
      habits: habits,
      isFa: isFa,
    );

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    return _savePdfBytes(
      bytes: bytes,
      fileName: 'damchin_report_$stamp.pdf',
      dialogTitle: isFa ? 'ذخیره گزارش PDF دم‌چین' : 'Save Damchin PDF Report',
    );
  }

  Future<PdfExportOutcome> exportAndDownloadFocusPdf({
    required List<FocusSession> sessions,
    required List<TaskWithDetails> allTasks,
    required List<SpaceWithCount> spaces,
    required bool isFa,
  }) async {
    final bytes = await buildFocusReportBytes(
      sessions: sessions,
      allTasks: allTasks,
      spaces: spaces,
      isFa: isFa,
    );

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    return _savePdfBytes(
      bytes: bytes,
      fileName: 'damchin_focus_report_$stamp.pdf',
      dialogTitle:
          isFa ? 'ذخیره گزارش PDF تمرکز دم‌چین' : 'Save Damchin Focus PDF Report',
    );
  }

  Future<PdfExportOutcome> _savePdfBytes({
    required Uint8List bytes,
    required String fileName,
    required String dialogTitle,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final internalFile = File(p.join(docsDir.path, fileName));
    await internalFile.writeAsBytes(bytes, flush: true);

    String? savedPath;
    try {
      final pickedPath = await FilePicker.platform.saveFile(
        dialogTitle: dialogTitle,
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
      if (pickedPath != null && pickedPath.isNotEmpty) {
        savedPath = pickedPath;
        final target = File(pickedPath);
        if (!await target.exists() || await target.length() == 0) {
          await target.writeAsBytes(bytes, flush: true);
        }
      }
    } on UnimplementedError {
      savedPath = null;
    } on MissingPluginException {
      savedPath = null;
    }

    return PdfExportOutcome(
      appCopyFile: internalFile,
      userSavedPath: savedPath,
      bytes: bytes,
    );
  }

  Future<void> sharePdfFile(File file, {required bool isFa, String? shareText}) async {
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      text: shareText ??
          (isFa ? 'گزارش سوابق و تحلیل رفتار دم‌چین' : 'Damchin Activity & Behavioral Report'),
    );
  }
}
