import 'package:flutter/cupertino.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/licensing/license_service.dart';
import 'license_screen.dart';
import '../../l10n/app_localizations.dart';

/// Upgrade screen: explains the free tier, Premium and activates a key.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, required this.service, this.reason});
  static const String purchaseUrl = 'https://meaxis.app/buy';

  final LicenseService service;

  /// Optional context: what exactly the user hit ("Задачи", "Счета"…).
  final String? reason;

  static List<(String, String)> _free(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      (l10n.pwTasks, l10n.pwTasksFree),
      (l10n.pwFocus, l10n.pwFocusFree),
      (l10n.pwFinance, l10n.pwFinanceFree),
      (l10n.pwPayments, l10n.pwPaymentsFree),
      (l10n.pwGoals, l10n.pwGoalsFree),
      (l10n.pwReminders, l10n.pwRemindersFree),
      (l10n.pwHistory, l10n.pwHistoryFree),
    ];
  }

  static List<String> _premium(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      l10n.pwPremiumTasks,
      l10n.pwPremiumKanban,
      l10n.pwPremiumTimer,
      l10n.pwPremiumFinance,
      l10n.pwPremiumHistory,
      l10n.pwPremiumSync,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPremium = service.isPremium;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Premium')),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2F6BFF), Color(0xFF7A5CFF)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MeAxis Premium',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isPremium
                        ? AppLocalizations.of(context)!.pwLicenseActive
                        : AppLocalizations.of(context)!.pwRemoveLimits,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xE6FFFFFF),
                    ),
                  ),
                  if (reason != null && !isPremium) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        reason!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
             SectionLabel(AppLocalizations.of(context)!.pwWhatIncluded),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in _premium(context))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 16,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                                color: colors.label,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
             SectionLabel(AppLocalizations.of(context)!.pwFreeForever),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in _free(context))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              entry.$1,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.label,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context)!.pwExportAlways,
                    style: TextStyle(fontSize: 12, color: colors.tertiaryLabel),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (!isPremium) ...[
              Center(
                child: Text(
                  '3 900 ₽ · \$39',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: colors.label,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(
                  AppLocalizations.of(context)!.pwOneTime,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: AppLocalizations.of(context)!.pwBuyOnSite,
                icon: CupertinoIcons.cart,
                onPressed: () => launchUrl(
                  Uri.parse(PaywallScreen.purchaseUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: AppLocalizations.of(context)!.pwHaveKey,
                icon: CupertinoIcons.lock_open,
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => LicenseScreen(service: service),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _PriceHint(service: service),
            ] else ...[
              SecondaryButton(
                label: AppLocalizations.of(context)!.pwManageLicense,
                icon: CupertinoIcons.checkmark_seal,
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => LicenseScreen(service: service),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceHint extends StatelessWidget {
  const _PriceHint({required this.service});

  final LicenseService service;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = service.state;
    final text = switch (state) {
      LicenseState.demo =>
        AppLocalizations.of(context)!.pwTrialLeft(service.demoDaysLeft),
      LicenseState.demoExpired =>
        AppLocalizations.of(context)!.pwTrialEnded,
      LicenseState.premiumExpired =>
        AppLocalizations.of(context)!.pwLicenseExpired,
      LicenseState.premium =>
        AppLocalizations.of(context)!.pwLicenseActiveShort,
    };
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12.5,
        height: 1.4,
        color: colors.secondaryLabel,
      ),
    );
  }
}
