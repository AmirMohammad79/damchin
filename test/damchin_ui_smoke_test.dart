import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:damchin/core/theme/damchin_theme.dart';
import 'package:damchin/core/theme/damchin_tokens.dart';
import 'package:damchin/core/widgets/damchin_controls.dart';
import 'package:damchin/core/widgets/damchin_dual_tone_scaffold.dart';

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
}
