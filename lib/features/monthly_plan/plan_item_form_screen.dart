import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/money_visibility.dart';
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
  String? _memberId;
  String? _visibility;

  static const _sharedMemberValue = '__shared__';

  static const _kinds = [
    ('income', 'Ожидаемый доход'),
    ('mandatory', 'Обязательный платёж'),
    ('categoryLimit', 'Лимит категории'),
    ('saving', 'Накопление'),
    ('reserve', 'Резерв'),
  ];

  String _kindLabel(String kind) {
    for (final k in _kinds) {
      if (k.$1 == kind) return k.$2;
    }
    return kind;
  }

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
    _memberId = i?.memberId;
    _visibility = i?.visibility.name;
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
                AppSection(
                  title: 'Вид',
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppChipBar<String>(
                        values: _kinds.map((k) => k.$1).toList(),
                        selected: _kind,
                        labelOf: (k) => _kindLabel(k),
                        onSelected: (k) => setState(() => _kind = k),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _titleController,
                  hint: 'Название',
                  icon: CupertinoIcons.number,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _amountController,
                  hint: 'Плановая сумма',
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_kind == 'categoryLimit' && cats.isNotEmpty)
                  AppSection(
                    title: 'Категория',
                    children: [
                      AppPickerTile<String>(
                        title: 'Категория',
                        icon: CupertinoIcons.tag,
                        iconColor: colors.secondaryLabel,
                        options: cats.map((c) => c.id).toList(),
                        selected: _categoryId ?? cats.first.id,
                        labelOf: (id) =>
                            cats.where((c) => c.id == id).firstOrNull?.name ??
                            'Категория',
                        onChanged: (id) => setState(() => _categoryId = id),
                      ),
                    ],
                  ),
                AppField(
                  controller: _noteController,
                  hint: 'Заметка',
                  icon: CupertinoIcons.pencil,
                  textInputAction: TextInputAction.done,
                ),
                if (store.isFamilyMode && store.activeMembers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: 'Чья строка',
                    footer:
                        '«Личная» строка не входит в семейный котёл, но видна '
                        'в вашем плане.',
                    children: [
                      AppPickerTile<String>(
                        title: 'Участник',
                        icon: CupertinoIcons.person,
                        iconColor: colors.secondaryLabel,
                        options: <String>[
                          _sharedMemberValue,
                          ...store.activeMembers.map((m) => m.id),
                        ],
                        selected: _memberId ?? _sharedMemberValue,
                        labelOf: (id) => id == _sharedMemberValue
                            ? 'Общая строка'
                            : store.activeMembers
                                      .where((m) => m.id == id)
                                      .firstOrNull
                                      ?.name ??
                                  'Участник',
                        onChanged: (id) => setState(() {
                          _memberId = id == _sharedMemberValue ? null : id;
                          _visibility = _memberId == null
                              ? MoneyVisibility.shared.name
                              : MoneyVisibility.personal.name;
                        }),
                      ),
                      if (_memberId != null)
                        AppPickerTile<String>(
                          title: 'Видимость',
                          icon: CupertinoIcons.eye,
                          iconColor: colors.secondaryLabel,
                          options: const ['personal', 'hidden'],
                          selected: _visibility ?? 'personal',
                          labelOf: (value) =>
                              value == 'hidden' ? 'Скрытое' : 'Личное',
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
      memberId: _memberId,
      visibility: _memberId == null
          ? MoneyVisibility.shared
          : moneyVisibilityFromDb(_visibility),
      title: title,
      plannedMinor: amount,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      sortOrder: widget.item?.sortOrder ?? 0,      createdAt: widget.item?.createdAt ?? now,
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
