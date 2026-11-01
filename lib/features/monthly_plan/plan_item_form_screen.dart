import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/plan_item.dart';
import '../../state/finance_store.dart';

class PlanItemFormScreen extends StatefulWidget {
  const PlanItemFormScreen({super.key, required this.monthKey, this.item});

  final String monthKey;
  final PlanItem? item;

  @override
  State<PlanItemFormScreen> createState() => _PlanItemFormScreenState();
}

class _PlanItemFormScreenState extends State<PlanItemFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late String _kind;
  String? _categoryId;

  static const _kinds = [
    ('income', 'Ожидаемый доход'),
    ('mandatory', 'Обязательный платёж'),
    ('categoryLimit', 'Лимит категории'),
    ('saving', 'Накопление'),
    ('reserve', 'Резерв'),
  ];

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _titleController = TextEditingController(text: i?.title ?? '');
    _amountController = TextEditingController(
      text: i == null ? '' : (i.plannedMinor / 100.0).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: i?.note ?? '');
    _kind = i?.kind ?? 'income';
    _categoryId = i?.categoryId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final cats = store.categories.where((c) => !c.isArchived).toList();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.item == null ? 'Строка плана' : 'Редактировать'),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionLabel('Вид'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kinds.map((k) {
                    final sel = _kind == k.$1;
                    return CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _kind = k.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: sel
                              ? context.colors.accent
                              : context.colors.cardElevated,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          k.$2,
                          style: TextStyle(
                            color: sel
                                ? const Color(0xFFFFFFFF)
                                : context.colors.label,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _titleController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    placeholder: 'Название',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _amountController,
                    textInputAction: TextInputAction.done,
                    placeholder: 'Плановая сумма',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                if (_kind == 'categoryLimit') ...[
                  SectionLabel('Категория'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: cats.map((c) {
                      final sel = _categoryId == c.id;
                      return CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => setState(() => _categoryId = c.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? context.colors.accent
                                : context.colors.cardElevated,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            c.name,
                            style: TextStyle(
                              color: sel
                                  ? const Color(0xFFFFFFFF)
                                  : context.colors.label,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                AppCard(
                  child: CupertinoTextField(
                    controller: _noteController,
                    textInputAction: TextInputAction.done,
                    placeholder: 'Заметка',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(FinanceStore store) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: 'Введите сумму');
      return;
    }
    if (_kind == 'categoryLimit' && _categoryId == null) {
      await showAppAlert(context, title: 'Выберите категорию');
      return;
    }
    final now = DateTime.now();
    final item = PlanItem(
      id: widget.item?.id ?? newId(),
      monthKey: widget.monthKey,
      kind: _kind,
      categoryId: _kind == 'categoryLimit' ? _categoryId : null,
      title: title,
      plannedMinor: amount,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      sortOrder: 0,
      createdAt: widget.item?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.item == null) {
      await store.addPlanItem(item);
    } else {
      await store.updatePlanItem(item);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
