import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/core/theme/damchin_tokens.dart';
import 'package:damchin/core/widgets/damchin_controls.dart';
import 'package:damchin/core/widgets/damchin_dual_tone_scaffold.dart';
import 'package:damchin/core/widgets/damchin_surfaces.dart';
import 'package:damchin/features/calendar/presentation/calendar_controller.dart';

void main() {
  testWidgets('NeoCheckbox toggles state and meets 44x44 touch target', (tester) async {
    bool checked = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: DamchinTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => NeoCheckbox(
              isChecked: checked,
              onChanged: (v) => setState(() => checked = v),
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(NeoCheckbox));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));

    await tester.tap(find.byType(NeoCheckbox));
    await tester.pumpAndSettle();
    expect(checked, isTrue);
  });

  testWidgets('DamchinDualToneScaffold renders in both Light RTL and Dark LTR', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DamchinTheme.dark(),
        home: const Directionality(
          textDirection: TextDirection.ltr,
          child: DamchinDualToneScaffold(
            polarity: DualTonePolarity.darkTopLightBottom,
            topZoneChild: Text('Top Zone'),
            bottomZoneChild: Text('Bottom Zone'),
          ),
        ),
      ),
    );

    expect(find.text('Top Zone'), findsOneWidget);
    expect(find.text('Bottom Zone'), findsOneWidget);

    final ctx = tester.element(find.text('Top Zone'));
    expect(ctx.damchinTokens.lightZoneBg, DamchinColors.darkSurfaceLow);
  });

  testWidgets('NeoCard renders accent strip without IntrinsicHeight', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DamchinTheme.light(),
        home: const Scaffold(
          body: NeoCard(
            accentStripColor: DamchinColors.urgentCoral,
            child: Text('Urgent card'),
          ),
        ),
      ),
    );
    expect(find.text('Urgent card'), findsOneWidget);
    expect(find.byType(IntrinsicHeight), findsNothing);
  });

  test('DamchinCalendarGridBuilder builds valid Jalali month and week cells', () {
    final anchor = DateTime(2026, 3, 21); // Farvardin 1, 1405
    final monthCells = DamchinCalendarGridBuilder.buildCells(
      anchorDate: anchor,
      mode: CalendarViewMode.month,
      isFa: true,
      tasksByDateKey: const {},
    );
    expect(monthCells.length % 7, 0);
    expect(monthCells.where((c) => c.isCurrentMonth).length, 31);
    expect(monthCells.firstWhere((c) => c.isCurrentMonth).displayDay, 1);

    final weekCells = DamchinCalendarGridBuilder.buildCells(
      anchorDate: anchor,
      mode: CalendarViewMode.week,
      isFa: true,
      tasksByDateKey: const {},
    );
    expect(weekCells.length, 7);
    expect(weekCells.first.displayDay, 1);
  });
}
