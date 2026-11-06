import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/auto_backup_service.dart';
import '../../../core/backup_service.dart';
import '../../../core/dnd_service.dart';
import '../../../core/exact_alarm_service.dart';
import '../../../core/reminder_service.dart';
import '../../../data/models/task.dart';
import '../../../state/finance_store.dart';
import '../../../state/focus_store.dart';
import '../../../state/settings_controller.dart';

/// Публичная панель настроек фокуса. Встраивается в общие настройки
/// (вкладка «Фокус») или может использоваться как отдельный мини-экран.
class FocusSettingsPanel extends StatefulWidget {
  const FocusSettingsPanel({super.key});

  @override
  State<FocusSettingsPanel> createState() => _FocusSettingsPanelState();
}

class _FocusSettingsPanelState extends State<FocusSettingsPanel> {
  final _dayGoalController = TextEditingController();
  final _weekGoalController = TextEditingController();
  bool _busy = false;
  String _focusGroup = 'reminders';
  int _autoBackupCount = 0;
  DateTime? _autoBackupLatest;

  @override
  void initState() {
    super.initState();
    _loadAutoBackupStatus();
  }

  Future<void> _loadAutoBackupStatus() async {
    final status = await AutoBackupService.status();
    if (!mounted) return;
    setState(() {
      _autoBackupCount = status.count;
      _autoBackupLatest = status.latest;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.read<FocusStore>();
    if (_dayGoalController.text.isEmpty) {
      _dayGoalController.text = store.goalFor('day').toString();
    }
    if (_weekGoalController.text.isEmpty) {
      _weekGoalController.text = store.goalFor('week').toString();
    }
  }

  @override
  void dispose() {
    _dayGoalController.dispose();
    _weekGoalController.dispose();
    super.dispose();
  }

  Future<void> _saveGoals() async {
    final day = int.tryParse(_dayGoalController.text.trim());
    final week = int.tryParse(_weekGoalController.text.trim());
    if (day == null || day <= 0 || week == null || week <= 0) {
      await showAppAlert(
        context,
        title: 'Неверное значение',
        message: 'Введите числа больше 0.',
      );
      return;
    }
    final store = context.read<FocusStore>();
    await store.setGoal('day', day);
    await store.setGoal('week', week);
    if (mounted) {
      await showAppAlert(
        context,
        title: 'Сохранено',
        message: 'Цели обновлены.',
      );
    }
  }

  Future<void> _pickReminderTime(SettingsController settings) async {
    final picked = await showAppDatePicker(
      context,
      initial: DateTime(
        2024,
        1,
        1,
        settings.reminderHour,
        settings.reminderMinute,
      ),
      title: 'Время напоминания',
      mode: CupertinoDatePickerMode.time,
    );
    if (picked == null || !mounted) return;
    await settings.setReminder(true, hour: picked.hour, minute: picked.minute);
    if (settings.reminderEnabled) {
      await ReminderService.scheduleDaily(picked.hour, picked.minute);
    }
    if (mounted) setState(() {});
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final data = context.read<FocusStore>().backupData();
      final ok = await BackupService.saveJson(data);
      if (ok) {
        await context.read<SettingsController>().markBackupNow();
      }
      if (mounted && ok) {
        await showAppAlert(
          context,
          title: 'Готово',
          message: 'Резервная копия сохранена.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: 'Восстановить данные?',
      message: 'Текущие сессии и цели будут заменены.',
      destructive: true,
      confirmLabel: 'Восстановить',
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      final data = await BackupService.pickJson();
      if (data == null) return;
      FocusStore.validateFocusBackup(data);
      final safetyPath = await AutoBackupService.run();
      if (safetyPath == null) {
        throw const FormatException('Не удалось создать аварийную копию');
      }
      await AutoBackupService.validateEmergencyBackup(safetyPath);
      try {
        final result = await store.restoreFromBackup(data);
        await context.read<SettingsController>().markImportNow();
        if (mounted) {
          await showAppAlert(
            context,
            title: 'Готово',
            message: 'Восстановлено сессий: ${result.sessions}.',
          );
        }
      } catch (e) {
        try {
          final previous = await BackupService.readJsonFile(safetyPath);
          await store.restoreFromBackup(previous);
        } catch (_) {
          try {
            await store.load();
          } catch (_) {}
        }
        if (mounted) {
          await showAppAlert(
            context,
            title: 'Ошибка восстановления',
            message:
                'Данные сохранены. Копия безопасности: ${safetyPath ?? 'не создана'}. $e',
          );
        }
        return;
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _busy = true);
    try {
      final store = context.read<FocusStore>();
      final rows = <List<dynamic>>[
        [
          'id',
          'title',
          'project',
          'status',
          'priority',
          'deadline',
          'duration_minutes',
          'created_at',
        ],
        for (final t in store.tasks)
          [
            t.id,
            t.title,
            t.projectId ?? '',
            t.status.name,
            t.priority.name,
            t.deadlineAt?.toIso8601String() ?? '',
            t.durationMinutes ?? 0,
            t.createdAt.toIso8601String(),
          ],
      ];
      final bytes = Uint8List.fromList(
        utf8.encode(const CsvEncoder().convert(rows)),
      );
      final uri = await FilePicker.saveFile(
        fileName:
            'focus-tasks-${DateTime.now().toIso8601String().substring(0, 10)}.csv',
        bytes: bytes,
        mimeType: 'text/csv',
      );
      if (mounted && uri != null) {
        await showAppAlert(context, title: 'Готово', message: 'CSV сохранён');
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importCsv() async {
    setState(() => _busy = true);
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
        dialogTitle: 'Импорт задач',
      );
      if (result == null) return;

      final bytes = await result.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      var rows = const CsvDecoder().convert(text);
      if (rows.isNotEmpty && rows.first.length <= 1) {
        rows = const CsvDecoder(fieldDelimiter: ';').convert(text);
      }
      if (rows.isEmpty) {
        if (mounted) {
          await showAppAlert(
            context,
            title: 'Импорт CSV',
            message: 'Нечего импортировать',
          );
        }
        return;
      }

      final first = rows.first
          .map((e) => e.toString().toLowerCase().trim())
          .toList();
      final hasHeader = first.any(
        (h) => h.contains('title') || h.contains('id'),
      );

      int titleIndex;
      int priorityIndex;
      int deadlineIndex;
      int dataStart;

      if (hasHeader) {
        int findColumn(String name, int fallback) {
          final i = first.indexWhere((h) => h == name || h.contains(name));
          return i >= 0 ? i : fallback;
        }

        titleIndex = findColumn('title', 1);
        priorityIndex = findColumn('priority', 4);
        deadlineIndex = findColumn('deadline', 5);
        dataStart = 1;
      } else {
        titleIndex = 0;
        priorityIndex = -1;
        deadlineIndex = -1;
        dataStart = 0;
      }

      final store = context.read<FocusStore>();
      int count = 0;
      for (var i = dataStart; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty || row.every((e) => e.toString().trim().isEmpty)) {
          continue;
        }

        String title = '';
        if (titleIndex >= 0 && titleIndex < row.length) {
          title = row[titleIndex].toString().trim();
        }
        if (title.isEmpty) continue;

        TaskPriority priority = TaskPriority.medium;
        if (priorityIndex >= 0 && priorityIndex < row.length) {
          final raw = row[priorityIndex].toString().trim().toLowerCase();
          priority = TaskPriority.values.firstWhere(
            (p) => p.name == raw,
            orElse: () => TaskPriority.medium,
          );
        }

        DateTime? deadline;
        if (deadlineIndex >= 0 && deadlineIndex < row.length) {
          final raw = row[deadlineIndex].toString().trim();
          if (raw.isNotEmpty) {
            deadline = DateTime.tryParse(raw);
          }
        }

        await store.createTask(
          title: title,
          priority: priority,
          deadlineAt: deadline,
        );
        count++;
      }

      if (mounted) {
        if (count == 0) {
          await showAppAlert(
            context,
            title: 'Импорт CSV',
            message: 'Нечего импортировать',
          );
        } else {
          await showAppAlert(
            context,
            title: 'Импорт CSV',
            message: 'Импортировано $count',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearData() async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: 'Очистить данные?',
      message: 'Все сессии будут удалены. Действие нельзя отменить.',
      destructive: true,
      confirmLabel: 'Очистить',
    );
    if (!ok) return;
    await store.clearAll();
    if (mounted) {
      await showAppAlert(context, title: 'Готово', message: 'Данные очищены.');
    }
  }

  String _focusGroupLabel(String value) {
    return switch (value) {
      'reminders' => 'Напоминания',
      'goals' => 'Цели',
      'focusmode' => 'Фокус-режим',
      'backup' => 'Автобэкап',
      'data' => 'Данные',
      _ => 'Напоминания',
    };
  }

  Future<void> _pickFocusGroup() async {
    final result = await showAppActionSheet<String>(
      context,
      title: 'Группа настроек',
      options: _focusGroups,
      labelOf: _focusGroupLabel,
      selected: _focusGroup,
    );
    if (result != null && mounted) setState(() => _focusGroup = result);
  }

  String get _reminderTimeLabel =>
      '${context.read<SettingsController>().reminderHour.toString().padLeft(2, '0')}:'
      '${context.read<SettingsController>().reminderMinute.toString().padLeft(2, '0')}';

  Widget _groupSelector() {
    return AppSection(
      title: 'Настройки фокуса',
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        AppListTile(
          title: 'Раздел',
          info: _focusGroupLabel(_focusGroup),
          icon: CupertinoIcons.slider_horizontal_3,
          onTap: _pickFocusGroup,
        ),
      ],
    );
  }

  Widget _remindersSection(SettingsController settings) {
    return AppSection(
      title: 'Напоминания',
      footer:
          'Точные будильники нужны, чтобы напоминание приходило минута в '
          'минуту, а не с задержкой системы.',
      children: [
        AppListTile(
          title: 'Ежедневное напоминание',
          subtitle: 'Напомнить о цели на день',
          icon: CupertinoIcons.bell,
          trailing: CupertinoSwitch(
            value: settings.reminderEnabled,
            onChanged: (value) async {
              if (value) {
                await settings.setReminder(true);
                await ReminderService.scheduleDaily(
                  settings.reminderHour,
                  settings.reminderMinute,
                );
              } else {
                await settings.setReminder(false);
                await ReminderService.cancel();
              }
              if (mounted) setState(() {});
            },
          ),
        ),
        if (settings.reminderEnabled)
          AppListTile(
            title: 'Время',
            info: _reminderTimeLabel,
            icon: CupertinoIcons.clock,
            onTap: () => _pickReminderTime(settings),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: SecondaryButton(
            label: 'Разрешить точные будильники',
            icon: CupertinoIcons.alarm,
            onPressed: () async {
              final granted = await ExactAlarmService.canScheduleExactAlarms();
              if (!context.mounted) return;
              if (granted) {
                await showAppAlert(
                  context,
                  title: 'Доступ есть',
                  message: 'Точные будильники доступны.',
                );
                return;
              }
              await ExactAlarmService.requestExactAlarmPermission();
              final after = await ExactAlarmService.canScheduleExactAlarms();
              if (!context.mounted) return;
              await showAppAlert(
                context,
                title: after ? 'Доступ есть' : 'Нет доступа',
                message: after
                    ? 'Точные будильники доступны.'
                    : 'Разрешите доступ в системных настройках Android.',
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _goalsSection() {
    return AppSection(
      title: 'Цели',
      footer: 'Цель считается по времени в фокусе за день и за неделю.',
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: AppField(
            controller: _dayGoalController,
            label: 'День, мин',
            keyboardType: TextInputType.number,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: AppField(
            controller: _weekGoalController,
            label: 'Неделя, мин',
            keyboardType: TextInputType.number,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: PrimaryButton(
            label: 'Сохранить цели',
            icon: CupertinoIcons.checkmark_alt,
            onPressed: _saveGoals,
          ),
        ),
      ],
    );
  }

  Widget _focusModeSection(SettingsController settings) {
    return AppSection(
      title: 'Фокус-режим',
      children: [
        AppListTile(
          title: 'Не беспокоить во время сессии',
          subtitle: 'Android: отключить уведомления',
          icon: CupertinoIcons.moon,
          trailing: CupertinoSwitch(
            value: settings.dndEnabled,
            onChanged: (value) async {
              if (value) {
                final granted = await DndService.isAccessGranted();
                if (!granted) await DndService.requestAccess();
              }
              await settings.setDndEnabled(value);
              if (mounted) setState(() {});
            },
          ),
        ),
        if (settings.dndEnabled)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: SecondaryButton(
              label: 'Проверить доступ',
              onPressed: () async {
                final granted = await DndService.isAccessGranted();
                if (!context.mounted) return;
                await showAppAlert(
                  context,
                  title: granted ? 'Доступ есть' : 'Нет доступа',
                  message: granted
                      ? 'Не беспокоить включится автоматически.'
                      : 'Разрешите доступ в настройках Android.',
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _backupSection(SettingsController settings) {
    final latest = _autoBackupLatest == null
        ? 'Резервных копий нет'
        : 'Последняя: ${DateFormat('dd.MM.yyyy HH:mm').format(_autoBackupLatest!)}';
    return AppSection(
      title: 'Автобэкап',
      footer: 'Копия создаётся раз в сутки и хранится на устройстве.',
      children: [
        AppListTile(
          title: 'Ежедневный бэкап',
          icon: CupertinoIcons.arrow_2_circlepath,
          trailing: CupertinoSwitch(
            value: settings.autoBackupEnabled,
            onChanged: (value) async {
              await settings.setAutoBackupEnabled(value);
              if (value) {
                await Workmanager().registerPeriodicTask(
                  'focus-auto-backup',
                  'focus-auto-backup',
                  frequency: const Duration(hours: 24),
                  initialDelay: const Duration(minutes: 10),
                  existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
                );
              } else {
                await Workmanager().cancelByUniqueName('focus-auto-backup');
              }
              if (mounted) setState(() {});
            },
          ),
        ),
        AppListTile(
          title: 'Резервные копии',
          subtitle: latest,
          info: '$_autoBackupCount',
          icon: CupertinoIcons.archivebox,
          onTap: () async {
            await _loadAutoBackupStatus();
            if (!context.mounted) return;
            await showAppAlert(
              context,
              title: 'Резервные копии',
              message: 'Найдено: $_autoBackupCount',
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: SecondaryButton(
            label: 'Выполнить бэкап сейчас',
            icon: CupertinoIcons.cloud_download,
            onPressed: () async {
              final path = await AutoBackupService.run();
              if (!context.mounted) return;
              await showAppAlert(
                context,
                title: path == null ? 'Ошибка' : 'Готово',
                message: path ?? 'Не удалось создать бэкап.',
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _dataSection() {
    final restricted = _isChildRestricted(context);
    return AppSection(
      title: 'Данные фокуса',
      footer: restricted
          ? 'В детском профиле доступен только экспорт.'
          : 'Файлы сохраняются на устройство и никуда не отправляются.',
      children: [
        AppListTile(
          title: 'Экспорт JSON',
          icon: CupertinoIcons.arrow_up_doc,
          onTap: _exportBackup,
        ),
        if (!restricted)
          AppListTile(
            title: 'Восстановить JSON',
            icon: CupertinoIcons.arrow_down_doc,
            onTap: _importBackup,
          ),
        AppListTile(
          title: 'Экспорт CSV',
          icon: CupertinoIcons.table,
          onTap: _exportCsv,
        ),
        if (!restricted)
          AppListTile(
            title: 'Импорт CSV',
            icon: CupertinoIcons.table,
            onTap: _importCsv,
          ),
        if (!restricted)
          AppListTile(
            title: 'Очистить данные',
            icon: CupertinoIcons.trash,
            destructive: true,
            onTap: _clearData,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    if (_busy) {
      return const SizedBox(
        height: 320,
        child: Center(child: CupertinoActivityIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _groupSelector(),
        if (_focusGroup == 'reminders') _remindersSection(settings),
        if (_focusGroup == 'goals') _goalsSection(),
        if (_focusGroup == 'focusmode') _focusModeSection(settings),
        if (_focusGroup == 'backup') _backupSection(settings),
        if (_focusGroup == 'data') _dataSection(),
      ],
    );
  }
}

/// Мини-экран «Настройки фокуса» (если его ещё где-то открывают напрямую).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Настройки фокуса'),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: const [FocusSettingsPanel()],
            ),
          ),
        ),
      ),
    );
  }
}

const _focusGroups = ['reminders', 'goals', 'focusmode', 'backup', 'data'];

bool _isChildRestricted(BuildContext context) {
  try {
    final store = context.read<FinanceStore>();
    final active = store.members.where((m) => m.deletedAt == null).toList();
    if (active.isEmpty) return false;
    return active.every((m) => m.isChild);
  } catch (_) {
    return false;
  }
}
