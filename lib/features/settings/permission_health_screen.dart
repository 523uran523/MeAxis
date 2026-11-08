// Minimal health screen for Android 13+ permissions: notification + exact alarm.
import 'package:flutter/cupertino.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/dnd_service.dart';
import '../../core/battery_optimization_service.dart';
import '../../core/exact_alarm_service.dart';
import '../../core/task_reminder_service.dart';

class PermissionHealthScreen extends StatefulWidget {
  const PermissionHealthScreen({super.key});

  @override
  State<PermissionHealthScreen> createState() => _PermissionHealthScreenState();
}

class _PermissionHealthScreenState extends State<PermissionHealthScreen> {
  bool _notifications = true;
  bool _exactAlarm = true;
  bool _dnd = true;
  bool _battery = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final notif = await TaskReminderService.areNotificationsEnabled();
    final exact = await ExactAlarmService.canScheduleExactAlarms();
    final dnd = await DndService.isAccessGranted();
    final battery = await BatteryOptimizationService.isIgnoringBatteryOptimizations();
    if (!mounted) return;
    setState(() {
      _notifications = notif;
      _exactAlarm = exact;
      _dnd = dnd;
      _battery = battery;
      _loading = false;
    });
  }

  Future<void> _requestNotifications() async {
    await _refresh();
  }

  Future<void> _requestExactAlarm() async {
    await ExactAlarmService.requestExactAlarmPermission();
    await _refresh();
  }

  Future<void> _requestBattery() async {
    await BatteryOptimizationService.requestIgnoreBatteryOptimizations();
    await _refresh();
  }

  Future<void> _requestDnd() async {
    await DndService.requestAccess();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Проверка разрешений'),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            if (_loading)
              const Center(child: CupertinoActivityIndicator())
            else ...[
              AppSection(
                title: 'Уведомления',
                children: [
                  AppListTile(
                    title: 'POST_NOTIFICATIONS (Android 13+)',
                    subtitle: _notifications
                        ? 'Разрешение выдано — напоминания могут приходить.'
                        : 'Выключено — напоминания не сработают.',
                    info: _notifications ? 'Выдано' : 'Не выдано',
                    onTap: _notifications ? null : _requestNotifications,
                  ),
                  if (!_notifications)
                    AppListTile(
                      title: 'Открыть настройки приложения',
                      onTap: _requestNotifications,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSection(
                title: 'Do Not Disturb',
                children: [
                  AppListTile(
                    title: 'Право на DND-режим',
                    subtitle: 'Нужно для автоматического включения тишины.',
                    info: _dnd ? 'Выдано' : 'Не выдано',
                    onTap: _dnd ? null : _requestDnd,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
  AppSection(
                title: 'Точный запуск будильников',
                children: [
                  AppListTile(
                    title: 'Точные будильники (Android 12+)',
                    subtitle: _exactAlarm
                        ? 'Разрешение выдано.'
                        : 'Без него напоминания будут неточными.',
                    info: _exactAlarm ? 'Выдано' : 'Не выдано',
                    onTap: _exactAlarm ? null : _requestExactAlarm,
                  ),
                ],
              ),
               const SizedBox(height: AppSpacing.lg),
               AppSection(
                title: 'Оптимизация батареи',
                children: [
                  AppListTile(
                    title: 'Отключить оптимизацию (Android)',
                    subtitle: _battery
                        ? 'Приложение не ограничивается системой — напоминания стабильны.'
                        : 'Включена оптимизация батареи — могут задерживаться уведомления.',
                    info: _battery ? 'Выдано' : 'Не выдано',
                    onTap: _battery ? null : _requestBattery,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
