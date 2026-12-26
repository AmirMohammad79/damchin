import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import '../l10n/damchin_formatters.dart';
import '../theme/damchin_theme.dart';
import '../theme/damchin_tokens.dart';
import 'damchin_surfaces.dart';

/// Opens a customizable Hours + Minutes duration picker dialog.
/// Allows typing exact hours/minutes or adjusting with steppers and quick pills.
Future<int?> showDamchinDurationPickerDialog(
  BuildContext context, {
  required int initialMinutes,
  int minMinutes = 1,
  int maxMinutes = 24 * 60,
  String? title,
  List<int> quickOptions = const [15, 30, 45, 60, 90, 120, 180, 240],
}) {
  return showDialog<int>(
    context: context,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => _DamchinDurationPickerDialog(
      initialMinutes: initialMinutes.clamp(minMinutes, maxMinutes),
      minMinutes: minMinutes,
      maxMinutes: maxMinutes,
      title: title,
      quickOptions: quickOptions,
    ),
  );
}

/// Opens a customizable Focus + Break duration dialog for the Pomodoro timer.
Future<({int focusMinutes, int breakMinutes})?> showDamchinFocusCustomDialog(
  BuildContext context, {
  required int initialFocusMinutes,
  required int initialBreakMinutes,
}) {
  return showDialog<({int focusMinutes, int breakMinutes})>(
    context: context,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => _DamchinFocusCustomDialog(
      initialFocusMinutes: initialFocusMinutes.clamp(1, 12 * 60),
      initialBreakMinutes: initialBreakMinutes.clamp(0, 60),
    ),
  );
}

class _DamchinDurationPickerDialog extends StatefulWidget {
  final int initialMinutes;
  final int minMinutes;
  final int maxMinutes;
  final String? title;
  final List<int> quickOptions;

  const _DamchinDurationPickerDialog({
    required this.initialMinutes,
    required this.minMinutes,
    required this.maxMinutes,
    this.title,
    required this.quickOptions,
  });

  @override
  State<_DamchinDurationPickerDialog> createState() =>
      _DamchinDurationPickerDialogState();
}

