import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

import '../../../app/theme/app_theme.dart';
import '../../../data/models/task.dart';
import '../../../app/ui.dart';
import '../../../core/auto_backup_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import '../../../core/backup_service.dart';
import '../../../core/dnd_service.dart';
import '../../../core/exact_alarm_service.dart';
import '../management/management_screen.dart';
import '../../../core/reminder_service.dart';

import '../../../state/focus_store.dart';
import '../../../state/settings_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _dayGoalController = TextEditingController();
  final _weekGoalController = TextEditingController();
  bool _busy = false;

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

  Future<void> _saveDayGoal() async {
    final value = int.tryParse(_dayGoalController.text.trim());
    if (value == null || value <= 0) {
      await showAppAlert(context, title: 'Неверное значение', message: 'Введите число больше 0.');
      return;
    }
    await context.read<FocusStore>().setGoal('day', value);
    if (mounted) await showAppAlert(context, title: 'Сохранено', message: 'Дневная цель обновлена.');
  }

  Future<void> _saveWeekGoal() async {
    final value = int.tryParse(_weekGoalController.text.trim());
    if (value == null || value <= 0) {
      await showAppAlert(context, title: 'Неверное значение', message: 'Введите число больше 0.');
      return;
    }
    await context.read<FocusStore>().setGoal('week', value);
    if (mounted) await showAppAlert(context, title: 'Сохранено', message: 'Недельная цель обновлена.');
  }

  Future<void> _pickReminderTime(SettingsController settings) async {
    final initial = DateTime(2024, 1, 1, settings.reminderHour, settings.reminderMinute);
    DateTime selected = initial;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (modalContext) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  child: const Text('Отмена'),
                  onPressed: () => Navigator.of(modalContext).pop(),
                ),
                CupertinoButton(
                  child: const Text('Готово'),
                  onPressed: () async {
                    await settings.setReminder(true,
                        hour: selected.hour, minute: selected.minute);
                    if (settings.reminderEnabled) {
                      await ReminderService.scheduleDaily(selected.hour, selected.minute);
                    }
                    if (modalContext.mounted) Navigator.of(modalContext).pop();
                    setState(() {});
                  },
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: initial,
                onDateTimeChanged: (dt) => selected = dt,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final data = context.read<FocusStore>().backupData();
      final ok = await BackupService.saveJson(data);
      if (mounted && ok) {
        await showAppAlert(context, title: 'Готово', message: 'Резервная копия сохранена.');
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
      final result = await store.restoreFromBackup(data);
      if (mounted) {
        await showAppAlert(
          context,
          title: 'Готово',
          message: 'Восстановлено сессий: ${result.sessions}.',
        );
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
        ['id', 'title', 'project', 'status', 'priority', 'deadline', 'duration_minutes', 'created_at'],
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
      final bytes = Uint8List.fromList(utf8.encode(const CsvEncoder().convert(rows)));
      final uri = await FilePicker.saveFile(
        fileName: 'focus-tasks-${DateTime.now().toIso8601String().substring(0, 10)}.csv',
        bytes: bytes,
        mimeType: 'text/csv',
      );
      if (mounted && uri != null) {
        await showAppAlert(context, title: 'Готово', message: 'CSV сохранён');
      }
    } catch (e) {
      if (mounted) await showAppAlert(context, title: 'Ошибка', message: e.toString());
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
    if (mounted) await showAppAlert(context, title: 'Готово', message: 'Данные очищены.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final settings = context.watch<SettingsController>();

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Настройки')),
      child: _busy
          ? const Center(child: CupertinoActivityIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                SectionLabel('Внешний вид'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Тема'),
                          const Spacer(),
                          CupertinoSegmentedControl<AppThemeMode>(
                            groupValue: settings.themeMode,
                            onValueChanged: settings.setThemeMode,
                            children: {
                              for (final m in AppThemeMode.values)
                                m: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 6),
                                  child: Text(m.shortLabel),
                                ),
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('Напоминания'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Ежедневное напоминание'),
                          const Spacer(),
                          CupertinoSwitch(
                            value: settings.reminderEnabled,
                            onChanged: (v) async {
                              if (v) {
                                await settings.setReminder(true);
                                await ReminderService.scheduleDaily(
                                    settings.reminderHour, settings.reminderMinute);
                              } else {
                                await settings.setReminder(false);
                                await ReminderService.cancel();
                              }
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                      if (settings.reminderEnabled) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text('Время',
                                style: TextStyle(color: colors.secondaryLabel)),
                            const Spacer(),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => _pickReminderTime(settings),
                              child: Text(
                                '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Разрешить точные будильники (Android 12+)',
                  icon: CupertinoIcons.alarm,
                  onPressed: () async {
                    final granted = await ExactAlarmService.canScheduleExactAlarms();
                    if (!context.mounted) return;
                    if (granted) {
                      await showAppAlert(context, title: 'Доступ есть', message: 'Точные будильники доступны.');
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
                const SizedBox(height: 16),
                SectionLabel('Цели'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Text('День, мин')),
                          SizedBox(
                            width: 90,
                            child: CupertinoTextField(
                              controller: _dayGoalController,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: _saveDayGoal,
                            child: const Text('ОК'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Expanded(child: Text('Неделя, мин')),
                          SizedBox(
                            width: 90,
                            child: CupertinoTextField(
                              controller: _weekGoalController,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: _saveWeekGoal,
                            child: const Text('ОК'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('Фокус-режим'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Не беспокоить во время сессии (Android)'),
                          ),
                          CupertinoSwitch(
                            value: settings.dndEnabled,
                            onChanged: (v) async {
                              if (v) {
                                final granted = await DndService.isAccessGranted();
                                if (!granted) {
                                  await DndService.requestAccess();
                                }
                              }
                              await settings.setDndEnabled(v);
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                      if (settings.dndEnabled) ...[
                        const SizedBox(height: 10),
                        SecondaryButton(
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
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('Автобэкап'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Text('Ежедневный бэкап')),
                          CupertinoSwitch(
                            value: settings.autoBackupEnabled,
                            onChanged: (v) async {
                              await settings.setAutoBackupEnabled(v);
                              if (v) {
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
                        ],
                      ),
                      const SizedBox(height: 10),
                      SecondaryButton(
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('Интерфейс'),
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('Режим'),
                          const Spacer(),
                          CupertinoSegmentedControl<AppInterfaceMode>(
                            groupValue: settings.interfaceMode,
                            onValueChanged: settings.setInterfaceMode,
                            children: {
                              for (final mode in AppInterfaceMode.values)
                                mode: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                  child: Text(mode.label),
                                ),
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Простой: меньше деталей, Стандарт: текущий баланс, Расширенный: больше возможностей.',
                        style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('Данные'),
                AppCard(
                  child: Column(
                    children: [
                      _ActionTile(
                        icon: CupertinoIcons.folder,
                        label: 'Проекты и теги',
                        onTap: () => Navigator.of(context, rootNavigator: true).push(
                          CupertinoPageRoute(builder: (_) => const ManagementScreen()),
                        ),
                      ),
                      Hairline(indent: 0),
                      _ActionTile(
                        icon: CupertinoIcons.cloud_download,
                        label: 'Экспорт JSON',
                        onTap: _exportBackup,
                      ),
                      Hairline(indent: 0),
                      _ActionTile(
                        icon: CupertinoIcons.cloud_upload,
                        label: 'Восстановить JSON',
                        onTap: _importBackup,
                      ),
                      Hairline(indent: 0),
                      _ActionTile(
                        icon: CupertinoIcons.table,
                        label: 'Экспорт CSV',
                        onTap: _exportCsv,
                      ),
                      Hairline(indent: 0),
                      _ActionTile(
                        icon: CupertinoIcons.table,
                        label: 'Импорт CSV',
                        onTap: _importCsv,
                      ),
                      Hairline(indent: 0),
                      _ActionTile(
                        icon: CupertinoIcons.trash,
                        label: 'Очистить данные',
                        destructive: true,
                        onTap: _clearData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionLabel('О приложении'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Focus', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Локальный трекер фокуса и помодоро. Все данные хранятся на устройстве.',
                          style: TextStyle(color: colors.secondaryLabel, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text('Версия 0.1.0', style: TextStyle(color: colors.tertiaryLabel, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = destructive ? colors.red : colors.accent;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(vertical: 8),
      onPressed: onTap,
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  color: destructive ? colors.red : colors.label,
                  fontSize: 16)),
          const Spacer(),
          Icon(CupertinoIcons.chevron_forward,
              size: 16, color: colors.tertiaryLabel),
        ],
      ),
    );
  }
}