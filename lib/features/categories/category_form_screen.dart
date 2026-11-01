import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/category.dart';
import '../../state/finance_store.dart';

class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key, this.category});

  final Category? category;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  late final TextEditingController _nameController;
  late CategoryType _type;
  late int _color;
  late int _icon;

  static const _icons = <IconData>[
    CupertinoIcons.creditcard,
    CupertinoIcons.house_alt,
    CupertinoIcons.tag,
    CupertinoIcons.money_dollar,
    CupertinoIcons.calendar,
    CupertinoIcons.chart_pie,
    CupertinoIcons.compass,
    CupertinoIcons.ellipsis_circle,
  ];

  static const _colors = [
    0xFFFF3B30,
    0xFFFF9500,
    0xFFFFCC00,
    0xFF34C759,
    0xFF007AFF,
    0xFF5856D6,
    0xFFAF52DE,
    0xFFFF2D55,
    0xFF8E8E93,
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _nameController = TextEditingController(text: c?.name ?? '');
    _type = c?.type ?? CategoryType.expense;
    _color = c?.color ?? _colors.first;
    _icon = c?.icon ?? 0xf616;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          widget.category == null ? 'Новая категория' : 'Редактировать',
        ),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Text('Отмена'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.category != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  widget.category!.isArchived ? 'Восстановить' : 'Архивировать',
                  style: const TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final archiving = !widget.category!.isArchived;
                  final ok = await showAppConfirm(
                    context,
                    title: archiving
                        ? 'Архивировать категорию?'
                        : 'Восстановить категорию?',
                    message: archiving
                        ? 'Она скроется из списков, но останется в истории.'
                        : 'Категория снова появится в списках.',
                    destructive: archiving,
                    confirmLabel: archiving ? 'Архивировать' : 'Восстановить',
                  );
                  if (!ok) return;
                  await store.archiveCategory(widget.category!.id, archiving);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: 'Сохранить',
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                child: const Text('Сохранить'),
                onPressed: () => _save(context),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: CupertinoTextField(
                controller: _nameController,
                placeholder: 'Название',
                textInputAction: TextInputAction.done,
                autofocus: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CupertinoSlidingSegmentedControl<CategoryType>(
                groupValue: _type,
                onValueChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
                children: const {
                  CategoryType.expense: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Расход'),
                  ),
                  CategoryType.income: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Text('Доход'),
                  ),
                },
              ),
            ),
            const SizedBox(height: 12),
            SectionLabel('Цвет'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _colors
                  .map(
                    (c) => GestureDetector(
                      onTap: () => setState(() => _color = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == c
                                ? colors.label
                                : colors.separator,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            SectionLabel('Иконка'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _icons.map((ic) {
                return GestureDetector(
                  onTap: () => setState(() => _icon = ic.codePoint),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _icon == ic.codePoint
                            ? colors.label
                            : colors.separator,
                        width: 2,
                      ),
                    ),
                    child: Icon(ic, size: 20, color: colors.label),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final now = DateTime.now();
    final cat = Category(
      id: widget.category?.id ?? newId(),
      name: name,
      type: _type,
      color: _color,
      icon: _icon,
      isDefault: widget.category?.isDefault ?? false,
      isArchived: widget.category?.isArchived ?? false,
      createdAt: widget.category?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.category == null) {
      await store.addCategory(cat);
    } else {
      await store.updateCategory(cat);
    }
    if (context.mounted) Navigator.of(context).pop();
  }
}