class _DamchinDurationPickerDialogState
    extends State<_DamchinDurationPickerDialog> {
  late int _hours;
  late int _minutes;
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;

  int get _maxHours => widget.maxMinutes ~/ 60;

  int get _totalMinutes =>
      (_hours * 60 + _minutes).clamp(widget.minMinutes, widget.maxMinutes);

  @override
  void initState() {
    super.initState();
    _hours = widget.initialMinutes ~/ 60;
    _minutes = widget.initialMinutes % 60;
    _hoursController = TextEditingController(text: '$_hours');
    _minutesController = TextEditingController(text: '$_minutes');
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  void _applyValues(int nextHours, int nextMinutes) {
    final total =
        (nextHours * 60 + nextMinutes).clamp(widget.minMinutes, widget.maxMinutes);
    setState(() {
      _hours = total ~/ 60;
      _minutes = total % 60;
      _hoursController.text = '$_hours';
      _minutesController.text = '$_minutes';
    });
  }

  void _onHoursTextChanged(String raw) {
    final parsed = int.tryParse(_normalizeDigits(raw)) ?? 0;
    final clampedHours = parsed.clamp(0, _maxHours);
    setState(() {
      _hours = clampedHours;
      if (_hours == _maxHours && _minutes > widget.maxMinutes % 60) {
        _minutes = widget.maxMinutes % 60;
        _minutesController.text = '$_minutes';
      }
      if (_hours == 0 && _minutes < widget.minMinutes) {
        _minutes = widget.minMinutes;
        _minutesController.text = '$_minutes';
      }
    });
  }

  void _onMinutesTextChanged(String raw) {
    final parsed = int.tryParse(_normalizeDigits(raw)) ?? 0;
    final clampedMinutes = parsed.clamp(0, 59);
    setState(() {
      _minutes = clampedMinutes;
      final total = _hours * 60 + _minutes;
      if (total < widget.minMinutes) {
        _minutes = widget.minMinutes;
      } else if (total > widget.maxMinutes) {
        _hours = widget.maxMinutes ~/ 60;
        _minutes = widget.maxMinutes % 60;
        _hoursController.text = '$_hours';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    return _BaseDurationDialogShell(
      title: widget.title ?? l10n.durationTitle,
      previewText: DamchinFormatters.formatDurationReadable(context, _totalMinutes),
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop(_totalMinutes);
      },
      confirmLabel: l10n.applyLabel,
      cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HoursMinutesEditorRow(
            hoursLabel: l10n.hoursUnit,
            minutesLabel: l10n.minutesUnit,
            hoursValue: _hours,
            minutesValue: _minutes,
            maxHours: _maxHours,
            hoursController: _hoursController,
            minutesController: _minutesController,
            hoursFieldKey: const ValueKey('duration_hours_field'),
            minutesFieldKey: const ValueKey('duration_minutes_field'),
            onHoursChanged: _onHoursTextChanged,
            onMinutesChanged: _onMinutesTextChanged,
            onStepHours: (delta) {
              HapticFeedback.selectionClick();
              _applyValues((_hours + delta).clamp(0, _maxHours), _minutes);
            },
            onStepMinutes: (delta) {
              HapticFeedback.selectionClick();
              _applyValues(_hours, _minutes + delta);
            },
          ),
          if (widget.quickOptions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.quickOptions.map((mins) {
                final selected = _totalMinutes == mins;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _applyValues(mins ~/ 60, mins % 60);
                  },
                  child: AnimatedContainer(
                    duration: DamchinMotion.tabSwitch,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? context.colorScheme.primary
                          : tokens.recessedLightBg,
                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                      border: Border.all(
                        color: selected
                            ? context.colorScheme.primary
                            : tokens.neoCardBorder,
                      ),
                    ),
                    child: Text(
                      DamchinFormatters.formatDurationReadable(context, mins),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: selected
                            ? context.colorScheme.onPrimary
                            : tokens.lightZoneTextPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DamchinFocusCustomDialog extends StatefulWidget {
  final int initialFocusMinutes;
  final int initialBreakMinutes;

  const _DamchinFocusCustomDialog({
    required this.initialFocusMinutes,
    required this.initialBreakMinutes,
  });

  @override
  State<_DamchinFocusCustomDialog> createState() =>
      _DamchinFocusCustomDialogState();
}

class _DamchinFocusCustomDialogState extends State<_DamchinFocusCustomDialog> {
  static const int _maxFocusMinutes = 12 * 60;
  static const int _maxBreakMinutes = 60;

  late int _focusHours;
  late int _focusMinutes;
  late int _breakMinutes;
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;
  late final TextEditingController _breakController;

  int get _totalFocusMinutes =>
      (_focusHours * 60 + _focusMinutes).clamp(1, _maxFocusMinutes);

  @override
  void initState() {
    super.initState();
    _focusHours = widget.initialFocusMinutes ~/ 60;
    _focusMinutes = widget.initialFocusMinutes % 60;
    _breakMinutes = widget.initialBreakMinutes;
    _hoursController = TextEditingController(text: '$_focusHours');
    _minutesController = TextEditingController(text: '$_focusMinutes');
    _breakController = TextEditingController(text: '$_breakMinutes');
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    _breakController.dispose();
    super.dispose();
  }

  void _applyFocus(int nextHours, int nextMinutes) {
    final total = (nextHours * 60 + nextMinutes).clamp(1, _maxFocusMinutes);
    setState(() {
      _focusHours = total ~/ 60;
      _focusMinutes = total % 60;
      _hoursController.text = '$_focusHours';
      _minutesController.text = '$_focusMinutes';
    });
  }

  void _applyBreak(int nextBreak) {
    final clamped = nextBreak.clamp(0, _maxBreakMinutes);
    setState(() {
      _breakMinutes = clamped;
      _breakController.text = '$_breakMinutes';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;

    final focusReadable =
        DamchinFormatters.formatDurationReadable(context, _totalFocusMinutes);
    final breakReadable = _breakMinutes == 0
        ? DamchinFormatters.formatDigits(context, '0')
        : DamchinFormatters.formatDurationReadable(context, _breakMinutes);

    return _BaseDurationDialogShell(
      title: l10n.focusCustomTitle,
      previewText: '$focusReadable • $breakReadable',
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop((
          focusMinutes: _totalFocusMinutes,
          breakMinutes: _breakMinutes,
        ));
      },
      confirmLabel: l10n.applyLabel,
      cancelLabel: MaterialLocalizations.of(context).cancelButtonLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.focusWorkDurationLabel,
            style: context.textTheme.labelMedium?.copyWith(
              color: tokens.lightZoneTextSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _HoursMinutesEditorRow(
            hoursLabel: l10n.hoursUnit,
            minutesLabel: l10n.minutesUnit,
            hoursValue: _focusHours,
            minutesValue: _focusMinutes,
            maxHours: _maxFocusMinutes ~/ 60,
            hoursController: _hoursController,
            minutesController: _minutesController,
            hoursFieldKey: const ValueKey('focus_custom_hours_field'),
            minutesFieldKey: const ValueKey('focus_custom_minutes_field'),
            onHoursChanged: (raw) {
              final h = (int.tryParse(_normalizeDigits(raw)) ?? 0)
                  .clamp(0, _maxFocusMinutes ~/ 60);
              setState(() {
                _focusHours = h;
                if (_focusHours == 0 && _focusMinutes < 1) {
                  _focusMinutes = 1;
                  _minutesController.text = '1';
                }
              });
            },
            onMinutesChanged: (raw) {
              final m =
                  (int.tryParse(_normalizeDigits(raw)) ?? 0).clamp(0, 59);
              setState(() {
                _focusMinutes = (_focusHours == 0 && m < 1) ? 1 : m;
              });
            },
            onStepHours: (delta) {
              HapticFeedback.selectionClick();
              _applyFocus(
                (_focusHours + delta).clamp(0, _maxFocusMinutes ~/ 60),
                _focusMinutes,
              );
            },
            onStepMinutes: (delta) {
              HapticFeedback.selectionClick();
              _applyFocus(_focusHours, _focusMinutes + delta);
            },
          ),
          const SizedBox(height: 16),
          Text(
            l10n.focusBreakDurationLabel,
            style: context.textTheme.labelMedium?.copyWith(
              color: tokens.lightZoneTextSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _UnitStepperCard(
            label: l10n.minutesUnit,
            value: _breakMinutes,
            min: 0,
            max: _maxBreakMinutes,
            controller: _breakController,
            fieldKey: const ValueKey('focus_break_minutes_field'),
            onChanged: (raw) {
              final b = (int.tryParse(_normalizeDigits(raw)) ?? 0)
                  .clamp(0, _maxBreakMinutes);
              setState(() => _breakMinutes = b);
            },
            onDecrement: () {
              HapticFeedback.selectionClick();
              _applyBreak(_breakMinutes - 5);
            },
            onIncrement: () {
              HapticFeedback.selectionClick();
              _applyBreak(_breakMinutes + 5);
            },
          ),
        ],
      ),
    );
  }
}

class _BaseDurationDialogShell extends StatelessWidget {
  final String title;
  final String previewText;
  final Widget child;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final String confirmLabel;
  final String cancelLabel;

  const _BaseDurationDialogShell({
    required this.title,
    required this.previewText,
    required this.child,
    required this.onCancel,
    required this.onConfirm,
    required this.confirmLabel,
    required this.cancelLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.neoCardBg,
            borderRadius: BorderRadius.circular(DamchinRadius.sheet),
            border: Border.all(color: tokens.neoCardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: DamchinColors.midnightDeep.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DamchinRadius.sheet),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [tokens.darkZoneTopStart, tokens.darkZoneTopEnd],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 20,
                            color: DamchinColors.cyanTint,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleMedium?.copyWith(
                                color: DamchinColors.pureWhite,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: DamchinColors.pureWhite.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(DamchinRadius.full),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            previewText,
                            maxLines: 1,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: DamchinColors.pureWhite,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                    child: child,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: tokens.recessedLightBg),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale =
                          MediaQuery.textScalerOf(context).scale(14) / 14.0;
                      final stackActions =
                          constraints.maxWidth < 260 || textScale >= 1.28;

                      final cancelBtn = OutlinedButton(
                        onPressed: onCancel,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          foregroundColor: tokens.lightZoneTextSecondary,
                          side: BorderSide(color: tokens.neoCardBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(DamchinRadius.full),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(cancelLabel, maxLines: 1),
                        ),
                      );

                      final confirmBtn = Damchin3DButton(
                        key: const ValueKey('duration_confirm_btn'),
                        label: confirmLabel,
                        onPressed: onConfirm,
                      );

                      if (stackActions) {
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HoursMinutesEditorRow extends StatelessWidget {
  final String hoursLabel;
  final String minutesLabel;
  final int hoursValue;
  final int minutesValue;
  final int maxHours;
  final TextEditingController hoursController;
  final TextEditingController minutesController;
  final Key hoursFieldKey;
  final Key minutesFieldKey;
  final ValueChanged<String> onHoursChanged;
  final ValueChanged<String> onMinutesChanged;
  final ValueChanged<int> onStepHours;
  final ValueChanged<int> onStepMinutes;

  const _HoursMinutesEditorRow({
    required this.hoursLabel,
    required this.minutesLabel,
    required this.hoursValue,
    required this.minutesValue,
    required this.maxHours,
    required this.hoursController,
    required this.minutesController,
    required this.hoursFieldKey,
    required this.minutesFieldKey,
    required this.onHoursChanged,
    required this.onMinutesChanged,
    required this.onStepHours,
    required this.onStepMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final hoursCard = _UnitStepperCard(
      label: hoursLabel,
      value: hoursValue,
      min: 0,
      max: maxHours,
      controller: hoursController,
      fieldKey: hoursFieldKey,
      onChanged: onHoursChanged,
      onDecrement: () => onStepHours(-1),
      onIncrement: () => onStepHours(1),
    );
    final minutesCard = _UnitStepperCard(
      label: minutesLabel,
      value: minutesValue,
      min: 0,
      max: 59,
      controller: minutesController,
      fieldKey: minutesFieldKey,
      onChanged: onMinutesChanged,
      onDecrement: () => onStepMinutes(-5),
      onIncrement: () => onStepMinutes(5),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 290) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              hoursCard,
              const SizedBox(height: 10),
              minutesCard,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: hoursCard),
            const SizedBox(width: 10),
            Expanded(child: minutesCard),
          ],
        );
      },
    );
  }
}

class _UnitStepperCard extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final TextEditingController controller;
  final Key fieldKey;
  final ValueChanged<String> onChanged;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _UnitStepperCard({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.controller,
    required this.fieldKey,
    required this.onChanged,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.recessedLightBg,
        borderRadius: BorderRadius.circular(DamchinRadius.lg),
        border: Border.all(color: tokens.neoCardBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: tokens.lightZoneTextSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _MiniStepperButton(
                icon: Icons.remove_rounded,
                onTap: value > min ? onDecrement : null,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                    LengthLimitingTextInputFormatter(2),
                  ],
                  onChanged: onChanged,
                  style: context.textTheme.titleLarge?.copyWith(
                    color: tokens.lightZoneTextPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: tokens.neoCardBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                      borderSide: BorderSide(color: tokens.neoCardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                      borderSide: BorderSide(color: tokens.neoCardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                      borderSide: const BorderSide(
                        color: DamchinColors.violetMid,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _MiniStepperButton(
                icon: Icons.add_rounded,
                onTap: value < max ? onIncrement : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _MiniStepperButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;
    final enabled = onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? tokens.neoCardBg : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled
                ? tokens.neoCardBorder
                : tokens.neoCardBorder.withValues(alpha: 0.4),
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: enabled
              ? context.colorScheme.primary
              : tokens.lightZoneTextSecondary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

String _normalizeDigits(String input) {
  const faDigits = '۰۱۲۳۴۵۶۷۸۹';
  const arDigits = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final ch in input.runes) {
    final s = String.fromCharCode(ch);
    final faIdx = faDigits.indexOf(s);
    if (faIdx >= 0) {
      buffer.write(faIdx);
      continue;
    }
    final arIdx = arDigits.indexOf(s);
    if (arIdx >= 0) {
      buffer.write(arIdx);
      continue;
    }
    buffer.write(s);
  }
  return buffer.toString();
}
