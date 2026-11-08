import 'package:flutter/cupertino.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/licensing/license_service.dart';
import '../focus/history/history_screen.dart';
import '../focus/management/management_screen.dart';
import '../focus/today/missed_reminders_screen.dart';
import '../focus/today/today_screen.dart';
import '../../state/lists_store.dart';
import '../../state/requests_store.dart';
import '../lists/lists_screen.dart';
import '../licensing/legal_screen.dart';
import '../requests/requests_screen.dart';
import '../templates/templates_screen.dart';
import '../recurring/recurring_screen.dart';
import '../licensing/license_screen.dart';
import '../licensing/paywall_screen.dart';
import '../licensing/premium_gate.dart';
import '../reports/month_closing_screen.dart';
import '../settings/settings_screen.dart' as app_settings;
import 'unified_search_screen.dart';

class SettingsHomeScreen extends StatelessWidget {
  const SettingsHomeScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(CupertinoPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final license = context.watch<LicenseService>();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Настройки'),
        backgroundColor: colors.bar,
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            _ProfileCard(
              license: license,
              onTap: () => PremiumGate.pushForPremium(
                context,
                license.isPremium
                    ? LicenseScreen(service: license)
                    : PaywallScreen(service: license),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSection(
              title: 'Работа',
              children: [
                AppListTile(
                  icon: CupertinoIcons.search,
                  title: 'Поиск',
                  subtitle: 'Задачи, операции и цели',
                  onTap: () => _push(context, const UnifiedSearchScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.play_circle,
                  title: 'Фокус-таймер',
                  subtitle: 'Таймер и задачи на сегодня',
                  onTap: () => _push(context, const TodayScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.bell,
                  title: 'Пропущенные напоминания',
                  subtitle: 'Перенести или отклонить',
                  onTap: () => _push(context, const MissedRemindersScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.clock,
                  title: 'История',
                  subtitle: 'Сессии по дням',
                  onTap: () => _push(context, const HistoryScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.list_bullet,
                  title: 'Списки',
                  subtitle: 'Продукты, сборы, «хочу купить»',
                  info: context.watch<ListsStore>().activeCount == 0
                      ? null
                      : '${context.watch<ListsStore>().activeCount}',
                  onTap: () => _push(context, const ListsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.square_stack_3d_up,
                  title: 'Шаблоны',
                  subtitle: 'Готовые наборы дел, привычек и бюджетов',
                  onTap: () => _push(context, const TemplatesScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.folder,
                  title: 'Управление',
                  subtitle: 'Проекты, теги, привычки',
                  onTap: () => _push(context, const ManagementScreen()),
                ),
              ],
            ),
            AppSection(
              title: 'Финансы',
              children: [
                AppListTile(
                  icon: CupertinoIcons.hand_raised,
                  title: 'Запросы',
                  subtitle: '«Можно купить?» — одобрение трат',
                  info: context.watch<RequestsStore>().pendingCount == 0
                      ? null
                      : '${context.watch<RequestsStore>().pendingCount}',
                  onTap: () => _push(
                    context,
                    const RequestsScreen(),
                  ),
                ),
                AppListTile(
                  icon: CupertinoIcons.calendar_badge_minus,
                  title: 'Итоги месяца',
                  subtitle: 'Закрытие месяца и рекомендации',
                  onTap: () => _push(context, const MonthClosingScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.repeat,
                  title: 'Регулярные платежи',
                  subtitle: 'Подписки, автоплатежи и регулярные доходы',
                  onTap: () => _push(context, const RecurringScreen()),
                ),
              ],
            ),
            AppSection(
              title: 'Приложение',
              footer:
                  'Данные хранятся на устройстве. Резервная копия и '
                  'синхронизация настраиваются в разделе «Настройки».',
              children: [
                AppListTile(
                  icon: CupertinoIcons.gear,
                  title: 'Настройки',
                  subtitle: 'Тема, блокировка, бэкап, синхронизация',
                  onTap: () =>
                      _push(context, const app_settings.SettingsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.checkmark_seal,
                  title: license.isPremium ? 'Лицензия' : 'Premium',
                  subtitle: _licenseSubtitle(license),
                  trailing: license.isPremium
                      ? Pill('активен', color: colors.green)
                      : null,
                  onTap: () => _push(
                    context,
                    license.isPremium
                        ? LicenseScreen(service: license)
                        : PaywallScreen(service: license),
                  ),
                ),
                AppListTile(
                  icon: CupertinoIcons.info_circle,
                  title: 'О MeAxis',
                  subtitle: _versionSubtitle(context),
                  onTap: () => _showAbout(context),
                ),
                AppListTile(
                  icon: CupertinoIcons.doc_text,
                  title: 'Документы',
                  subtitle: 'Политика и соглашение',
                  onTap: () => _push(context, const LegalScreen()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _versionSubtitle(BuildContext context) {
    final version = context.watch<PackageInfo?>();
    if (version == null) return 'Local-first · данные на устройстве';
    return 'Версия ${version.version} (${version.buildNumber}) · local-first';
  }

  String _licenseSubtitle(LicenseService license) => switch (license.state) {
    LicenseState.premium => 'Premium активен',
    LicenseState.premiumExpired => 'Срок действия истёк',
    LicenseState.demoExpired => 'Требуется активация',
    LicenseState.demo => 'Пробный период · осталось ${license.demoDaysLeft} дн.',
  };

  void _showAbout(BuildContext context) {
    final info = context.read<PackageInfo?>();
    final version = info == null
        ? ''
        : '\n\nВерсия ${info.version} (${info.buildNumber})';
    showAppAlert(
      context,
      title: 'MeAxis',
      message:
          'Единое приложение для задач, времени и денег.\n\n'
          'Локальные данные, без рекламы. Демо-период — 30 дней, '
          'дальше — Premium по лицензии.$version',
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.license, required this.onTap});

  final LicenseService license;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final premium = license.isPremium;

    return AppCard(
      onTap: onTap,
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control + 2),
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
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MeAxis',
                  style: TextStyle(
                    fontSize: AppText.headline,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Задачи, время и деньги в одном месте',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Pill(
            premium
                ? 'Premium'
                : license.state == LicenseState.demo
                ? 'Демо · ${license.demoDaysLeft} дн.'
                : 'Активировать',
            color: premium ? colors.green : colors.accent,
            icon: premium
                ? CupertinoIcons.checkmark_seal_fill
                : CupertinoIcons.bolt_fill,
          ),
        ],
      ),
    );
  }
}
