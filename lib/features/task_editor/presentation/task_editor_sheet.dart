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
import '../../../core/services/local_alarm_service.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_surfaces.dart';
import '../../today/presentation/today_controller.dart';
import 'task_copy_actions.dart';

Future<DamchinTaskSaveResult?> showDamchinTaskEditorSheet(
  BuildContext context, {
  TaskWithDetails? existingTask,
  DateTime? initialDate,
  String? initialSpaceId,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final container = ProviderScope.containerOf(context, listen: false);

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
  if (context.mounted) {
    showDamchinTaskFeedbackSnackBar(
      context,
      result: result,
      messenger: messenger,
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
  String? _inlineCopyNotice;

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
    if (picked != null) {
      setState(() => _alarmTime = picked);
      unawaited(ref.read(localAlarmServiceProvider).ensurePermissions());
    }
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

  Future<void> _handleCopyAction() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      HapticFeedback.vibrate();
      setState(() => _showTitleError = true);
      _titleFocusNode.requestFocus();
      return;
    }

    final option = await showTaskCopyOptionsSheet(context, taskTitle: title);
    if (option == null || !mounted) return;

    switch (option) {
      case TaskCopyOption.duplicateSameDay:
        await _saveTask(asDuplicate: true, duplicateForTomorrow: false);
      case TaskCopyOption.duplicateTomorrow:
        await _saveTask(asDuplicate: true, duplicateForTomorrow: true);
      case TaskCopyOption.copyToClipboard:
        final l10n = AppLocalizations.of(context);
        final clipboardText = buildTaskClipboardText(
          title: title,
          note: _noteController.text.trim(),
          subtasks: _subtasks
              .map((s) => (title: s.title, isCompleted: s.isCompleted))
              .toList(),
        );
        await Clipboard.setData(ClipboardData(text: clipboardText));
        HapticFeedback.lightImpact();
        if (!mounted) return;
        setState(() {
          _inlineCopyNotice = l10n.copyClipboardSuccess(title);
        });
    }
  }

  Future<void> _saveTask({
    bool asDuplicate = false,
    bool duplicateForTomorrow = false,
  }) async {
    if (_isSaving) return;
    final rawTitle = _titleController.text.trim();
    if (rawTitle.isEmpty) {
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
      final isFa = Localizations.localeOf(context).languageCode == 'fa';
      final isNew = !_isEditing || asDuplicate;
      final taskId = isNew ? _uuid.v4() : widget.existingTask!.task.id;
      final effectiveTitle = (asDuplicate && !duplicateForTomorrow)
          ? formatTaskCopyTitle(rawTitle, isFa: isFa)
          : rawTitle;
      final now = DateTime.now();
      final targetDate = duplicateForTomorrow
          ? DateTime(now.year, now.month, now.day).add(const Duration(days: 1))
          : _scheduledDate;

      DateTime? alarmDateTime;
      int? startMinute;
      if (_alarmTime != null) {
        alarmDateTime = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          _alarmTime!.hour,
          _alarmTime!.minute,
        );
        startMinute = _alarmTime!.hour * 60 + _alarmTime!.minute;
      }

      final companion = TasksCompanion(
        id: drift.Value(taskId),
        title: drift.Value(effectiveTitle),
        note: drift.Value(_noteController.text.trim()),
        spaceId: drift.Value(_selectedSpaceId),
        priority: drift.Value(_priority),
        isPinnedTop3: drift.Value(_isPinnedTop3),
        isRoutine: drift.Value(_repeatRule != 'none'),
        isCompleted: drift.Value(
          asDuplicate ? false : (widget.existingTask?.task.isCompleted ?? false),
        ),
        scheduledDate: drift.Value(targetDate),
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
      final noteText = _noteController.text.trim();

      await db.upsertTaskWithSubtasks(companion, subCompanions);

      // Schedule or cancel alarm without blocking sheet dismissal.
      if (alarmsEnabled && alarmDateTime != null) {
        unawaited(
          _scheduleAlarmInBackground(
            alarms: alarms,
            taskId: taskId,
            title: effectiveTitle,
            body: noteText,
            alarmTime: alarmDateTime,
            repeatRule: _repeatRule,
            isPersian: isFa,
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
            title: effectiveTitle,
            scheduledDate: targetDate,
            startMinuteOfDay: startMinute,
            spaceId: _selectedSpaceId,
            isNew: isNew,
            isDuplicate: asDuplicate,
            isForTomorrow: duplicateForTomorrow,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _scheduleAlarmInBackground({
    required LocalAlarmService alarms,
    required String taskId,
    required String title,
    required String body,
    required DateTime alarmTime,
    required String repeatRule,
    required bool isPersian,
  }) async {
    await alarms.ensurePermissions();
    await alarms.scheduleTaskAlarm(
      taskId: taskId,
      title: title,
      body: body,
      alarmTime: alarmTime,
      repeatRule: repeatRule,
      isPersian: isPersian,
    );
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

  InputDecoration _borderedDecoration(
    BuildContext context, {
    required String hintText,
    required IconData prefixIcon,
    bool hasError = false,
    EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 14,
    ),
  }) {
    final tokens = context.damchinTokens;
    final restBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(DamchinRadius.lg),
      borderSide: BorderSide(
        color: hasError ? DamchinColors.urgentCoral : tokens.neoCardBorder,
        width: 1.3,
      ),
    );
    final focusBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(DamchinRadius.lg),
      borderSide: BorderSide(
        color: hasError ? DamchinColors.urgentCoral : DamchinColors.violetMid,
        width: 1.8,
      ),
    );

    return InputDecoration(
      filled: true,
      fillColor: tokens.neoCardBg,
      contentPadding: contentPadding,
      hintText: hintText,
      hintStyle: context.textTheme.bodyMedium?.copyWith(
        color: hasError
            ? DamchinColors.urgentCoral.withValues(alpha: 0.8)
            : tokens.lightZoneTextSecondary.withValues(alpha: 0.72),
      ),
      prefixIcon: Icon(
        prefixIcon,
        size: 19,
        color: hasError ? DamchinColors.urgentCoral : DamchinColors.violetMid,
      ),
      border: restBorder,
      enabledBorder: restBorder,
      focusedBorder: focusBorder,
    );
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
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      gradient: DamchinColors.brandGradient,
                                      borderRadius: BorderRadius.circular(DamchinRadius.md),
                                    ),
                                    child: Icon(
                                      _isEditing ? Icons.edit_note_rounded : Icons.add_task_rounded,
                                      size: 19,
                                      color: DamchinColors.pureWhite,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _isEditing
                                          ? (isFa ? 'ویرایش کار' : 'Edit Task')
                                          : (isFa ? 'کار جدید' : 'New Task'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textTheme.titleLarge?.copyWith(
                                        color: tokens.lightZoneTextPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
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
                        const SizedBox(height: 14),
                        Text(
                          l10n.taskTitleLabel,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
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
                          style: context.textTheme.titleMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: _borderedDecoration(
                            context,
                            hintText: l10n.taskTitleHint,
                            prefixIcon: Icons.edit_outlined,
                            hasError: _showTitleError,
                          ),
                        ),
                        if (_showTitleError)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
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
                        const SizedBox(height: 12),
                        Text(
                          l10n.taskNoteLabel,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          key: const ValueKey('task_editor_note_field'),
                          controller: _noteController,
                          minLines: 2,
                          maxLines: 4,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: tokens.lightZoneTextPrimary,
                          ),
                          decoration: _borderedDecoration(
                            context,
                            hintText: l10n.taskNoteHint,
                            prefixIcon: Icons.notes_rounded,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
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
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _newSubtaskController,
                                          autofocus: true,
                                          onSubmitted: (_) => _addSubtaskFromInput(),
                                          style: context.textTheme.bodyMedium?.copyWith(
                                            color: tokens.lightZoneTextPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            isDense: true,
                                            filled: true,
                                            fillColor: tokens.neoCardBg,
                                            contentPadding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            hintText: l10n.addSubtask,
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
                                      const SizedBox(width: 4),
                                      IconButton(
                                        onPressed: _addSubtaskFromInput,
                                        icon: Icon(Icons.check_circle_rounded, color: context.colorScheme.primary),
                                      ),
                                    ],
                                  ),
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_inlineCopyNotice != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.doneBadgeBg,
                                borderRadius: BorderRadius.circular(DamchinRadius.md),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.assignment_turned_in_rounded,
                                    size: 16,
                                    color: tokens.doneBadgeText,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _inlineCopyNotice!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textTheme.labelSmall?.copyWith(
                                        color: tokens.doneBadgeText,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            if (_isEditing) ...[
                              DamchinCircleIconButton(
                                isDarkGlass: false,
                                onTap: _deleteTask,
                                icon: Icon(Icons.delete_outline_rounded, size: 20, color: tokens.urgentBadgeText),
                              ),
                              const SizedBox(width: 8),
                              DamchinCircleIconButton(
                                key: const ValueKey('task_editor_copy_btn'),
                                isDarkGlass: false,
                                tooltip: l10n.copyTaskTooltip,
                                onTap: _handleCopyAction,
                                icon: const Icon(Icons.content_copy_rounded, size: 19, color: DamchinColors.violetMid),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Damchin3DButton(
                                label: l10n.saveOnDevice,
                                icon: const Icon(Icons.save_outlined, size: 20, color: DamchinColors.pureWhite),
                                onPressed: () => _saveTask(),
                              ),
                            ),
                          ],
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
