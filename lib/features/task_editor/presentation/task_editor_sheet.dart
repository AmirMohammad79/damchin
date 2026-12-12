import 'dart:async';
import 'package:drift/drift.dart' as drift;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:damchin/core/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/damchin_database.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../today/presentation/today_controller.dart';

Future<DamchinTaskSaveResult?> showDamchinTaskEditorSheet(
  BuildContext context, {
  TaskWithDetails? existingTask,
  DateTime? initialDate,
  String? initialSpaceId,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final l10n = AppLocalizations.of(context);
  final isFa = Localizations.localeOf(context).languageCode == 'fa';

  final result = await showModalBottomSheet<DamchinTaskSaveResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: DamchinColors.midnightDeep.withValues(alpha: 0.72),
    builder: (_) => DamchinTaskEditorSheet(
      existingTask: existingTask,
      initialDate: initialDate,
      initialSpaceId: initialSpaceId,
    ),
  );

  if (result == null) return null;

  container.read(recentlySavedTaskProvider.notifier).notifySaved(result);

  if (messenger != null) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final String message;

    if (result.isDeleted) {
      message = isFa
          ? 'کار «${result.title}» حذف شد'
          : 'Deleted "${result.title}"';
    } else {
      final d = result.scheduledDate!;
      final targetDay = DateTime(d.year, d.month, d.day);
      final isToday = targetDay == today;
      final minute = result.startMinuteOfDay;
      final groupName = minute == null || minute < 12 * 60
          ? l10n.groupMorning
          : minute < 17 * 60
              ? l10n.groupAfternoon
              : l10n.groupEvening;

      if (isToday) {
        message = isFa
            ? '«${result.title}» در لیست امروز ($groupName) ثبت شد'
            : 'Saved "${result.title}" to Today ($groupName)';
      } else {
        final dateText = isFa
            ? DamchinFormatters.formatDigitsByLocale(
                '${targetDay.year}/${targetDay.month}/${targetDay.day}',
                isFa: true,
              )
            : '${targetDay.month}/${targetDay.day}';
        message = isFa
            ? '«${result.title}» برای $dateText ثبت شد'
            : 'Scheduled "${result.title}" for $dateText';
      }
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
          duration: const Duration(milliseconds: 2600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DamchinRadius.lg),
          ),
          backgroundColor: DamchinColors.midnightNavy,
          content: Row(
            children: [
              Icon(
                result.isDeleted
                    ? Icons.delete_outline_rounded
                    : Icons.check_circle_rounded,
                size: 20,
                color: result.isDeleted
                    ? DamchinColors.urgentCoral
                    : DamchinColors.doneEmerald,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DamchinColors.pureWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  return result;
}

class _EditableSubtask {
  final String id;
  String title;
  bool isCompleted;

  _EditableSubtask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });
}

class DamchinTaskEditorSheet extends ConsumerStatefulWidget {
  final TaskWithDetails? existingTask;
  final DateTime? initialDate;
  final String? initialSpaceId;

  const DamchinTaskEditorSheet({
    super.key,
    this.existingTask,
    this.initialDate,
    this.initialSpaceId,
  });

  @override
  ConsumerState<DamchinTaskEditorSheet> createState() => _DamchinTaskEditorSheetState();
}

class _DamchinTaskEditorSheetState extends ConsumerState<DamchinTaskEditorSheet> {
  static const _uuid = Uuid();

  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  final TextEditingController _newSubtaskController = TextEditingController();
  final FocusNode _titleFocusNode = FocusNode();

  late DateTime _scheduledDate;
  TimeOfDay? _alarmTime;
  int _snoozeMinutes = 10;
  int _durationMinutes = 45;
  String _repeatRule = 'none';
  TaskPriority _priority = TaskPriority.medium;
  String _selectedSpaceId = 'space_work';
  bool _isPinnedTop3 = false;
  bool _linkedToPomodoro = false;
  String? _localAttachmentPath;
  bool _showSubtaskInput = false;
  bool _isSaving = false;
  bool _showTitleError = false;

  final List<_EditableSubtask> _subtasks = [];

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    final t = existing?.task;

    _titleController = TextEditingController(text: t?.title ?? '');
    _noteController = TextEditingController(text: t?.note ?? '');

    final now = DateTime.now();
    _scheduledDate = t?.scheduledDate ??
        widget.initialDate ??
        DateTime(now.year, now.month, now.day);

    if (t?.alarmTime != null) {
      _alarmTime = TimeOfDay.fromDateTime(t!.alarmTime!);
    }
    _snoozeMinutes = t?.snoozeMinutes ?? 10;
    _durationMinutes = t?.durationMinutes ?? 45;
    _repeatRule = t?.repeatRule ?? 'none';
    _priority = t?.priority ?? TaskPriority.medium;
    _selectedSpaceId = t?.spaceId ?? widget.initialSpaceId ?? 'space_work';
    _isPinnedTop3 = t?.isPinnedTop3 ?? false;
    _linkedToPomodoro = t?.linkedToPomodoro ?? false;
    _localAttachmentPath = t?.localAttachmentPath;

    if (existing != null) {
      for (final sub in existing.subtasks) {
        _subtasks.add(
          _EditableSubtask(
            id: sub.id,
            title: sub.title,
            isCompleted: sub.isCompleted,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    _newSubtaskController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked != null) setState(() => _scheduledDate = picked);
  }

  Future<void> _pickAlarmTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _alarmTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _alarmTime = picked);
  }

  Future<void> _pickLocalAttachment() async {
    final result = await FilePicker.platform.pickFiles();
    final path = result?.files.single.path;
    if (path != null) setState(() => _localAttachmentPath = path);
  }

  void _cycleSnooze() {
    const options = [5, 10, 15, 30];
    setState(() => _snoozeMinutes = options[(options.indexOf(_snoozeMinutes) + 1) % options.length]);
  }

  void _cycleDuration() {
    const options = [15, 30, 45, 60, 90];
    setState(() => _durationMinutes = options[(options.indexOf(_durationMinutes) + 1) % options.length]);
  }

  void _cycleRepeat() {
    const rules = ['none', 'daily', 'sat_mon_wed'];
    setState(() => _repeatRule = rules[(rules.indexOf(_repeatRule) + 1) % rules.length]);
  }

  void _addSubtaskFromInput() {
    final text = _newSubtaskController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(_EditableSubtask(id: _uuid.v4(), title: text));
      _newSubtaskController.clear();
      _showSubtaskInput = false;
    });
  }

  Future<void> _saveTask({bool asDuplicate = false}) async {
    if (_isSaving) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      HapticFeedback.vibrate();
      setState(() => _showTitleError = true);
      _titleFocusNode.requestFocus();
      return;
    }

    setState(() {
      _isSaving = true;
      _showTitleError = false;
    });

    try {
      final isNew = !_isEditing || asDuplicate;
      final taskId = isNew ? _uuid.v4() : widget.existingTask!.task.id;

      DateTime? alarmDateTime;
      int? startMinute;
      if (_alarmTime != null) {
        alarmDateTime = DateTime(
          _scheduledDate.year,
          _scheduledDate.month,
          _scheduledDate.day,
          _alarmTime!.hour,
          _alarmTime!.minute,
        );
        startMinute = _alarmTime!.hour * 60 + _alarmTime!.minute;
      }

      final companion = TasksCompanion(
        id: drift.Value(taskId),
        title: drift.Value(title),
        note: drift.Value(_noteController.text.trim()),
        spaceId: drift.Value(_selectedSpaceId),
        priority: drift.Value(_priority),
        isPinnedTop3: drift.Value(_isPinnedTop3),
        isRoutine: drift.Value(_repeatRule != 'none'),
        isCompleted: drift.Value(
          asDuplicate ? false : (widget.existingTask?.task.isCompleted ?? false),
        ),
        scheduledDate: drift.Value(_scheduledDate),
        startMinuteOfDay: drift.Value(startMinute),
        durationMinutes: drift.Value(_durationMinutes),
        alarmTime: drift.Value(alarmDateTime),
        snoozeMinutes: drift.Value(_snoozeMinutes),
        repeatRule: drift.Value(_repeatRule),
        linkedToPomodoro: drift.Value(_linkedToPomodoro),
        localAttachmentPath: drift.Value(_localAttachmentPath),
      );

      final subCompanions = List.generate(_subtasks.length, (i) {
        final s = _subtasks[i];
        return SubtasksCompanion.insert(
          id: asDuplicate ? _uuid.v4() : s.id,
          taskId: taskId,
          title: s.title,
          isCompleted: drift.Value(asDuplicate ? false : s.isCompleted),
          sortOrder: drift.Value(i),
        );
      });

      final db = ref.read(damchinDatabaseProvider);
      final alarms = ref.read(localAlarmServiceProvider);
      final alarmsEnabled = ref.read(appSettingsProvider).localAlarmsEnabled;

      await db.upsertTaskWithSubtasks(companion, subCompanions);

      // Schedule or cancel alarm without blocking sheet dismissal.
      if (alarmsEnabled && alarmDateTime != null) {
        unawaited(
          alarms.scheduleTaskAlarm(
            taskId: taskId,
            title: title,
            body: _noteController.text.trim(),
            alarmTime: alarmDateTime,
          ),
        );
      } else if (_isEditing && !asDuplicate) {
        unawaited(alarms.cancelTaskAlarm(taskId));
      }

      HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.of(context).pop(
          DamchinTaskSaveResult(
            taskId: taskId,
            title: title,
            scheduledDate: _scheduledDate,
            startMinuteOfDay: startMinute,
            spaceId: _selectedSpaceId,
            isNew: isNew,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteTask() async {
    if (!_isEditing) {
      Navigator.of(context).pop();
      return;
    }
    final existing = widget.existingTask!.task;
    unawaited(ref.read(localAlarmServiceProvider).cancelTaskAlarm(existing.id));
    await ref.read(damchinDatabaseProvider).deleteTaskById(existing.id);
    if (mounted) {
      Navigator.of(context).pop(
        DamchinTaskSaveResult.deleted(
          taskId: existing.id,
          title: existing.title,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.damchinTokens;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final spaces = (ref.watch(spacesWithCountsProvider).valueOrNull ?? const [])
        .where((s) => s.space.systemKey != 'archive')
        .toList();

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetBg = context.isDarkMode
        ? DamchinColors.darkSurfaceLow.withValues(alpha: 0.96)
        : DamchinColors.lavenderMist.withValues(alpha: 0.96);

    final doneSubs = _subtasks.where((s) => s.isCompleted).length;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(DamchinRadius.sheet)),
            child: Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(DamchinRadius.sheet)),
                border: Border(top: BorderSide(color: tokens.neoCardBorder, width: 1.2)),
              ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(DamchinRadius.full),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: DamchinSpacing.pageMargin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _isEditing
                                    ? (isFa ? 'ویرایش کار' : 'Edit Task')
                                    : (isFa ? 'کار جدید' : 'New Task'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.titleLarge?.copyWith(
                                  color: tokens.lightZoneTextPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DamchinCircleIconButton(
                              isDarkGlass: false,
                              onTap: () => Navigator.of(context).pop(),
                              icon: Icon(Icons.close_rounded, size: 20, color: tokens.lightZoneTextSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const ValueKey('task_editor_title_field'),
                          controller: _titleController,
                          focusNode: _titleFocusNode,
                          autofocus: !_isEditing,
                          onChanged: (_) {
                            if (_showTitleError) {
                              setState(() => _showTitleError = false);
                            }
                          },
                          style: context.textTheme.headlineMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: l10n.taskTitleHint,
                            hintStyle: context.textTheme.headlineMedium?.copyWith(
                              color: _showTitleError
                                  ? DamchinColors.urgentCoral
                                  : tokens.lightZoneTextSecondary,
                            ),
                          ),
                        ),
                        if (_showTitleError)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              isFa
                                  ? 'لطفاً ابتدا عنوان کار را بنویسید'
                                  : 'Please enter a task title first',
                              style: context.textTheme.labelSmall?.copyWith(
                                color: DamchinColors.urgentCoral,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        TextField(
                          controller: _noteController,
                          maxLines: 2,
                          style: context.textTheme.bodyMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            hintText: l10n.taskNoteHint,
                            hintStyle: context.textTheme.bodyMedium?.copyWith(
                              color: tokens.lightZoneTextSecondary.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        RecessedContainer(
                          isDarkSurface: false,
                          borderRadius: DamchinRadius.lg,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    l10n.subtasksHeader(DamchinFormatters.formatDigits(context, _subtasks.length)),
                                    style: context.textTheme.labelMedium?.copyWith(color: tokens.lightZoneTextPrimary),
                                  ),
                                  Text(
                                    l10n.subtasksDoneOfTotal(
                                      DamchinFormatters.formatDigits(context, doneSubs),
                                      DamchinFormatters.formatDigits(context, _subtasks.length),
                                    ),
                                    style: context.textTheme.labelSmall?.copyWith(color: tokens.lightZoneTextSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ..._subtasks.map((sub) {
                                return SizedBox(
                                  height: DamchinSpacing.minTouchTarget,
                                  child: Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => setState(() => sub.isCompleted = !sub.isCompleted),
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: sub.isCompleted ? DamchinColors.doneEmerald : tokens.neoCardBg,
                                            border: Border.all(
                                              color: sub.isCompleted
                                                  ? DamchinColors.doneEmerald
                                                  : context.colorScheme.outlineVariant,
                                            ),
                                          ),
                                          child: sub.isCompleted
                                              ? const Icon(Icons.check_rounded, size: 14, color: DamchinColors.pureWhite)
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          sub.title,
                                          style: context.textTheme.bodyMedium?.copyWith(
                                            color: sub.isCompleted
                                                ? tokens.lightZoneTextSecondary
                                                : tokens.lightZoneTextPrimary,
                                            decoration: sub.isCompleted ? TextDecoration.lineThrough : null,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => setState(() => _subtasks.remove(sub)),
                                        icon: Icon(Icons.close_rounded, size: 16, color: tokens.lightZoneTextSecondary),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              if (_showSubtaskInput)
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _newSubtaskController,
                                        autofocus: true,
                                        onSubmitted: (_) => _addSubtaskFromInput(),
                                        style: context.textTheme.bodyMedium,
                                        decoration: InputDecoration(
                                          isDense: true,
                                          border: InputBorder.none,
                                          hintText: l10n.addSubtask,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _addSubtaskFromInput,
                                      icon: Icon(Icons.check_circle_rounded, color: context.colorScheme.primary),
                                    ),
                                  ],
                                )
                              else
                                InkWell(
                                  onTap: () => setState(() => _showSubtaskInput = true),
                                  child: SizedBox(
                                    height: DamchinSpacing.minTouchTarget,
                                    child: Row(
                                      children: [
                                        Icon(Icons.add_circle_outline_rounded, size: 18, color: context.colorScheme.primary),
                                        const SizedBox(width: 8),
                                        Text(
                                          l10n.addSubtask,
                                          style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.primary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.scheduleAndAlarm,
                          style: context.textTheme.labelMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _EditorPillChip(
                                label: DamchinFormatters.formatFullDayDate(context, _scheduledDate),
                                icon: Icons.today_rounded,
                                isSelected: true,
                                onTap: _pickDate,
                              ),
                              const SizedBox(width: 8),
                              _EditorPillChip(
                                label: _alarmTime == null
                                    ? l10n.alarmPrefix('--:--')
                                    : l10n.alarmPrefix(
                                        DamchinFormatters.formatDigits(
                                          context,
                                          '${_alarmTime!.hour.toString().padLeft(2, '0')}:${_alarmTime!.minute.toString().padLeft(2, '0')}',
                                        ),
                                      ),
                                icon: Icons.alarm_rounded,
                                isSelected: _alarmTime != null,
                                onTap: _pickAlarmTime,
                              ),
                              const SizedBox(width: 8),
                              _EditorPillChip(
                                label: l10n.snoozePrefix(DamchinFormatters.formatDigits(context, _snoozeMinutes)),
                                icon: Icons.snooze_rounded,
                                isSelected: false,
                                onTap: _cycleSnooze,
                              ),
                              const SizedBox(width: 8),
                              _EditorPillChip(
                                label: l10n.durationPrefix(DamchinFormatters.formatDigits(context, _durationMinutes)),
                                icon: Icons.schedule_rounded,
                                isSelected: false,
                                onTap: _cycleDuration,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DamchinTapScale(
                            onTap: _cycleRepeat,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: context.colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(DamchinRadius.full),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const DamchinVectorIcon(DamchinAssets.taskRepeat, size: 15),
                                  const SizedBox(width: 6),
                                  Text(
                                    _repeatRule == 'none'
                                        ? (isFa ? 'بدون تکرار' : 'No repeat')
                                        : _repeatRule == 'daily'
                                            ? l10n.repeatDaily
                                            : (isFa ? 'هر شنبه، دوشنبه، چهارشنبه' : 'Every Sat, Mon, Wed'),
                                    style: context.textTheme.labelMedium?.copyWith(
                                      color: context.colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.priorityLabel,
                          style: context.textTheme.labelMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                        ),
                        const SizedBox(height: 8),
                        RecessedContainer(
                          isDarkSurface: false,
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: TaskPriority.values.map((p) {
                              final selected = _priority == p;
                              final label = switch (p) {
                                TaskPriority.low => l10n.priorityLow,
                                TaskPriority.medium => l10n.priorityMedium,
                                TaskPriority.high => l10n.priorityHigh,
                                TaskPriority.urgent => l10n.priorityUrgent,
                              };
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _priority = p),
                                  child: AnimatedContainer(
                                    duration: DamchinMotion.tabSwitch,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: selected ? tokens.neoCardBg : Colors.transparent,
                                      borderRadius: BorderRadius.circular(DamchinRadius.full),
                                      boxShadow: selected
                                          ? [BoxShadow(color: tokens.neoCardShadow, blurRadius: 8, offset: const Offset(0, 2))]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (p == TaskPriority.urgent) ...[
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: const BoxDecoration(
                                                color: DamchinColors.urgentCoral,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            label,
                                            maxLines: 1,
                                            style: context.textTheme.labelMedium?.copyWith(
                                              color: selected
                                                  ? (p == TaskPriority.urgent
                                                      ? tokens.urgentBadgeText
                                                      : tokens.lightZoneTextPrimary)
                                                  : tokens.lightZoneTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.spaceCategoryLabel,
                          style: context.textTheme.labelMedium?.copyWith(color: tokens.lightZoneTextSecondary),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: spaces.map((sp) {
                              final selected = sp.space.id == _selectedSpaceId;
                              final title = isFa ? sp.space.titleFa : sp.space.titleEn;
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(end: 8),
                                child: _EditorPillChip(
                                  label: title,
                                  isSelected: selected,
                                  onTap: () => setState(() => _selectedSpaceId = sp.space.id),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _EditorPillChip(
                              label: l10n.pinToTopThree,
                              icon: Icons.push_pin_rounded,
                              iconColor: DamchinColors.urgentCoral,
                              isSelected: _isPinnedTop3,
                              onTap: () => setState(() => _isPinnedTop3 = !_isPinnedTop3),
                            ),
                            _EditorPillChip(
                              label: l10n.linkToPomodoro,
                              icon: Icons.timer_rounded,
                              iconColor: context.colorScheme.primary,
                              isSelected: _linkedToPomodoro,
                              onTap: () => setState(() => _linkedToPomodoro = !_linkedToPomodoro),
                            ),
                            _EditorPillChip(
                              label: _localAttachmentPath == null
                                  ? l10n.localAttachment
                                  : _localAttachmentPath!.split('/').last,
                              icon: Icons.mic_none_rounded,
                              isSelected: _localAttachmentPath != null,
                              onTap: _pickLocalAttachment,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(DamchinSpacing.pageMargin, 12, DamchinSpacing.pageMargin, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: context.colorScheme.outlineVariant.withValues(alpha: 0.6)),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        DamchinCircleIconButton(
                          isDarkGlass: false,
                          onTap: _deleteTask,
                          icon: Icon(Icons.delete_outline_rounded, size: 20, color: tokens.urgentBadgeText),
                        ),
                        const SizedBox(width: 8),
                        DamchinCircleIconButton(
                          isDarkGlass: false,
                          onTap: () => _saveTask(asDuplicate: true),
                          icon: Icon(Icons.content_copy_rounded, size: 19, color: tokens.lightZoneTextSecondary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Damchin3DButton(
                            label: l10n.saveOnDevice,
                            icon: const Icon(Icons.save_outlined, size: 20, color: DamchinColors.pureWhite),
                            onPressed: () => _saveTask(),
                          ),
                        ),
                      ],
                    ),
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

class _EditorPillChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _EditorPillChip({
    required this.label,
    this.icon,
    this.iconColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.damchinTokens;

    return DamchinTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        constraints: const BoxConstraints(minHeight: 40, maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.colorScheme.primary : tokens.neoCardBg,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
          border: Border.all(
            color: isSelected ? context.colorScheme.primary : tokens.neoCardBorder,
          ),
          boxShadow: [
            BoxShadow(color: tokens.neoCardShadow, blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? context.colorScheme.onPrimary
                    : (iconColor ?? tokens.lightZoneTextSecondary),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelMedium?.copyWith(
                  color: isSelected ? context.colorScheme.onPrimary : tokens.lightZoneTextPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
