import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/budget.dart';
import '../../data/models/category.dart';
import '../../state/finance_store.dart';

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
        middle: Text(widget.budget == null ? 'Новый бюджет' : 'Редактировать'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: 'Сохранить',
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Text('Сохранить'),
            onPressed: () => _save(store),
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionLabel('Категория (пусто = общий)'),
            AppCard(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(
                    'Общий',
                    _categoryId == null,
                    () => setState(() => _categoryId = null),
                  ),
                  for (final c in cats)
                    _chip(
                      c.name,
                      _categoryId == c.id,
                      () => setState(() => _categoryId = c.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CupertinoTextField(
                controller: _limitController,
                placeholder: 'Лимит',
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(8),
              child: CupertinoSlidingSegmentedControl<String>(
                groupValue: _period,
                onValueChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _period = v;
                    _periodKey = _normalizePeriodKey(v, _periodKey);
                    if (_periodKey.isEmpty) _periodKey = _defaultPeriodKey(v);
                  });
                },
                children: const {
                  'month': Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Месяц'),
                  ),
                  'week': Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Неделя'),
                  ),
                  'year': Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Год'),
                  ),
                },
              ),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _pickPeriod,
              child: Text(
                'Период: $_periodKey',
                style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? context.colors.accent : context.colors.cardElevated,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFFFFFFFF) : context.colors.label,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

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
                child: const Text('Готово'),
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
                child: const Text('Готово'),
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
      await showAppAlert(context, title: 'Введите лимит');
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
