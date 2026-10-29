import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/licensing/license_service.dart';
import '../../state/settings_controller.dart';
import '../categories/categories_screen.dart';
import '../focus/history/history_screen.dart';
import '../focus/inbox/inbox_screen.dart';
import '../focus/management/management_screen.dart';
import '../focus/review/review_screen.dart';
import '../focus/settings/settings_screen.dart' as focus_settings;
import '../focus/stats/stats_screen.dart';
import '../goals/goals_screen.dart';
import '../loans/debts_screen.dart';
import '../loans/loans_screen.dart';
import '../licensing/license_screen.dart';
import '../licensing/legal_screen.dart';
import '../licensing/paywall_screen.dart';
import '../members/members_screen.dart';
import '../recurring/recurring_screen.dart';
import '../settings/settings_screen.dart' as app_settings;
import '../focus/tasks/tasks_screen.dart';
import 'financial_tasks_screen.dart';
import 'unified_goals_screen.dart';
import 'unified_search_screen.dart';
import 'finance_calendar_screen.dart';

class MeAxisMoreScreen extends StatelessWidget {
  const MeAxisMoreScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final license = context.watch<LicenseService>();
    final settings = context.watch<SettingsController>();
    final advanced = settings.interfaceMode != AppInterfaceMode.simple;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Ещё')),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2F6BFF), Color(0xFF7A5CFF)],
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.compass_fill,
                      color: Color(0xFFFFFFFF),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MeAxis',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: colors.label,
                          ),
                        ),
                        Text(
                          'Задачи, время и деньги в одном месте',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _push(
                      context,
                      license.isPremium
                          ? LicenseScreen(service: license)
                          : PaywallScreen(service: license),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: license.isPremium
                            ? const Color(0xFF34C759).withValues(alpha: 0.16)
                            : colors.cardElevated,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        license.isPremium
                            ? 'Premium'
                            : license.state == LicenseState.demo
                                ? 'Демо · ${license.demoDaysLeft} дн.'
                                : 'Активировать',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: license.isPremium
                              ? const Color(0xFF1F9D4D)
                              : colors.secondaryLabel,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Задачи и фокус'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.search,
                    title: 'Поиск',
                    subtitle: 'Задачи, операции и цели',
                    onTap: () => _push(context, const UnifiedSearchScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.tray,
                    title: 'Инбокс',
                    subtitle: 'Быстрый сбор задач',
                    onTap: () => _push(context, const InboxScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.square_grid_2x2,
                    title: 'Канбан-доска',
                    subtitle: 'Задачи по статусам',
                    onTap: () => _push(context, const TasksScreen()),
                  ),
                  if (advanced) ...[
                    _Tile(
                      icon: CupertinoIcons.doc_text,
                      title: 'Обзор недели',
                      subtitle: 'Ревью задач и фокуса',
                      onTap: () => _push(context, const ReviewScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.clock,
                      title: 'История сессий',
                      subtitle: 'Что было сделано',
                      onTap: () => _push(context, const HistoryScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.chart_bar,
                      title: 'Статистика фокуса',
                      subtitle: 'Минуты, серии, теги',
                      onTap: () => _push(context, const StatsScreen()),
                    ),
                  ],
                  _Tile(
                    icon: CupertinoIcons.folder,
                    title: 'Управление',
                    subtitle: 'Проекты, теги, привычки',
                    onTap: () => _push(context, const ManagementScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.gear,
                    title: 'Настройки фокуса',
                    subtitle: 'Таймер и напоминания',
                    onTap: () => _push(context, const focus_settings.SettingsScreen()),
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Финансы'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.briefcase,
                    title: 'Бюджет задач',
                    subtitle: 'Связь денег и задач',
                    onTap: () => _push(context, const FinancialTasksScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.calendar,
                    title: 'Финансовый календарь',
                    subtitle: 'Платежи + дедлайны',
                    onTap: () => _push(context, const FinanceCalendarScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.flag,
                    title: 'Общие цели',
                    subtitle: 'Деньги + задачи',
                    onTap: () => _push(context, const UnifiedGoalsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.compass,
                    title: 'Финансовые цели',
                    subtitle: 'Накопления',
                    onTap: () => _push(context, const GoalsScreen()),
                  ),
                  if (advanced) ...[
                    _Tile(
                      icon: CupertinoIcons.arrow_2_circlepath,
                      title: 'Регулярные платежи',
                      subtitle: 'Подписки и обязательные',
                      onTap: () => _push(context, const RecurringScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.tag,
                      title: 'Категории',
                      subtitle: 'Настройка расходов и доходов',
                      onTap: () => _push(context, const CategoriesScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.person_2,
                      title: 'Участники',
                      subtitle: 'Семейный бюджет',
                      onTap: () => _push(context, const MembersScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.creditcard,
                      title: 'Кредиты',
                      subtitle: 'Графики платежей',
                      onTap: () => _push(context, const LoansScreen()),
                    ),
                    _Tile(
                      icon: CupertinoIcons.person_crop_circle_badge_minus,
                      title: 'Долги',
                      subtitle: 'Кому я должен и кто мне',
                      onTap: () => _push(context, const DebtsScreen()),
                      last: true,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Приложение'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _Tile(
                    icon: CupertinoIcons.gear,
                    title: 'Настройки',
                    subtitle: 'Тема, блокировка, бэкап, синхронизация',
                    onTap: () =>
                        _push(context, const app_settings.SettingsScreen()),
                  ),
                  _Tile(
                    icon: CupertinoIcons.checkmark_seal,
                    title: license.isPremium ? 'Лицензия' : 'Premium',
                    subtitle: _licenseSubtitle(license),
                    onTap: () => _push(
                      context,
                      license.isPremium
                          ? LicenseScreen(service: license)
                          : PaywallScreen(service: license),
                    ),
                  ),
                  _Tile(
                    icon: CupertinoIcons.info_circle,
                    title: 'О MeAxis',
                    subtitle: 'Версия 0.2.0 · local-first',
                    onTap: () => _showAbout(context),
                    last: false,
                  ),
                  _Tile(
                    icon: CupertinoIcons.doc_text,
                    title: 'Документы',
                    subtitle: 'Политика и соглашение',
                    onTap: () =>
                        _push(context, const LegalScreen()),
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Данные хранятся на устройстве. Резервная копия и синхронизация '
              'настраиваются в разделе «Настройки».',
              style: TextStyle(fontSize: 12, color: colors.tertiaryLabel),
            ),
          ],
        ),
      ),
    );
  }

  String _licenseSubtitle(LicenseService license) => switch (license.state) {
        LicenseState.premium => 'Premium активен',
        LicenseState.premiumExpired => 'Срок действия истёк',
        LicenseState.demoExpired => 'Требуется активация',
        LicenseState.demo =>
          'Пробный период · осталось ${license.demoDaysLeft} дн.',
      };

  void _showAbout(BuildContext context) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('MeAxis'),
        content: const Text(
          'Единое приложение для задач, времени и денег.\n\n'
          'Локальные данные, без рекламы. Демо-период — 30 дней, '
          'дальше — Premium по лицензии.',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            pressedOpacity: 0.65,
            onPressed: onTap,
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11.5, color: colors.secondaryLabel),
                      ),
                    ],
                  ),
                ),
                Icon(CupertinoIcons.chevron_forward, size: 15, color: colors.tertiaryLabel),
              ],
            ),
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 44),
            child: Container(height: 0.5, color: colors.separator),
          ),
      ],
    );
  }
}
