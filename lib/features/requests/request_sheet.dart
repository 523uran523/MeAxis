import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/spending_request.dart';
import '../../state/finance_store.dart';
import '../../state/requests_store.dart';
import '../../../l10n/app_localizations.dart';

Account? _pickById(List<Account> items, String? id) {
  for (final item in items) {
    if (item.id == id) return item;
  }
  return null;
}

Category? _pickCategoryById(List<Category> items, String? id) {
  for (final item in items) {
    if (item.id == id) return item;
  }
  return null;
}

/// Быстрая форма «Мама, можно купить?» — создаёт SpendingRequest.
class RequestSheet extends StatefulWidget {
  const RequestSheet({super.key, required this.store});

  final RequestsStore store;

  @override
  State<RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<RequestSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _selectedCategoryId;
  String? _selectedAccountId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final accounts = context.read<FinanceStore>().activeAccounts;
    if (accounts.isNotEmpty) {
      _selectedAccountId = accounts.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final title = _titleController.text.trim();
    final amount = parseMoneyToMinor(_amountController.text);
    if (title.isEmpty || amount <= 0) return;
    setState(() => _busy = true);
    final note = _noteController.text.trim();
    final request = await widget.store.create(
      title: title,
      amountMinor: amount,
      categoryId: _selectedCategoryId,
      accountId: _selectedAccountId,
      note: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    Navigator.of(context).pop<SpendingRequest?>(request);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors(CupertinoTheme.brightnessOf(context));
    final finance = context.watch<FinanceStore>();
    final categories = finance.categoriesByType(CategoryType.expense);
    final accountName = _selectedAccountId == null
        ? AppLocalizations.of(context)!.rqNoAccount
        : finance.accountById(_selectedAccountId!)?.name ?? AppLocalizations.of(context)!.rqNoAccount;
    final categoryName = _selectedCategoryId == null
        ? AppLocalizations.of(context)!.rqNoCategory
        : finance.categoryById(_selectedCategoryId!)?.name ?? AppLocalizations.of(context)!.rqNoCategory;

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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.rqNewRequest,
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: colors.label,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    AppLocalizations.of(context)!.rqSend,
                    style: TextStyle(
                      fontSize: AppText.headline,
                      fontWeight: FontWeight.w600,
                      color: _busy ? colors.tertiaryLabel : colors.accent,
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
                  label: AppLocalizations.of(context)!.rqWhatToBuy,
                  hint: AppLocalizations.of(context)!.rqBuyHint,
                  icon: CupertinoIcons.cart,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppField(
                  controller: _amountController,
                  label: AppLocalizations.of(context)!.rqAmount,
                  hint: '0',
                  icon: CupertinoIcons.money_rubl_circle,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppField(
                  controller: _noteController,
                  label: AppLocalizations.of(context)!.rqComment,
                  hint: AppLocalizations.of(context)!.rqCommentHint,
                  icon: CupertinoIcons.text_bubble,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppListTile(
                  icon: CupertinoIcons.creditcard,
                  title: AppLocalizations.of(context)!.rqAccount,
                  info: accountName,
                  onTap: _pickAccount,
                ),
                if (categories.isNotEmpty)
                  AppListTile(
                    icon: CupertinoIcons.tag,
                    title: AppLocalizations.of(context)!.rqCategory,
                    info: categoryName,
                    onTap: () => _pickCategory(categories),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Решение появится после синхронизации с устройством '
                  'взрослого.',
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAccount() async {
    final accounts = context.read<FinanceStore>().activeAccounts;
    if (accounts.isEmpty) return;
    final chosen = await showAppActionSheet<Account>(
      context,
      title: AppLocalizations.of(context)!.rqAccount,
      options: accounts,
      labelOf: (a) => a.name,
      selected: _pickById(accounts, _selectedAccountId),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedAccountId = chosen.id);
    }
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final chosen = await showAppActionSheet<Category>(
      context,
      title: AppLocalizations.of(context)!.rqCategory,
      options: categories,
      labelOf: (c) => c.name,
      selected: _pickCategoryById(categories, _selectedCategoryId),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedCategoryId = chosen.id);
    }
  }
}
