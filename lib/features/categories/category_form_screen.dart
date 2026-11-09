import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/category.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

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
          widget.category == null ? AppLocalizations.of(context)!.catFormNewTitle : AppLocalizations.of(context)!.catFormEditTitle,
        ),
        backgroundColor: colors.bar,
        border: null,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: Text(AppLocalizations.of(context)!.catFormCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.category != null)
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(
                  widget.category!.isArchived ? AppLocalizations.of(context)!.catFormRestore : AppLocalizations.of(context)!.catFormArchive,
                  style: const TextStyle(color: CupertinoColors.destructiveRed),
                ),
                onPressed: () async {
                  final store = context.read<FinanceStore>();
                  final archiving = !widget.category!.isArchived;
                  final ok = await showAppConfirm(
                    context,
                    title: archiving
                        ? AppLocalizations.of(context)!.catFormArchiveQ
                        : AppLocalizations.of(context)!.catFormRestoreQ,
                    message: archiving
                        ? AppLocalizations.of(context)!.catFormWillHide
                        : AppLocalizations.of(context)!.catFormWillShow,
                    destructive: archiving,
                    confirmLabel: archiving ? AppLocalizations.of(context)!.catFormArchive : AppLocalizations.of(context)!.catFormRestore,
                  );
                  if (!ok) return;
                  await store.archiveCategory(widget.category!.id, archiving);
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            Semantics(
              label: AppLocalizations.of(context)!.catFormSave,
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text(AppLocalizations.of(context)!.catFormSave),
                onPressed: () => _save(context),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppField(
                  controller: _nameController,
                  hint: AppLocalizations.of(context)!.catFormNameLabel,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSegmented<CategoryType>(
                  values: CategoryType.values,
                  selected: _type,
                  labelOf: (t) =>
                      t == CategoryType.expense ? AppLocalizations.of(context)!.catTypeExpense : AppLocalizations.of(context)!.catTypeIncome,
                  onChanged: (v) => setState(() => _type = v),
                  padding: EdgeInsets.zero,
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.catFormColor,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final c in _colors)
                            _PaletteDot(
                              color: Color(c),
                              selected: _color == c,
                              onTap: () => setState(() => _color = c),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppSection(
                  title: AppLocalizations.of(context)!.catFormIcon,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final ic in _icons)
                            _IconChoice(
                              icon: ic,
                              selected: _icon == ic.codePoint,
                              onTap: () => setState(() => _icon = ic.codePoint),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final store = context.read<FinanceStore>();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.catFormNameHint);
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

class _PaletteDot extends StatelessWidget {
  const _PaletteDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.catFormColor,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 0),
        onPressed: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.label : colors.separator,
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

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.catFormIcon,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 0),
        onPressed: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: selected ? colors.tint(colors.accent, 0.12) : colors.card,
            borderRadius: BorderRadius.circular(AppRadius.control - 2),
            border: Border.all(
              color: selected ? colors.accent : colors.separator,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: selected ? colors.accent : colors.label,
          ),
        ),
      ),
    );
  }
}
