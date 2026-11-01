import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/exact_alarm_service.dart';
import '../../../core/task_reminder_service.dart';
import '../../../state/focus_store.dart';

class ReminderDiagnosticsScreen extends StatefulWidget {
  const ReminderDiagnosticsScreen({super.key});

  @override
  State<ReminderDiagnosticsScreen> createState() =>
      _ReminderDiagnosticsScreenState();
}

class _ReminderDiagnosticsScreenState extends State<ReminderDiagnosticsScreen> {
  bool _notificationsEnabled = false;
  bool _exactAlarms = true;
  int _missed = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final store = context.read<FocusStore>();
    final notifications = await TaskReminderService.areNotificationsEnabled();
    final exact = await ExactAlarmService.canScheduleExactAlarms();
    final missed = await store.countPotentiallyMissedReminders();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = notifications;
      _exactAlarms = exact;
      _missed = missed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Проверить напоминания'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Статус',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _statusRow('Уведомления разрешены', _notificationsEnabled),
                  _statusRow('Точные будильники', _exactAlarms),
                  _statusRow(
                    'Возможно пропущено',
                    _missed == 0,
                    info: '$_missed',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!_notificationsEnabled)
              AppCard(
                child: Text(
                  'Разрешите уведомления в системных настройках, иначе напоминания не будут показаны.',
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              ),
            if (!_exactAlarms) ...[
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Разрешить точные будильники',
                icon: CupertinoIcons.alarm,
                onPressed: () async {
                  await ExactAlarmService.requestExactAlarmPermission();
                  await _refresh();
                },
              ),
            ],
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Тест: напоминание через 1 минуту',
              icon: CupertinoIcons.bell,
              onPressed: () async {
                await TaskReminderService.scheduleTestReminder();
                if (context.mounted) {
                  await showAppAlert(
                    context,
                    title: 'Готово',
                    message: 'Проверьте уведомление через 1 минуту.',
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Обновить статус',
              icon: CupertinoIcons.refresh,
              onPressed: _refresh,
            ),
            if (_missed > 0) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Text(
                  'Найдено $_missed просроченных или неподтверждённых напоминаний. Проверьте карточки задач и при необходимости перенесите их.',
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String title, bool ok, {String? info}) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            ok
                ? CupertinoIcons.check_mark_circled_solid
                : CupertinoIcons.xmark_circle_fill,
            color: ok ? colors.green : colors.red,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title)),
          if (info != null)
            Text(info, style: TextStyle(color: colors.secondaryLabel)),
        ],
      ),
    );
  }
}
