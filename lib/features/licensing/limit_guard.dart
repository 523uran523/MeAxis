import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/ui.dart';
import '../../core/licensing/license_service.dart';
import '../../core/licensing/plan_limits.dart';
import 'paywall_screen.dart';

/// Blocks an add-action when the free tier quota is reached.
///
/// Returns `true` when the caller may continue creating the item.
class LimitGuard {
  const LimitGuard._();

  static Future<bool> check(
    BuildContext context, {
    required String what,
    required int current,
    required int limit,
  }) async {
    final license = context.read<LicenseService>();
    if (PlanLimits.canAdd(license, current: current, freeLimit: limit)) {
      return true;
    }

    final upgrade = await showAppConfirm(
      context,
      title: 'Лимит бесплатного тарифа',
      message: PlanLimits.limitMessage(what, limit),
      confirmLabel: 'Открыть Premium',
      cancelLabel: 'Позже',
    );
    if (upgrade && context.mounted) {
      await Navigator.of(context, rootNavigator: true).push(
        CupertinoPageRoute(
          builder: (_) =>
              PaywallScreen(service: license, reason: PlanLimits.limitMessage(what, limit)),
        ),
      );
    }
    return false;
  }
}
