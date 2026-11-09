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
import '../../l10n/app_localizations.dart';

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
        middle:  Text(AppLocalizations.of(context)!.shTitle),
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
              title: AppLocalizations.of(context)!.shWork,
              children: [
                AppListTile(
                  icon: CupertinoIcons.search,
                  title: AppLocalizations.of(context)!.shSearch,
                  subtitle: AppLocalizations.of(context)!.shSearchDesc,
                  onTap: () => _push(context, const UnifiedSearchScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.play_circle,
                  title: AppLocalizations.of(context)!.shFocusTimer,
                  subtitle: AppLocalizations.of(context)!.shFocusTimerDesc,
                  onTap: () => _push(context, const TodayScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.bell,
                  title: AppLocalizations.of(context)!.shMissedReminders,
                  subtitle: AppLocalizations.of(context)!.shMissedRemindersDesc,
                  onTap: () => _push(context, const MissedRemindersScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.clock,
                  title: AppLocalizations.of(context)!.shHistory,
                  subtitle: AppLocalizations.of(context)!.shHistoryDesc,
                  onTap: () => _push(context, HistoryScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.list_bullet,
                  title: AppLocalizations.of(context)!.shLists,
                  subtitle: AppLocalizations.of(context)!.shListsDesc,
                  info: context.watch<ListsStore>().activeCount == 0
                      ? null
                      : '${context.watch<ListsStore>().activeCount}',
                  onTap: () => _push(context, const ListsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.square_stack_3d_up,
                  title: AppLocalizations.of(context)!.shTemplates,
                  subtitle: AppLocalizations.of(context)!.shTemplatesDesc,
                  onTap: () => _push(context, const TemplatesScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.folder,
                  title: AppLocalizations.of(context)!.shManagement,
                  subtitle: AppLocalizations.of(context)!.shManagementDesc,
                  onTap: () => _push(context, const ManagementScreen()),
                ),
              ],
            ),
            AppSection(
              title: AppLocalizations.of(context)!.shFinance,
              children: [
                AppListTile(
                  icon: CupertinoIcons.hand_raised,
                  title: AppLocalizations.of(context)!.shRequests,
                  subtitle: AppLocalizations.of(context)!.shRequestsDesc,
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
                  title: AppLocalizations.of(context)!.shMonthlySummary,
                  subtitle: AppLocalizations.of(context)!.shMonthlySummaryDesc,
                  onTap: () => _push(context, const MonthClosingScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.repeat,
                  title: AppLocalizations.of(context)!.shRecurring,
                  subtitle: AppLocalizations.of(context)!.shRecurringDesc,
                  onTap: () => _push(context, RecurringScreen()),
                ),
              ],
            ),
            AppSection(
              title: AppLocalizations.of(context)!.shApp,
              footer:
                  'Данные хранятся на устройстве. Резервная копия и '
                  'синхронизация настраиваются в разделе «Настройки».',
              children: [
                AppListTile(
                  icon: CupertinoIcons.gear,
                  title: AppLocalizations.of(context)!.shTitle,
                  subtitle: AppLocalizations.of(context)!.shSettingsDesc,
                  onTap: () =>
                      _push(context, const app_settings.SettingsScreen()),
                ),
                AppListTile(
                  icon: CupertinoIcons.checkmark_seal,
                  title: license.isPremium ? AppLocalizations.of(context)!.shLicense : 'Premium',
                  subtitle: _licenseSubtitle(context, license),
                  trailing: license.isPremium
                      ? Pill(AppLocalizations.of(context)!.shLicenseActive, color: colors.green)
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
                  title: AppLocalizations.of(context)!.shAbout,
                  subtitle: _versionSubtitle(context),
                  onTap: () => _showAbout(context),
                ),
                AppListTile(
                  icon: CupertinoIcons.doc_text,
                  title: AppLocalizations.of(context)!.shDocs,
                  subtitle: AppLocalizations.of(context)!.shPrivacyPolicy,
                  onTap: () => _push(context, LegalScreen()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _versionSubtitle(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final version = context.watch<PackageInfo?>();
    if (version == null) return l10n.shLocalFirst;
    return l10n.shVersion(version.buildNumber, version.version);
  }

  String _licenseSubtitle(BuildContext context, LicenseService license) {
    final l10n = AppLocalizations.of(context)!;
    switch (license.state) {
      case LicenseState.premium:
        return l10n.shPremiumActive;
      case LicenseState.premiumExpired:
        return l10n.shExpired;
      case LicenseState.demoExpired:
        return l10n.shActivationRequired;
      case LicenseState.demo:
        return l10n.shTrialLeft(license.demoDaysLeft);
    }
  }

  void _showAbout(BuildContext context) {
    final info = context.read<PackageInfo?>();
    final l10n = AppLocalizations.of(context)!;
    final version = info == null
        ? ''
        : '\n\n${l10n.shVersion(info.buildNumber, info.version)}';
    showAppAlert(
      context,
      title: 'MeAxis',
      message: '${l10n.shAboutBody}$version',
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
                  AppLocalizations.of(context)!.shTagline,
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
                ? AppLocalizations.of(context)!.shDemo(license.demoDaysLeft)
                : AppLocalizations.of(context)!.shActivate,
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
