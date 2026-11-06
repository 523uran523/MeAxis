import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/ui.dart';
import '../../app/theme/app_theme.dart';
import '../../core/licensing/license_service.dart';
import 'license_screen.dart';
import 'paywall_screen.dart';

/// Guard for features that require an active Premium license.
///
/// While the 30-day demo runs everything is unlocked; after the gate the user
/// sees the licensing screen.
class PremiumGate extends StatelessWidget {
  const PremiumGate({
    super.key,
    required this.child,
    this.title = 'Возможность Premium',
    this.message =
        'Профессиональные функции доступны в Premium. Во время пробного '
        'периода всё работает без ограничений.',
  });

  final Widget child;
  final String title;
  final String message;

  /// Whether the current license lets premium features open.
  static bool allows(BuildContext context) {
    final service = context.read<LicenseService>();
    return service.isPremium || service.state == LicenseState.demo;
  }

  /// Opens [builder] for Premium/demo users, otherwise the licensing screen.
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

  /// Opens the paywall, optionally explaining what limit was hit.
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

  /// Opens premium screen for licensed users, or paywall for free-tier.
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
                title,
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
                ? 'Срок лицензии истёк. Продлите Premium, чтобы продолжить.'
                : message,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Открыть лицензию',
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
