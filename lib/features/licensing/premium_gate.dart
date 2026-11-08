import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/ui.dart';
import '../../app/theme/app_theme.dart';
import '../../core/licensing/license_service.dart';
import '../../l10n/app_localizations.dart';
import 'license_screen.dart';
import 'paywall_screen.dart';

class PremiumGate extends StatelessWidget {
  const PremiumGate({
    super.key,
    required this.child,
    this.title,
    this.message,
  });

  final Widget child;
  final String? title;
  final String? message;

  static bool allows(BuildContext context) {
    final service = context.read<LicenseService>();
    return service.isPremium || service.state == LicenseState.demo;
  }

  static void push(BuildContext context, WidgetBuilder builder) {
    final service = context.read<LicenseService>();
    if (service.isPremium || service.state == LicenseState.demo) {
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(CupertinoPageRoute(builder: builder));
      return;
    }
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(CupertinoPageRoute(builder: (_) => LicenseScreen(service: service)));
  }

  static Future<void> pushPaywall(
    BuildContext context, {
    String? reason,
  }) {
    final service = context.read<LicenseService>();
    return Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute<void>(
        builder: (_) => PaywallScreen(service: service, reason: reason),
      ),
    );
  }

  static void pushForPremium(
    BuildContext context,
    Widget screen,
  ) {
    final service = context.read<LicenseService>();
    if (service.isPremium || service.state == LicenseState.demo) {
      Navigator.of(context, rootNavigator: true)
          .push(CupertinoPageRoute<void>(builder: (_) => screen));
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute<void>(
        builder: (_) => PaywallScreen(service: service),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations? l10n;
    try {
      l10n = AppLocalizations.of(context);
    } catch (_) {
      l10n = null;
    }
    final colors = context.colors;
    final service = context.watch<LicenseService>();

    if (service.isPremium || service.state == LicenseState.demo) {
      return child;
    }

    return AppCard(
      color: colors.cardElevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.lock_fill,
                size: 16,
                color: colors.secondaryLabel,
              ),
              const SizedBox(width: 8),
              Text(
                title ?? l10n?.premiumGateTitle ?? 'Возможность Premium',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            service.state == LicenseState.premiumExpired
                ? (l10n?.premiumExpiredMessage ?? 'Срок лицензии истёк. Продлите Premium, чтобы продолжить.')
                : (message ?? l10n?.premiumGateDesc ?? 'Профессиональные функции доступны в Premium. Во время пробного периода всё работает без ограничений.'),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: l10n?.premiumOpenLicense ?? 'Открыть лицензию',
            icon: CupertinoIcons.checkmark_seal,
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              CupertinoPageRoute(
                builder: (_) => LicenseScreen(service: service),
              ),
            ),
          ),
        ],
      ),
    );
  }
}