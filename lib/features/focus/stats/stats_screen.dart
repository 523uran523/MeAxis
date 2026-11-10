import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/licensing/license_service.dart';
import '../../../core/licensing/plan_limits.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/focus_session.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import '../../licensing/premium_gate.dart';
import '../../../l10n/app_localizations.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();
    final now = DateTime.now();
    final today = store.minutesForDay(now);
    final weekMinutes = List.generate(
      7,
      (i) => store.minutesForDay(now.subtract(Duration(days: i))),
    ).fold<int>(0, (sum, value) => sum + value);
    final weekGoal = store.goalFor('week');
    final weekProgress = weekGoal > 0
        ? (weekMinutes / weekGoal).clamp(0.0, 1.0)
        : 0.0;
    final streak = store.streakDays();
    final tags = store.topTags().entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxTag = tags.isEmpty ? 1 : tags.first.value;
    final completed = store.sessions.where((s) => s.completed).length;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.stTitle),
        backgroundColor: colors.bar,
        border: null,
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: StatTile(
                        label: AppLocalizations.of(context)!.stToday,
                        value: formatMinutes(context, today),
                        icon: CupertinoIcons.timer,
                        tint: colors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatTile(
                        label: AppLocalizations.of(context)!.stWeek,
                        value: formatMinutes(context, weekMinutes),
                        icon: CupertinoIcons.calendar,
                        tint: colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: StatTile(
                        label: AppLocalizations.of(context)!.stStreak,
                        value: '$streak',
                        unit: daysWord(context, streak),
                        icon: CupertinoIcons.flame_fill,
                        tint: colors.orange,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatTile(
                        label: AppLocalizations.of(context)!.stSessions,
                        value: '${store.sessions.length}',
                        unit: AppLocalizations.of(context)!.stCompleted(completed),
                        icon: CupertinoIcons.checkmark_circle,
                        tint: colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                AppSection(
                  title: AppLocalizations.of(context)!.stWeekGoal,
                  footer: weekGoal == 0
                      ? AppLocalizations.of(context)!.stWeekGoalDesc
                      : null,
                  children: [
                    AppListTile(
                      title: AppLocalizations.of(context)!.stWorked,
                      icon: CupertinoIcons.hourglass,
                      iconColor: colors.accent,
                      info:
                          '${formatMinutes(context, weekMinutes)} / '
                          '${formatMinutes(context, weekGoal)}',
                      showChevron: false,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProgressBar(
                            value: weekProgress,
                            height: 6,
                            color: weekProgress >= 1
                                ? colors.green
                                : colors.accent,
                            semanticLabel: AppLocalizations.of(context)!.stProgressSemantic,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  weekGoal == 0
                                      ? AppLocalizations.of(context)!.stGoalNotSet
                                      : AppLocalizations.of(context)!.stPercentOfGoal((weekProgress * 100).round()),
                                  style: TextStyle(
                                    fontSize: AppText.caption,
                                    color: colors.secondaryLabel,
                                  ),
                                ),
                              ),
                              Text(
                                AppLocalizations.of(context)!.stSessionCount(store.sessions.length),
                                style: TextStyle(
                                  fontSize: AppText.caption,
                                  color: colors.tertiaryLabel,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (tags.isNotEmpty) ...[
                   SectionLabel(AppLocalizations.of(context)!.stTopTags),
                  AppCard(
                    margin: const EdgeInsets.only(bottom: AppSpacing.xl),
                    child: Column(
                      children: [
                        for (var i = 0; i < tags.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          _TagRow(
                            name: tags[i].key,
                            minutes: tags[i].value,
                            ratio: tags[i].value / maxTag,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                 SectionLabel(AppLocalizations.of(context)!.stSessionHistory),
                _History(store: store),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.name,
    required this.minutes,
    required this.ratio,
  });

  final String name;
  final int minutes;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$name, ${formatMinutes(context, minutes)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w500,
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatMinutes(context, minutes),
                style: TextStyle(
                  fontSize: AppText.footnote,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ProgressBar(value: ratio, height: 4),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.store});

  final FocusStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sessions = Limits.historyWindow(
      context,
      store.sessions,
      (session) => session.startedAt,
    );
    final licensed = context.watch<LicenseService>().isPremium;
    final hidden = store.sessions.length - sessions.length;

    if (sessions.isEmpty) {
      return EmptyState(
        title: AppLocalizations.of(context)!.stNoSessions,
        message:
            AppLocalizations.of(context)!.stNoSessionsDesc,
        art: Icon(CupertinoIcons.timer, size: 44, color: colors.tertiaryLabel),
      );
    }

    final groups = <DateTime, List<FocusSession>>{};
    for (final session in sessions) {
      final day = DateTime(
        session.startedAt.year,
        session.startedAt.month,
        session.startedAt.day,
      );
      groups.putIfAbsent(day, () => []).add(session);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hidden > 0 && !licensed)
          _HistoryLimitBanner(hidden: hidden)
        else
          const SizedBox.shrink(),
        for (final day in days)
          AppSection(
            title: formatDay(day),
            trailing: Text(
              formatMinutes(
                context,
                groups[day]!.fold<int>(
                  0,
                  (sum, session) => sum + session.durationMinutes,
                ),
              ),
              style: TextStyle(
                fontSize: AppText.footnote,
                fontWeight: FontWeight.w600,
                color: colors.secondaryLabel,
              ),
            ),
            children: [
              for (final session
                  in (groups[day]!
                    ..sort((a, b) => b.startedAt.compareTo(a.startedAt))))
                _SessionTile(session: session, store: store),
            ],
          ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.store});

  final FocusSession session;
  final FocusStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = session.taskId == null
        ? null
        : store.taskById(session.taskId!);
    final details = <String>[
      DateFormat('HH:mm').format(session.startedAt),
      if (session.tag != null && session.tag!.isNotEmpty) session.tag!,
      if (task != null) task.title,
    ];

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        child: const Icon(CupertinoIcons.delete, color: Color(0xFFFFFFFF)),
      ),
      onDismissed: (_) => store.deleteSession(session.id),
      child: AppListTile(
        title: session.title?.trim().isNotEmpty == true
            ? session.title!.trim()
            : AppLocalizations.of(context)!.stFocus,
        subtitle: details.join(' · '),
        icon: CupertinoIcons.timer,
        iconColor: session.completed ? colors.accent : colors.orange,
        showChevron: false,
        info: formatMinutes(context, session.durationMinutes),
      ),
    );
  }
}

class _HistoryLimitBanner extends StatelessWidget {
  const _HistoryLimitBanner({required this.hidden});

  final int hidden;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.xl),
      onTap: () => PremiumGate.pushPaywall(
        context,
        reason: PlanLimits.historyLimitMessage,
      ),
      child: Row(
        children: [
          IconBadge(icon: CupertinoIcons.lock, color: colors.orange),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.stHiddenSessions(hidden, pluralRu(hidden, ['сессия', 'сессии', 'сессий'])),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w500,
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  AppLocalizations.of(context)!.stPremiumHistory,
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
          Icon(
            CupertinoIcons.chevron_forward,
            size: 14,
            color: colors.tertiaryLabel,
          ),
        ],
      ),
    );
  }
}
