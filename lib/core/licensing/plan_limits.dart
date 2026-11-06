import '../licensing/license_service.dart';

/// Hard limits for the free tier.
///
/// During the 30-day demo and with an active Premium license every limit is
/// lifted, so the app is fully usable before the first payment.
class PlanLimits {
  const PlanLimits._();

  static const int freeActiveTasks = 20;
  static const int freeProjects = 1;
  static const int freeHabits = 1;
  static const int freeAccounts = 2;
  static const int freeRecurring = 5;
  static const int freeDebts = 3;
  static const int freeGoals = 1;
  static const int freeReminders = 5;
  static const int freeLists = 10;
  static const int freeRequests = 20;
  static const int freeHistoryDays = 30;

  /// True when quotas are enforced (free tier after the demo ended).
  static bool enforced(LicenseService license) =>
      !license.isPremium && license.state != LicenseState.demo;

  /// True when the user may add one more item of a kind.
  static bool canAdd(
    LicenseService license, {
    required int current,
    required int freeLimit,
  }) {
    if (!enforced(license)) return true;
    return current < freeLimit;
  }

  static String limitLabel(int limit) =>
      limit >= 1000 ? 'без лимита' : 'до $limit';

  /// Human readable reason shown on the paywall.
  static String limitMessage(String what, int limit) =>
      'На бесплатном тарифе $what — ${limitLabel(limit)}. '
      'Premium снимает это ограничение.';

  /// Message for the history window limit.
  static String get historyLimitMessage =>
      'На бесплатном тарифе видна только история за $freeHistoryDays дней. '
      'Premium снимает это ограничение.';

  /// How many days of history the free tier shows.
  static DateTime? historyCutoff(LicenseService license, DateTime now) {
    if (!enforced(license)) return null;
    return now.subtract(const Duration(days: freeHistoryDays));
  }
}
