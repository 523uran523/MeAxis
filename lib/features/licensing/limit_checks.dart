import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../core/licensing/license_service.dart';
import '../../core/licensing/plan_limits.dart';
import '../../data/models/task.dart';
import '../../l10n/app_localizations.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/lists_store.dart';
import '../../state/requests_store.dart';
import 'limit_guard.dart';

/// Quota checks for the free tier, wired to the live stores.
///
/// Every method returns `true` when the caller may proceed. When the quota is
/// reached it shows the paywall prompt and returns `false`.
class Limits {
  const Limits._();

  static int activeTasks(FocusStore focus) => focus.tasks
      .where((t) => !t.isDeleted && t.status != TaskStatus.done)
      .length;

  static Future<bool> task(BuildContext context) {
    final focus = context.read<FocusStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitActiveTasks,
      current: activeTasks(focus),
      limit: PlanLimits.freeActiveTasks,
    );
  }

  static Future<bool> project(BuildContext context) {
    final focus = context.read<FocusStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitProjects,
      current: focus.projects.length,
      limit: PlanLimits.freeProjects,
    );
  }

  static Future<bool> habit(BuildContext context) {
    final focus = context.read<FocusStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitHabits,
      current: focus.habits.length,
      limit: PlanLimits.freeHabits,
    );
  }

  static Future<bool> reminder(BuildContext context) {
    final focus = context.read<FocusStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitReminders,
      current: focus.taskReminders.length,
      limit: PlanLimits.freeReminders,
    );
  }

  static Future<bool> list(BuildContext context) {
    final store = context.read<ListsStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitLists,
      current: store.lists.length,
      limit: PlanLimits.freeLists,
    );
  }

  static Future<bool> request(BuildContext context) {
    final store = context.read<RequestsStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitRequests,
      current: store.all.length,
      limit: PlanLimits.freeRequests,
    );
  }

  static Future<bool> account(BuildContext context) {
    final finance = context.read<FinanceStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitAccounts,
      current: finance.activeAccounts.length,
      limit: PlanLimits.freeAccounts,
    );
  }

  static Future<bool> recurring(BuildContext context) {
    final finance = context.read<FinanceStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitRecurring,
      current: finance.recurringPayments.length,
      limit: PlanLimits.freeRecurring,
    );
  }

  static Future<bool> debt(BuildContext context) {
    final finance = context.read<FinanceStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitDebts,
      current: finance.debts.length,
      limit: PlanLimits.freeDebts,
    );
  }

  static Future<bool> goal(BuildContext context) {
    final finance = context.read<FinanceStore>();
    return LimitGuard.check(
      context,
      what: AppLocalizations.of(context)!.limitGoals,
      current: finance.goals.where((g) => !g.isDone).length,
      limit: PlanLimits.freeGoals,
    );
  }

  /// Trims sessions to the free history window.
  static List<T> historyWindow<T>(
    BuildContext context,
    List<T> items,
    DateTime Function(T) at,
  ) {
    final license = context.read<LicenseService>();
    final cutoff = PlanLimits.historyCutoff(license, DateTime.now());
    if (cutoff == null) return items;
    return items.where((item) => !at(item).isBefore(cutoff)).toList();
  }

  /// Lower bound of the visible history, `null` when everything is visible.
  static DateTime? historyCutoff(BuildContext context) {
    final license = context.read<LicenseService>();
    return PlanLimits.historyCutoff(license, DateTime.now());
  }
}
