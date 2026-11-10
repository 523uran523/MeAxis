import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/budget.dart';
import '../../data/models/category.dart';
import '../../data/models/money_visibility.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({super.key, this.budget});

  final Budget? budget;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  late final TextEditingController _limitController;
  String? _categoryId; // null = overall
  late String _period;
  late String _periodKey;
  String? _ownerMemberId;
  MoneyVisibility _visibility = MoneyVisibility.shared;
  bool _rollover = false;

  String _defaultPeriodKey(String period) {
    final now = DateTime.now();
    switch (period) {
      case 'week':
        final mon = _mondayOf(now);
        return _dateKey(mon);
      case 'year':
        return '${now.year}';
      default:
        return '${now.year}-${now.month.toString().padLeft(2, '0')}';
    }
  }

  DateTime _mondayOf(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    return date.subtract(Duration(days: date.weekday - DateTime.monday));
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _normalizePeriodKey(String period, String key) {
    final trimmed = key.trim();
    switch (period) {
      case 'week':
        final parts = trimmed.split('-');
        if (parts.length == 3) {
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final d = int.tryParse(parts[2]);
          if (y != null &&
              m != null &&
              d != null &&
              m >= 1 &&
              m <= 12 &&
              d >= 1 &&
              d <= 31) {
            final date = DateTime(y, m, d);
            if (date.year == y && date.month == m && date.day == d) {
              final monday = DateTime(
                date.year,
                date.month,
                date.day,
              ).subtract(Duration(days: date.weekday - DateTime.monday));
              return _dateKey(monday);
            }
          }
        }
        return _defaultPeriodKey(period);
      case 'year':
        final y = int.tryParse(trimmed);
        if (y != null && y > 0 && trimmed.length == 4) return trimmed;
        return _defaultPeriodKey(period);
      default: // month
        final parts = trimmed.split('-');
        if (parts.length >= 2) {
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (y != null &&
              m != null &&
              m >= 1 &&
              m <= 12 &&
              parts[0].length == 4 &&
              parts[1].length == 2) {
            return '${parts[0]}-${parts[1]}';
          }
        }
        return _defaultPeriodKey(period);
    }
  }

  @override
  void initState() {
    super.initState();
    final rawPeriod = widget.budget?.period ?? 'month';
    _period = const {'month', 'week', 'year'}.contains(rawPeriod)
        ? rawPeriod
        : 'month';
    final rawKey = widget.budget?.periodKey ?? '';
    _periodKey = _normalizePeriodKey(_period, rawKey);
    if (_periodKey.isEmpty) _periodKey = _defaultPeriodKey(_period);
    _limitController = TextEditingController(
      text: widget.budget == null
          ? ''
          : (widget.budget!.limitAmountMinor / 100.0).toStringAsFixed(2),
    );
    _categoryId = widget.budget?.categoryId;
    _ownerMemberId = widget.budget?.ownerMemberId;
    _visibility = widget.budget?.visibility ?? MoneyVisibility.shared;
    _rollover = widget.budget?.rollover ?? false;
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final cats = store.categories
        .where((c) => c.type == CategoryType.expense && !c.isArchived)
        .toList();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.budget == null ? AppLocalizations.of(context)!.budgetFormNewTitle : AppLocalizations.of(context)!.budgetFormEditTitle),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.budgetFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.budgetFormSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Text(AppLocalizations.of(context)!.budgetFormSave),
            onPressed: () => _save(store),
          ),
        ),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _limitController,
                  hint: AppLocalizations.of(context)!.budgetFormLimitLabel,
                  icon: CupertinoIcons.money_dollar,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSection(
                  title: AppLocalizations.of(context)!.budgetFormPeriodLabel,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AppSegmented<String>(
                        values: const ['month', 'week', 'year'],
                        selected: _period,
                        labelOf: (p) => p == 'month'
                            ? AppLocalizations.of(context)!.budgetFormPeriodMonth
                            : p == 'week'
                            ? AppLocalizations.of(context)!.budgetFormPeriodWeek
                            : AppLocalizations.of(context)!.budgetFormPeriodYear,
                        onChanged: (v) => setState(() {
                          _period = v;
                          _periodKey = _normalizePeriodKey(v, _periodKey);
                          if (_periodKey.isEmpty) {
                            _periodKey = _defaultPeriodKey(v);
                          }
                        }),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.budgetFormStartLabel,
                      icon: CupertinoIcons.calendar,
                      iconColor: colors.secondaryLabel,
                      info: _periodKey,
                      onTap: _pickPeriod,
                    ),
                    AppListTile(
                      title: AppLocalizations.of(context)!.budgetFormCarryOver,
                      subtitle: AppLocalizations.of(context)!
                          .budgetFormCarryOverDesc,
                      icon: CupertinoIcons.arrow_uturn_right,
                      iconColor: colors.secondaryLabel,
                      trailing: CupertinoSwitch(
                        value: _rollover,
                        onChanged: (value) =>
                            setState(() => _rollover = value),
                      ),
                      onTap: () => setState(() => _rollover = !_rollover),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.budgetFormCategoryLabel,
                  footer: AppLocalizations.of(context)!.budgetFormNoCategoryDesc,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppChipBar<String>(
                        values: [_overall, for (final c in cats) c.id],
                        selected: _categoryId ?? _overall,
                        labelOf: (id) => id == _overall
                            ? AppLocalizations.of(context)!.budgetFormOverall
                            : (cats
                                      .where((c) => c.id == id)
                                      .firstOrNull
                                      ?.name ??
                                  AppLocalizations.of(context)!.budgetFormCategoryLabel),
                        onSelected: (id) => setState(
                          () => _categoryId = id == _overall ? null : id,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                if (store.isFamilyMode && store.activeMembers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.budgetFormWhoseLimit,
                    footer: AppLocalizations.of(context)!
                        .budgetFormWhoseLimitDesc,
                    children: [
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.accountFormOwner,
                        icon: CupertinoIcons.person,
                        iconColor: colors.secondaryLabel,
                        options: <String>[
                          _overall,
                          ...store.activeMembers.map((m) => m.id),
                        ],
                        selected: _ownerMemberId ?? _overall,
                        labelOf: (id) => id == _overall
                            ? AppLocalizations.of(context)!.budgetCommonLabel
                            : store.activeMembers
                                      .where((m) => m.id == id)
                                      .firstOrNull
                                      ?.name ??
                                  AppLocalizations.of(context)!
                                      .budgetFormMember,
                        onChanged: (id) => setState(() {
                          _ownerMemberId = id == _overall ? null : id;
                          _visibility = _ownerMemberId == null
                              ? MoneyVisibility.shared
                              : MoneyVisibility.personal;
                        }),
                      ),
                      if (_ownerMemberId != null)
                        AppPickerTile<MoneyVisibility>(
                          title: AppLocalizations.of(context)!
                              .accountFormVisibility,
                          icon: CupertinoIcons.eye,
                          iconColor: colors.secondaryLabel,
                          options: const [
                            MoneyVisibility.personal,
                            MoneyVisibility.hidden,
                          ],
                          selected: _visibility,
                          labelOf: (value) => value.label,
                          onChanged: (value) =>
                              setState(() => _visibility = value),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _overall = '__overall__';

  void _pickPeriod() {
    if (_period == 'month') {
      _pickMonth();
    } else if (_period == 'year') {
      _pickYear();
    } else {
      _pickWeek();
    }
  }

  void _pickMonth() {
    final now = DateTime.now();
    final parts = _periodKey.split('-');
    var year = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? now.year;
    var month = int.tryParse(parts.length > 1 ? parts[1] : '') ?? now.month;
    if (month < 1 || month > 12) month = now.month;
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: month - 1,
                ),
                onSelectedItemChanged: (i) => month = i + 1,
                children: List.generate(
                  12,
                  (i) => Center(child: Text('${i + 1}')),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () {
                  setState(
                    () => _periodKey =
                        '$year-${month.toString().padLeft(2, '0')}',
                  );
                  Navigator.of(mc).pop();
                },
                child: Text(AppLocalizations.of(context)!.commonDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickYear() {
    final now = DateTime.now();
    final current = int.tryParse(_periodKey) ?? now.year;
    final years = List.generate(11, (i) => now.year - 5 + i);
    int selected = current;
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(
                  initialItem: years
                      .indexOf(selected)
                      .clamp(0, years.length - 1),
                ),
                onSelectedItemChanged: (i) => selected = years[i],
                children: years.map((y) => Center(child: Text('$y'))).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () {
                  setState(() => _periodKey = '$selected');
                  Navigator.of(mc).pop();
                },
                child: Text(AppLocalizations.of(context)!.commonDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickWeek() {
    final now = DateTime.now();
    final currentMonday = _mondayOf(now);
    final weeks = List.generate(11, (i) {
      return currentMonday.subtract(Duration(days: (5 - i) * 7));
    });
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (mc) => Container(
        height: 320,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: weeks.length,
                itemBuilder: (_, i) {
                  final w = weeks[i];
                  return CupertinoButton(
                    onPressed: () {
                      setState(() => _periodKey = _dateKey(w));
                      Navigator.of(mc).pop();
                    },
                    child: Text(_dateKey(w)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(FinanceStore store) async {
    FocusScope.of(context).unfocus();
    final limit = parseMoneyToMinor(_limitController.text);
    if (limit <= 0) {
      await showAppAlert(
        context,
        title: AppLocalizations.of(context)!.budgetFormEnterLimit,
      );
      return;
    }
    final now = DateTime.now();
    final periodKey = _normalizePeriodKey(_period, _periodKey);
    if (periodKey.isEmpty) return;
    final b = Budget(
      id: widget.budget?.id ?? newId(),
      categoryId: _categoryId,
      period: _period,
      periodKey: periodKey,
      limitAmountMinor: limit,
      ownerMemberId: _ownerMemberId,
      visibility: _visibility,
      rollover: _rollover,
      createdAt: widget.budget?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.budget == null) {
      await store.addBudget(b);
    } else {
      await store.updateBudget(b);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
