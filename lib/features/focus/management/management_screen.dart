import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../core/calculators/habit_quant_calculator.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/habit.dart';
import '../../../data/models/project.dart';
import '../../../data/models/tag.dart';
import '../../../state/focus_store.dart';
import '../../licensing/limit_checks.dart';
import '../habits/habit_form_sheet.dart';
import '../../../../l10n/app_localizations.dart';

const _tabs = <String>['projects', 'tags', 'habits', 'trash'];

/// Weekday captions for the seven-day habit strip, Monday first.
List<String> _weekdays(BuildContext context) =>
    AppLocalizations.of(context)!.mgWeekdays.split(', ');

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key, this.initialTab = 'projects'});
  final String initialTab;

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  late String _tab;
  bool _showArchivedHabits = false;

  @override
  void initState() {
    super.initState();
    _tab = _tabs.contains(widget.initialTab) ? widget.initialTab : 'projects';
  }

  // --- shared editor ---

  /// Bottom sheet that edits a name and a palette colour in one place.
  ///
  /// Six copies of this sheet used to live in the file with their own palette,
  /// fixed height and bare [CupertinoTextField]; projects, tags and habits now
  /// share this single implementation.
  Future<({String name, String color})?> _showNameColorSheet({
    required String title,
    required String confirmLabel,
    required String hint,
    String initialName = '',
    String? initialColor,
  }) {
    final controller = TextEditingController(text: initialName);
    var selected = (initialColor ?? AppPalette.colors.first).toUpperCase();
    if (!AppPalette.colors.any((c) => c.toUpperCase() == selected)) {
      selected = AppPalette.colors.first;
    }

    return showCupertinoModalPopup<({String name, String color})>(
      context: context,
      builder: (sheetContext) {
        final colors = AppColors(CupertinoTheme.brightnessOf(sheetContext));

        void submit() {
          final name = controller.text.trim();
          if (name.isEmpty) return;
          Navigator.of(sheetContext).pop((name: name, color: selected));
        }

        return StatefulBuilder(
          builder: (stateContext, setSheetState) {
            final canSave = controller.text.trim().isNotEmpty;
            return Container(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              padding: EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: MediaQuery.viewInsetsOf(stateContext).bottom,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SheetHandle(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: Text(
                              AppLocalizations.of(context)!.mgCancel,
                              style: TextStyle(
                                fontSize: AppText.body,
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppText.headline,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: colors.label,
                              ),
                            ),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: canSave ? submit : null,
                            child: Text(
                              confirmLabel,
                              style: TextStyle(
                                fontSize: AppText.body,
                                fontWeight: FontWeight.w600,
                                color: canSave
                                    ? colors.accent
                                    : colors.tertiaryLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          bottom:
                              MediaQuery.paddingOf(stateContext).bottom +
                              AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              child: AppField(
                                controller: controller,
                                hint: hint,
                                autofocus: true,
                                background: colors.cardElevated,
                                textInputAction: TextInputAction.done,
                                onChanged: (_) => setSheetState(() {}),
                                onSubmitted: (_) => submit(),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                             SectionLabel(
                              AppLocalizations.of(context)!.mgColor,
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                0,
                                AppSpacing.lg,
                                AppSpacing.sm,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              child: Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  for (final hex in AppPalette.colors)
                                    _ColorSwatch(
                                      hex: hex,
                                      selected: hex.toUpperCase() == selected,
                                      onTap: () => setSheetState(
                                        () => selected = hex.toUpperCase(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(controller.dispose);
  }

  // --- projects ---

  Future<void> _addProject() async {
    final store = context.read<FocusStore>();
    final used = store.projects.map((p) => p.colorHex.toUpperCase()).toSet();
    final suggestion = AppPalette.colors.firstWhere(
      (color) => !used.contains(color.toUpperCase()),
      orElse: () =>
          AppPalette.colors[store.projects.length % AppPalette.colors.length],
    );

    final result = await _showNameColorSheet(
      title: AppLocalizations.of(context)!.mgNewProject,
      confirmLabel: AppLocalizations.of(context)!.mgCreateProject,
      hint: AppLocalizations.of(context)!.mgProjectHint,
      initialColor: suggestion,
    );
    if (result == null) return;
    if (!await Limits.project(context)) return;
    if (!mounted) return;
    await store.createProject(result.name, colorHex: result.color);
  }

  Future<void> _editProject(Project project) async {
    final store = context.read<FocusStore>();
    final result = await _showNameColorSheet(
      title: AppLocalizations.of(context)!.mgEditProject,
      confirmLabel: AppLocalizations.of(context)!.mgSaveProject,
      hint: AppLocalizations.of(context)!.mgProjectNameHint,
      initialName: project.name,
      initialColor: project.colorHex,
    );
    if (result == null) return;
    if (!mounted) return;
    await store.updateProject(
      project.id,
      name: result.name,
      colorHex: result.color,
    );
  }

  Future<void> _deleteProject(Project project) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mgDeleteProjectQ,
      message: AppLocalizations.of(context)!.mgDeleteProjectDesc(project.name),
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.mgDeleteProj,
    );
    if (!ok) return;
    await store.deleteProject(project.id);
  }

  Future<void> _archiveProject(Project project, bool archived) async {
    final store = context.read<FocusStore>();
    await store.archiveProject(project.id, archived);
  }

  Future<void> _mergeProject(Project source) async {
    final store = context.read<FocusStore>();
    final candidates = store.projects
        .where((p) => p.id != source.id && !p.archived)
        .toList();
    if (candidates.isEmpty) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.mgNoTargetProject,
        message:
            AppLocalizations.of(context)!.mgCreateOtherProject(source.name),
      );
      return;
    }

    final targetId = await showAppActionSheet<String>(
      context,
      title: AppLocalizations.of(context)!.mgMergeWith(source.name),
      options: [for (final project in candidates) project.id],
      labelOf: (id) => candidates.firstWhere((p) => p.id == id).name,
    );
    if (targetId == null) return;
    final target = candidates.firstWhere((p) => p.id == targetId);

    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mgMergeProjectsQ,
      message: AppLocalizations.of(context)!
          .mgMergeProjectsDesc(source.name, target.name),
      confirmLabel: AppLocalizations.of(context)!.mgMerge,
      destructive: true,
    );
    if (!ok) return;
    await store.mergeProjects(source.id, targetId);
  }

  Future<void> _showProjectActions(Project project) async {
    final actions = <String, Future<void> Function()>{
      AppLocalizations.of(context)!.mgActionEdit: () => _editProject(project),
      AppLocalizations.of(context)!.mgActionMerge: () => _mergeProject(project),
      if (project.archived)
        AppLocalizations.of(context)!.mgActionUnarchive: () => _archiveProject(project, false)
      else
        AppLocalizations.of(context)!.mgActionArchive: () => _archiveProject(project, true),
      AppLocalizations.of(context)!.mgDeleteProj: () => _deleteProject(project),
    };

    final choice = await showAppActionSheet<String>(
      context,
      title: project.name,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }

  // --- tags ---

  Future<void> _addTag() async {
    final store = context.read<FocusStore>();
    final result = await _showNameColorSheet(
      title: AppLocalizations.of(context)!.mgNewTag,
      confirmLabel: AppLocalizations.of(context)!.mgCreateProject,
      hint: AppLocalizations.of(context)!.mgTagHint,
    );
    if (result == null) return;
    if (!mounted) return;
    await store.createTag(result.name, colorHex: result.color);
  }

  Future<void> _editTag(Tag tag) async {
    final store = context.read<FocusStore>();
    final result = await _showNameColorSheet(
      title: AppLocalizations.of(context)!.mgEditTag,
      confirmLabel: AppLocalizations.of(context)!.mgSaveProject,
      hint: AppLocalizations.of(context)!.mgTagNameHint,
      initialName: tag.name,
      initialColor: tag.colorHex,
    );
    if (result == null) return;
    if (!mounted) return;
    await store.updateTag(tag.id, result.name, colorHex: result.color);
  }

  Future<void> _deleteTag(Tag tag) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mgDeleteTagQ,
      message: AppLocalizations.of(context)!.mgDeleteTagDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.mgDeleteProj,
    );
    if (!ok) return;
    await store.deleteTag(tag.id);
  }

  Future<void> _showTagActions(Tag tag) async {
    final actions = <String, Future<void> Function()>{
      AppLocalizations.of(context)!.mgActionEdit: () => _editTag(tag),
      AppLocalizations.of(context)!.mgDeleteProj: () => _deleteTag(tag),
    };

    final choice = await showAppActionSheet<String>(
      context,
      title: tag.name,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }

  // --- habits ---

  Future<void> _addHabit() async {
    final store = context.read<FocusStore>();
    final result = await showCupertinoModalPopup<HabitFormResult>(
      context: context,
      builder: (_) => const HabitFormSheet(),
    );
    if (result == null) return;
    if (!await Limits.habit(context)) return;
    if (!mounted) return;
    await store.createHabit(
      result.title,
      colorHex: result.colorHex,
      targetCount: result.targetCount,
      period: result.period,
      unit: result.unit,
      fixedWeekdays: result.fixedWeekdays,
      minPerWeek: result.minPerWeek,
    );
  }

  Future<void> _editHabit(Habit habit) async {
    final store = context.read<FocusStore>();
    final result = await showCupertinoModalPopup<HabitFormResult>(
      context: context,
      builder: (_) => HabitFormSheet(habit: habit),
    );
    if (result == null) return;
    if (!mounted) return;
    await store.updateHabit(
      habit.id,
      title: result.title,
      colorHex: result.colorHex,
      targetCount: result.targetCount,
      period: result.period,
      unit: result.unit,
      fixedWeekdays: result.fixedWeekdays,
      minPerWeek: result.minPerWeek,
    );
  }

  Future<void> _deleteHabit(Habit habit) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mgDeleteHabitQ,
      message: AppLocalizations.of(context)!.mgDeleteHabitDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.mgDeleteProj,
    );
    if (!ok) return;
    await store.deleteHabit(habit.id);
  }

  Future<void> _archiveHabit(Habit habit, bool archived) async {
    final store = context.read<FocusStore>();
    await store.archiveHabit(habit.id, archived);
  }

  Future<void> _showHabitActions(Habit habit) async {
    final actions = <String, Future<void> Function()>{
      AppLocalizations.of(context)!.mgActionEdit: () => _editHabit(habit),
      if (habit.archived)
        AppLocalizations.of(context)!.mgActionUnarchive: () => _archiveHabit(habit, false)
      else
        AppLocalizations.of(context)!.mgActionArchive: () => _archiveHabit(habit, true),
      AppLocalizations.of(context)!.mgDeleteProj: () => _deleteHabit(habit),
    };

    final choice = await showAppActionSheet<String>(
      context,
      title: habit.title,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
  }

  // --- trash ---

  Future<void> _restoreTask(String id) async {
    final store = context.read<FocusStore>();
    await store.restoreTask(id);
  }

  Future<void> _purgeTask(String id) async {
    final store = context.read<FocusStore>();
    final ok = await showAppConfirm(
      context,
      title: AppLocalizations.of(context)!.mgDeleteForeverQ,
      message: AppLocalizations.of(context)!.mgDeleteForeverDesc,
      destructive: true,
      confirmLabel: AppLocalizations.of(context)!.mgDeleteProj,
    );
    if (!ok) return;
    await store.purgeTask(id);
  }

  // --- build ---

  String _tabLabel(String tab) => switch (tab) {
    'tags' => AppLocalizations.of(context)!.mgTabTags,
    'habits' => AppLocalizations.of(context)!.mgTabHabits,
    'trash' => AppLocalizations.of(context)!.mgTabTrash,
    _ => AppLocalizations.of(context)!.mgTabProjects,
  };

  Future<void> _addCurrent() async {
    if (_tab == 'tags') return _addTag();
    if (_tab == 'habits') return _addHabit();
    return _addProject();
  }

  Widget? _addButton() {
    if (_tab == 'trash') return null;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context)!.mgAdd,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: _addCurrent,
        child: const Icon(CupertinoIcons.add),
      ),
    );
  }

  Widget _rowMenu({required String label, required VoidCallback onPressed}) {
    return Semantics(
      button: true,
      label: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(32, 32),
        onPressed: onPressed,
        child: Icon(
          CupertinoIcons.ellipsis,
          size: 16,
          color: context.colors.tertiaryLabel,
        ),
      ),
    );
  }

  Widget _empty({
    required String title,
    required String message,
    String? tip,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.page,
        child: EmptyState(
          title: title,
          message: message,
          tip: tip,
          actions: [
            if (actionLabel != null && onAction != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: PrimaryButton(
                  label: actionLabel,
                  icon: CupertinoIcons.plus,
                  onPressed: onAction,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _projectSubtitle(FocusStore store, Project project) {
    final l10n = AppLocalizations.of(context)!;
    final count = store.tasks.where((t) => t.projectId == project.id).length;
    final tasks = count == 0
        ? l10n.mgNoProjects
        : l10n.mgTasksCount(
            count,
            pluralRu(
              count,
              [l10n.insightsTask, l10n.insightsTasks2, l10n.insightsTasksMany],
            ),
          );
    return project.archived ? l10n.mgTaskArchived(tasks) : tasks;
  }

  Map<String, int> _tagUsage(FocusStore store) {
    final counts = <String, int>{};
    for (final task in store.tasks) {
      for (final id in store.taskTagIdsForTask(task.id)) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    return counts;
  }

  Widget _buildProjects(FocusStore store) {
    final projects = store.projects;
    if (projects.isEmpty) {
      return _empty(
        title: AppLocalizations.of(context)!.mgNoProjects,
        message: AppLocalizations.of(context)!.mgProjectsGroup,
        tip: AppLocalizations.of(context)!.mgCreateFirstProject,
        actionLabel: AppLocalizations.of(context)!.mgCreateProjectBtn,
        onAction: _addProject,
      );
    }

    return ListView(
      padding: AppSpacing.page,
      children: [
        AppSection(
          title: AppLocalizations.of(context)!.mgProjectsTitle,
          margin: EdgeInsets.zero,
          children: [
            for (final project in projects)
              AppListTile(
                title: project.name,
                subtitle: _projectSubtitle(store, project),
                leading: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: IconBadge(
                    icon: CupertinoIcons.folder_fill,
                    color: colorFromHex(project.colorHex),
                    size: 30,
                  ),
                ),
                showChevron: false,
                trailing: _rowMenu(
                  label: AppLocalizations.of(context)!.mgProjectActions(project.name),
                  onPressed: () => _showProjectActions(project),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SecondaryButton(
          label: AppLocalizations.of(context)!.mgNewProjectBtn,
          icon: CupertinoIcons.plus,
          onPressed: _addProject,
        ),
      ],
    );
  }

  Widget _buildTags(FocusStore store) {
    final tags = store.tags;
    if (tags.isEmpty) {
      return _empty(
        title: AppLocalizations.of(context)!.mgNoTags,
        message: AppLocalizations.of(context)!.mgTagsHelp,
        tip: AppLocalizations.of(context)!.mgCreateFirstTag,
        actionLabel: AppLocalizations.of(context)!.mgCreateTagBtn,
        onAction: _addTag,
      );
    }

    final usage = _tagUsage(store);
    return ListView(
      padding: AppSpacing.page,
      children: [
        AppSection(
          title: AppLocalizations.of(context)!.mgTagsTitle,
          margin: EdgeInsets.zero,
          children: [
            for (final tag in tags)
              AppListTile(
                title: tag.name,
                subtitle: switch (usage[tag.id] ?? 0) {
                  0 => AppLocalizations.of(context)!.mgTagNotUsed,
                  1 => AppLocalizations.of(context)!.mgTagUsed1,
                  final count =>
                      AppLocalizations.of(context)!.mgTagUsedMany(count),
                },
                leading: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: IconBadge(
                    icon: CupertinoIcons.tag_fill,
                    color: colorFromHex(tag.colorHex),
                    size: 30,
                  ),
                ),
                showChevron: false,
                trailing: _rowMenu(
                  label: AppLocalizations.of(context)!.mgTagActions(tag.name),
                  onPressed: () => _showTagActions(tag),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SecondaryButton(
          label: AppLocalizations.of(context)!.mgNewTagBtn,
          icon: CupertinoIcons.plus,
          onPressed: _addTag,
        ),
      ],
    );
  }

  Widget _habitRow(FocusStore store, Habit habit) {
    final colors = context.colors;
    final checkins = store.habitCheckinsSync(habit.id);
    final values = <int, int>{
      for (final checkin in store.habitValuesSync(habit.id).entries)
        checkin.key: checkin.value,
    };
    final today = DateTime.now();
    final tint = colorFromHex(habit.colorHex);
    final quantified = habit.isQuantified;
    final periodProgress = quantified
        ? HabitQuantCalculator.progressFor(habit, values, today)
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: CupertinoIcons.flame_fill, color: tint, size: 30),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                    color: colors.label,
                  ),
                ),
              ),
              if (habit.archived) ...[
                Pill(AppLocalizations.of(context)!.mgArchive, color: colors.secondaryLabel),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (periodProgress != null)
                Pill(
                  '${periodProgress.value}/${periodProgress.target}',
                  color: periodProgress.isDone ? colors.green : colors.orange,
                  icon: periodProgress.isDone
                      ? CupertinoIcons.checkmark
                      : CupertinoIcons.timer,
                ),
              if (periodProgress != null)
                const SizedBox(width: AppSpacing.xs),
              _HabitStreak(habitId: habit.id, checkinsCount: checkins.length),
              const SizedBox(width: AppSpacing.xxs),
              _rowMenu(
                label: AppLocalizations.of(context)!.mgHabitActions(habit.title),
                onPressed: () => _showHabitActions(habit),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var index = 0; index < 7; index++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 1.5,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Builder(
                      builder: (context) {
                        final day = today.subtract(Duration(days: 6 - index));
                        final stamp = DateTime.utc(
                          day.year,
                          day.month,
                          day.day,
                        ).millisecondsSinceEpoch;
                        final dayValue = HabitQuantCalculator.dayValue(
                          habit,
                          values,
                          day,
                        );
                        final checked = checkins.contains(stamp);
                        return _DayToggle(
                          day: day,
                          checked: checked,
                          color: tint,
                          progressLabel: quantified && checked
                              ? '$dayValue/${habit.targetCount}'
                              : null,
                          onTap: () => _onHabitDayTap(
                            store,
                            habit,
                            day,
                            dayValue,
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Тап по дню: обычная привычка переключается, квантованная прибавляет шаг
  /// и сбрасывается в ноль, когда цель дня набрана.
  Future<void> _onHabitDayTap(
    FocusStore store,
    Habit habit,
    DateTime day,
    int currentValue,
  ) async {
    if (!habit.isQuantified) {
      await store.toggleHabitCheckin(habit.id, day);
      return;
    }
    final next = currentValue >= habit.targetCount ? 0 : currentValue + 1;
    await store.setHabitCheckinValue(habit.id, day, next);
  }

  Widget _buildHabits(FocusStore store) {
    final archived = store.archivedHabits;
    final visible = _showArchivedHabits ? store.allHabits : store.habits;

    if (store.allHabits.isEmpty) {
      return _empty(
        title: AppLocalizations.of(context)!.mgNoHabits,
        message: AppLocalizations.of(context)!.mgHabitsHelp,
        tip: AppLocalizations.of(context)!.mgCreateFirstHabit,
        actionLabel: AppLocalizations.of(context)!.mgCreateHabitBtn,
        onAction: _addHabit,
      );
    }

    return ListView(
      padding: AppSpacing.page,
      children: [
        AppSection(
          title: AppLocalizations.of(context)!.mgHabitsTitle,
          margin: EdgeInsets.zero,
          children: [for (final habit in visible) _habitRow(store, habit)],
        ),
        const SizedBox(height: AppSpacing.md),
        if (archived.isNotEmpty) ...[
          SecondaryButton(
            label: _showArchivedHabits
                ? AppLocalizations.of(context)!.mgHideArchive
                : AppLocalizations.of(context)!.mgShowArchive(archived.length),
            icon: _showArchivedHabits
                ? CupertinoIcons.chevron_up
                : CupertinoIcons.archivebox,
            onPressed: () =>
                setState(() => _showArchivedHabits = !_showArchivedHabits),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        SecondaryButton(
          label: AppLocalizations.of(context)!.mgNewHabitBtn,
          icon: CupertinoIcons.plus,
          onPressed: _addHabit,
        ),
      ],
    );
  }

  Widget _buildTrash(FocusStore store) {
    final trashed = store.trashedTasks;
    if (trashed.isEmpty) {
      return _empty(
        title: AppLocalizations.of(context)!.mgTrashEmpty,
        message: AppLocalizations.of(context)!.mgTrashHelp,
      );
    }

    final colors = context.colors;
    return ListView(
      padding: AppSpacing.page,
      children: [
        AppSection(
          title: AppLocalizations.of(context)!.mgTrashTitle,
          margin: EdgeInsets.zero,
          footer: AppLocalizations.of(context)!.mgTrashFooter,
          children: [
            for (final task in trashed)
              AppListTile(
                title: task.title,
                subtitle: task.deletedAt == null
                    ? null
                    : AppLocalizations.of(context)!.mgDeletedAt(formatFullDate(task.deletedAt!)),
                icon: CupertinoIcons.trash,
                iconColor: colors.red,
                showChevron: false,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      button: true,
                      label: AppLocalizations.of(context)!.mgRestoreTask(task.title),
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        onPressed: () => _restoreTask(task.id),
                        child: Icon(
                          CupertinoIcons.arrow_counterclockwise,
                          size: 17,
                          color: colors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Semantics(
                      button: true,
                      label: AppLocalizations.of(context)!.mgDeleteForeverTask(task.title),
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        onPressed: () => _purgeTask(task.id),
                        child: Icon(
                          CupertinoIcons.trash,
                          size: 17,
                          color: colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final store = context.watch<FocusStore>();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.mgOrganizer),
        backgroundColor: colors.bar,
        border: null,
        trailing: _addButton(),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            AppSegmented<String>(
              values: _tabs,
              selected: _tab,
              labelOf: _tabLabel,
              onChanged: (value) => setState(() => _tab = value),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: switch (_tab) {
                    'tags' => _buildTags(store),
                    'habits' => _buildHabits(store),
                    'trash' => _buildTrash(store),
                    _ => _buildProjects(store),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular palette swatch with a checkmark on the selected colour.
class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.mgColorLabel(hex),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(40, 40),
        pressedOpacity: 0.75,
        onPressed: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colorFromHex(hex),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.label : const Color(0x00000000),
              width: 2,
            ),
          ),
          child: selected
              ? const Icon(
                  CupertinoIcons.checkmark,
                  size: 16,
                  color: Color(0xFFFFFFFF),
                )
              : null,
        ),
      ),
    );
  }
}

/// One day of the habit strip: weekday caption above the day number.
class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.day,
    required this.checked,
    required this.color,
    required this.onTap,
    this.progressLabel,
  });

  final DateTime day;
  final bool checked;
  final Color color;
  final VoidCallback onTap;

  /// «2/3» для квантованной привычки; null — обычная отметка.
  final String? progressLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = _weekdays(context)[day.weekday - 1];
    final progress = progressLabel;

    return Semantics(
      button: true,
      selected: checked,
      label:
          '$caption ${formatDay(day)}, ${checked ? AppLocalizations.of(context)!.mgDone : AppLocalizations.of(context)!.mgNotMarked}'
          '${progress == null ? '' : ', $progress'}',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 44),
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: 46,
          decoration: BoxDecoration(
            color: checked ? color : colors.cardElevated,
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                caption,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: checked
                      ? const Color(0xCCFFFFFF)
                      : colors.tertiaryLabel,
                ),
              ),
              Text(
                progress ?? '${day.day}',
                style: TextStyle(
                  fontSize: progress == null
                      ? AppText.footnote
                      : AppText.caption,
                  fontWeight: FontWeight.w600,
                  color: checked ? const Color(0xFFFFFFFF) : colors.label,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Current streak badge. Caches the future so a rebuild does not hit the
/// database again, but refreshes when the visible check-ins change.
class _HabitStreak extends StatefulWidget {
  const _HabitStreak({required this.habitId, required this.checkinsCount});

  final String habitId;
  final int checkinsCount;

  @override
  State<_HabitStreak> createState() => _HabitStreakState();
}

class _HabitStreakState extends State<_HabitStreak> {
  late Future<int> _streak;

  @override
  void initState() {
    super.initState();
    _streak = _load();
  }

  @override
  void didUpdateWidget(covariant _HabitStreak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.habitId != widget.habitId ||
        oldWidget.checkinsCount != widget.checkinsCount) {
      _streak = _load();
    }
  }

  Future<int> _load() {
    final store = context.read<FocusStore>();
    final habit = store.allHabits.firstWhere(
      (h) => h.id == widget.habitId,
      orElse: () => store.allHabits.first,
    );
    // Недельные и месячные привычки считают серию по периодам, дневные — по дням.
    return habit.period == 'day'
        ? store.habitStreak(widget.habitId)
        : store.habitPeriodStreak(widget.habitId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _streak,
      builder: (context, snapshot) {
        final streak = snapshot.data ?? 0;
        if (streak <= 0) return const SizedBox.shrink();
        final store = context.read<FocusStore>();
        final habit = store.allHabits.firstWhere(
          (h) => h.id == widget.habitId,
          orElse: () => store.allHabits.first,
        );
        final unit = switch (habit.period) {
          'week' => weeksWord(context, streak),
          'month' => monthsWord(context, streak),
          _ => daysWord(context, streak),
        };
        return Pill(
          '$streak $unit',
          color: context.colors.orange,
          icon: CupertinoIcons.flame_fill,
        );
      },
    );
  }
}
