import '../../l10n/app_localizations.dart';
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
        middle:  Text(AppLocalizations.of(context)!.phPermissionsTitle),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            if (_loading)
               Center(child: CupertinoActivityIndicator())
            else ...[
              AppSection(
                title: AppLocalizations.of(context)!.phNotificationsTitle,
                children: [
                  AppListTile(
                    title: 'POST_NOTIFICATIONS (Android 13+)',
                    subtitle: _notifications
                        ? AppLocalizations.of(context)!.notificationsOn
                        : AppLocalizations.of(context)!.notificationsOff,
                    info: _notifications ? AppLocalizations.of(context)!.liveStatusGranted : AppLocalizations.of(context)!.liveStatusNotGranted,
                    onTap: _notifications ? null : _requestNotifications,
                  ),
                  if (!_notifications)
                    AppListTile(
                      title: AppLocalizations.of(context)!.phOpenSettings,
                      onTap: _requestNotifications,
                    ),
                ],
              ),
               SizedBox(height: AppSpacing.lg),
              AppSection(
                title: 'Do Not Disturb',
                children: [
                  AppListTile(
                    title: AppLocalizations.of(context)!.phDndTitle,
                    subtitle: AppLocalizations.of(context)!.phDndDesc,
                    info: _dnd ? AppLocalizations.of(context)!.liveStatusGranted : AppLocalizations.of(context)!.liveStatusNotGranted,
                    onTap: _dnd ? null : _requestDnd,
                  ),
                ],
              ),
               SizedBox(height: AppSpacing.lg),
  AppSection(
                title: AppLocalizations.of(context)!.phExactAlarmTitle,
                children: [
                  AppListTile(
                    title: AppLocalizations.of(context)!.phExactAlarmLabel,
                    subtitle: _exactAlarm
                        ? AppLocalizations.of(context)!.permExactAlarmGranted
                        : AppLocalizations.of(context)!.permExactAlarmNotGranted,
                    info: _exactAlarm ? AppLocalizations.of(context)!.liveStatusGranted : AppLocalizations.of(context)!.liveStatusNotGranted,
                    onTap: _exactAlarm ? null : _requestExactAlarm,
                  ),
                ],
              ),
                SizedBox(height: AppSpacing.lg),
               AppSection(
                title: AppLocalizations.of(context)!.phBatteryTitle,
                children: [
                  AppListTile(
                    title: AppLocalizations.of(context)!.phBatteryDisable,
                    subtitle: _battery
                        ? AppLocalizations.of(context)!.permBatteryGranted
                        : AppLocalizations.of(context)!.permBatteryNotGranted,
                    info: _battery ? AppLocalizations.of(context)!.liveStatusGranted : AppLocalizations.of(context)!.liveStatusNotGranted,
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
