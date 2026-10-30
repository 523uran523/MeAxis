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
  late String _periodKey;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _periodKey = widget.budget?.periodKey ??
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _limitController = TextEditingController(
        text: widget.budget == null
            ? ''
            : (widget.budget!.limitAmountMinor / 100.0).toStringAsFixed(2));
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
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Сохранить'),
          onPressed: () => _save(store),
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
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _pickPeriod,
              child: Text('Период: $_periodKey', style: TextStyle(color: colors.secondaryLabel, fontSize: 12)),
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
        child: Text(label,
            style: TextStyle(
                color: selected ? const Color(0xFFFFFFFF) : context.colors.label,
                fontSize: 13)),
      ),
    );
  }

  void _pickPeriod() {
    final parts = _periodKey.split('-');
    var year = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? DateTime.now().year;
    var month = int.tryParse(parts.length > 1 ? parts[1] : '') ?? DateTime.now().month;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (mc) => Container(
        height: 300,
        color: context.colors.card,
        child: Column(
          children: [
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: FixedExtentScrollController(initialItem: month - 1),
                onSelectedItemChanged: (i) => month = i + 1,
                children: List.generate(12, (i) => Center(child: Text('${i + 1}'))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoButton(
                onPressed: () {
                  setState(() => _periodKey = '$year-${month.toString().padLeft(2, '0')}');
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

  Future<void> _save(FinanceStore store) async {
    final limit = parseMoneyToMinor(_limitController.text);
    if (limit <= 0) {
      await showAppAlert(context, title: 'Введите лимит');
      return;
    }
    final now = DateTime.now();
    final b = Budget(
      id: widget.budget?.id ?? newId(),
      categoryId: _categoryId,
      period: 'month',
      periodKey: _periodKey,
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
