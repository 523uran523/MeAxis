import 'package:flutter/cupertino.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/ui.dart';
import '../../../data/models/habit.dart';
import '../../../../l10n/app_localizations.dart';

/// Результат формы привычки.
class HabitFormResult {
  const HabitFormResult({
    required this.title,
    required this.colorHex,
    required this.targetCount,
    required this.period,
    required this.unit,
    required this.fixedWeekdays,
    required this.minPerWeek,
  });

  final String title;
  final String colorHex;
  final int targetCount;
  final String period;
  final String unit;
  final String? fixedWeekdays;
  final int? minPerWeek;
}

/// Форма привычки: имя, цвет, квант («3 раза в неделю», «30 минут в день») и
/// дни недели.
class HabitFormSheet extends StatefulWidget {
  const HabitFormSheet({super.key, this.habit});

  final Habit? habit;

  @override
  State<HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends State<HabitFormSheet> {
  late final TextEditingController _titleController;
  late String _colorHex;
  late int _targetCount;
  late String _period;
  late String _unit;
  late Set<int> _weekdays;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _titleController = TextEditingController(text: habit?.title ?? '');
    _colorHex = (habit?.colorHex ?? AppPalette.colors.first).toUpperCase();
    if (!AppPalette.colors.any((c) => c.toUpperCase() == _colorHex)) {
      _colorHex = AppPalette.colors.first;
    }
    _targetCount = habit?.targetCount ?? 1;
    _period = habit?.period ?? 'day';
    _unit = habit?.unit ?? 'times';
    _weekdays = {...?habit?.weekdays};
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final weekdays = _weekdays.isEmpty
        ? null
        : (_weekdays.toList()..sort()).join(',');
    Navigator.of(context).pop(
      HabitFormResult(
        title: title,
        colorHex: _colorHex,
        targetCount: _targetCount,
        period: _period,
        unit: _unit,
        fixedWeekdays: weekdays,
        minPerWeek: widget.habit?.minPerWeek,
      ),
    );
  }

  String get _quantLabel {
    if (_targetCount <= 1 && _unit == 'times') {
      return _period == 'day'
          ? AppLocalizations.of(context)!.hfEveryDay
          : 'Раз в ${_periodWord(_period)}';
    }
    final unit = _unit == 'minutes' ? AppLocalizations.of(context)!.hfUnitMinutes : AppLocalizations.of(context)!.hfUnitTimes;
    return '$_targetCount $unit в ${_periodWord(_period)}';
  }

  String _periodWord(String period) => switch (period) {
    'week' => AppLocalizations.of(context)!.hfPeriodWeek,
    'month' => AppLocalizations.of(context)!.hfPeriodMonth,
    _ => AppLocalizations.of(context)!.hfPeriodDay,
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors(CupertinoTheme.brightnessOf(context));
    final isWeekly = _period != 'day';

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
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
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      AppLocalizations.of(context)!.hfCancel,
                      style: TextStyle(
                        fontSize: AppText.body,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.habit == null ? AppLocalizations.of(context)!.hfNewHabit : AppLocalizations.of(context)!.hfEditHabit,
                      textAlign: TextAlign.center,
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
                    onPressed: _submit,
                    child: Text(
                      widget.habit == null ? AppLocalizations.of(context)!.hfAdd : AppLocalizations.of(context)!.hfSave,
                      style: TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  AppField(
                    controller: _titleController,
                    hint: AppLocalizations.of(context)!.hfNameHint,
                    icon: CupertinoIcons.flame,
                    autofocus: widget.habit == null,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _ColorRow(
                    selected: _colorHex,
                    onSelected: (value) => setState(() => _colorHex = value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.hfHowOften,
                    margin: EdgeInsets.zero,
                    children: [
                      AppListTile(
                        title: AppLocalizations.of(context)!.hfPeriod,
                        icon: CupertinoIcons.calendar,
                        showChevron: false,
                        trailing: AppSegmented<String>(
                          values: const ['day', 'week', 'month'],
                          selected: _period,
                          labelOf: (period) => switch (period) {
                            'week' => AppLocalizations.of(context)!.hfPeriodWeek,
                            'month' => AppLocalizations.of(context)!.hfPeriodMonth,
                            _ => AppLocalizations.of(context)!.hfPeriodDay,
                          },
                          onChanged: (period) => setState(() {
                            _period = period;
                            if (_targetCount > 1 &&
                                period == 'month' &&
                                _targetCount > 31) {
                              _targetCount = 31;
                            }
                          }),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.hfUnit,
                        icon: CupertinoIcons.timer,
                        showChevron: false,
                        trailing: AppSegmented<String>(
                          values: const ['times', 'minutes'],
                          selected: _unit,
                          labelOf: (unit) =>
                              unit == 'minutes' ? AppLocalizations.of(context)!.hfUnitMinutes : AppLocalizations.of(context)!.hfUnitTimes,
                          onChanged: (unit) =>
                              setState(() => _unit = unit),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      AppListTile(
                        title: AppLocalizations.of(context)!.hfTarget,
                        icon: CupertinoIcons.number,
                        showChevron: false,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StepButton(
                              icon: CupertinoIcons.minus_circle,
                              onTap: _targetCount <= 1
                                  ? null
                                  : () => setState(
                                      () => _targetCount--,
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                              ),
                              child: Text(
                                _quantLabel,
                                style: TextStyle(
                                  fontSize: AppText.body,
                                  color: colors.label,
                                ),
                              ),
                            ),
                            _StepButton(
                              icon: CupertinoIcons.plus_circle,
                              onTap: _targetCount >= 600
                                  ? null
                                  : () => setState(
                                      () => _targetCount++,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isWeekly) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppSection(
                      title: AppLocalizations.of(context)!.hfWeekdays,
                      margin: EdgeInsets.zero,
                      footer: _weekdays.isEmpty
                          ? AppLocalizations.of(context)!.hfFlexibleSchedule
                          : null,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (var day = 1; day <= 7; day++)
                                AppChip(
                                  label: _weekdayLabel(context, day),
                                  selected: _weekdays.contains(day),
                                  onTap: () => setState(() {
                                    if (!_weekdays.add(day)) {
                                      _weekdays.remove(day);
                                    }
                                  }),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _weekdayLabel(BuildContext context, int day) => switch (day) {
    DateTime.monday => AppLocalizations.of(context)!.hfMon,
    DateTime.tuesday => AppLocalizations.of(context)!.hfTue,
    DateTime.wednesday => AppLocalizations.of(context)!.hfWed,
    DateTime.thursday => AppLocalizations.of(context)!.hfThu,
    DateTime.friday => AppLocalizations.of(context)!.hfFri,
    DateTime.saturday => AppLocalizations.of(context)!.hfSat,
    _ => AppLocalizations.of(context)!.hfSun,
  };
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final hex in AppPalette.colors)
          Semantics(
            button: true,
            selected: hex.toUpperCase() == selected.toUpperCase(),
            label: 'Цвет $hex',
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              onPressed: () => onSelected(hex.toUpperCase()),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colorFromHex(hex),
                  shape: BoxShape.circle,
                  border: hex.toUpperCase() == selected.toUpperCase()
                      ? Border.all(color: colors.label, width: 2.5)
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: onTap,
      child: Icon(
        icon,
        size: 20,
        color: onTap == null ? colors.tertiaryLabel : colors.accent,
      ),
    );
  }
}
