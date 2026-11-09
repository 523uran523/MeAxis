import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/money_visibility.dart';
import '../../data/models/plan_item.dart';
import '../../state/finance_store.dart';
import '../../l10n/app_localizations.dart';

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

  static const _kinds = ['income', 'mandatory', 'categoryLimit', 'saving', 'reserve'];

  String _kindLabel(BuildContext context, String kind) {
    final l10n = AppLocalizations.of(context)!;
    switch (kind) {
      case 'income':
        return l10n.pifExpectedIncome;
      case 'mandatory':
        return l10n.pifMandatoryPayment;
      case 'categoryLimit':
        return l10n.pifCategoryLimit;
      case 'saving':
        return l10n.pifSaving;
      case 'reserve':
        return l10n.pifReserve;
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
        middle: Text(widget.item == null ? AppLocalizations.of(context)!.pifPlanLine : AppLocalizations.of(context)!.pifEdit),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child:  Text(AppLocalizations.of(context)!.pifCancel),
          onPressed: () => Navigator.of(context).pop(),
        ),
        trailing: Semantics(
          label: AppLocalizations.of(context)!.pifSave,
          button: true,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            child:  Text(AppLocalizations.of(context)!.pifSave),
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
                  title: AppLocalizations.of(context)!.pifKind,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: AppChipBar<String>(
                        values: _kinds,
                        selected: _kind,
                        labelOf: (k) => _kindLabel(context, k),
                        onSelected: (k) => setState(() => _kind = k),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                AppField(
                  controller: _titleController,
                  hint: AppLocalizations.of(context)!.pifName,
                  icon: CupertinoIcons.number,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                AppField(
                  controller: _amountController,
                  hint: AppLocalizations.of(context)!.pifPlanAmount,
                  icon: CupertinoIcons.money_dollar,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_kind == 'categoryLimit' && cats.isNotEmpty)
                  AppSection(
                    title: AppLocalizations.of(context)!.pifCategory,
                    children: [
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.pifCategory,
                        icon: CupertinoIcons.tag,
                        iconColor: colors.secondaryLabel,
                        options: cats.map((c) => c.id).toList(),
                        selected: _categoryId ?? cats.first.id,
                        labelOf: (id) =>
                            cats.where((c) => c.id == id).firstOrNull?.name ??
                            AppLocalizations.of(context)!.pifCategory,
                        onChanged: (id) => setState(() => _categoryId = id),
                      ),
                    ],
                  ),
                AppField(
                  controller: _noteController,
                  hint: AppLocalizations.of(context)!.pifNote,
                  icon: CupertinoIcons.pencil,
                  textInputAction: TextInputAction.done,
                ),
                if (store.isFamilyMode && store.activeMembers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSection(
                    title: AppLocalizations.of(context)!.pifWhoseLine,
                    footer:
                        '«Личная» строка не входит в семейный котёл, но видна '
                        'в вашем плане.',
                    children: [
                      AppPickerTile<String>(
                        title: AppLocalizations.of(context)!.pifMember,
                        icon: CupertinoIcons.person,
                        iconColor: colors.secondaryLabel,
                        options: <String>[
                          _sharedMemberValue,
                          ...store.activeMembers.map((m) => m.id),
                        ],
                        selected: _memberId ?? _sharedMemberValue,
                        labelOf: (id) => id == _sharedMemberValue
                            ? AppLocalizations.of(context)!.pifSharedLine
                            : store.activeMembers
                                      .where((m) => m.id == id)
                                      .firstOrNull
                                      ?.name ??
                                  AppLocalizations.of(context)!.pifMember,
                        onChanged: (id) => setState(() {
                          _memberId = id == _sharedMemberValue ? null : id;
                          _visibility = _memberId == null
                              ? MoneyVisibility.shared.name
                              : MoneyVisibility.personal.name;
                        }),
                      ),
                      if (_memberId != null)
                        AppPickerTile<String>(
                          title: AppLocalizations.of(context)!.pifVisibility,
                          icon: CupertinoIcons.eye,
                          iconColor: colors.secondaryLabel,
                          options: const ['personal', 'hidden'],
                          selected: _visibility ?? 'personal',
                          labelOf: (value) =>
                              value == 'hidden' ? AppLocalizations.of(context)!.pifHidden : AppLocalizations.of(context)!.pifPersonal,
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
      await showAppAlert(context, title: AppLocalizations.of(context)!.pifNameHint);
      return;
    }
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.pifAmountHint);
      return;
    }
    if (_kind == 'categoryLimit' && _categoryId == null) {
      await showAppAlert(context, title: AppLocalizations.of(context)!.pifSelectCategory);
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
