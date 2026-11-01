import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/loan.dart';
import '../../state/finance_store.dart';

class LoanFormScreen extends StatefulWidget {
  const LoanFormScreen({super.key, this.loan});

  final Loan? loan;

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _principalController;
  late final TextEditingController _rateController;
  late final TextEditingController _termController;
  late String _type;
  late DateTime _startDate;
  String? _accountId;

  @override
  void initState() {
    super.initState();
    final l = widget.loan;
    _titleController = TextEditingController(text: l?.title ?? '');
    _principalController = TextEditingController(
      text: l == null ? '' : (l.principalMinor / 100.0).toStringAsFixed(2),
    );
    _rateController = TextEditingController(
      text: l == null ? '' : l.annualRatePercent.toStringAsFixed(2),
    );
    _termController = TextEditingController(
      text: l == null ? '12' : l.termMonths.toString(),
    );
    _type = l?.loanType ?? 'annuity';
    _startDate = l?.startDate ?? DateTime.now();
    _accountId = l?.accountId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _principalController.dispose();
    _rateController.dispose();
    _termController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (_accountId == null && store.activeAccounts.isNotEmpty) {
      // keep optional
    }

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.loan == null ? 'Новый кредит' : 'Редактировать'),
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
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: CupertinoTextField(
                    controller: _titleController,
                    placeholder: 'Название кредита',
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
                  padding: const EdgeInsets.all(8),
                  child: CupertinoSlidingSegmentedControl<String>(
                    groupValue: _type,
                    onValueChanged: (v) {
                      if (v != null) setState(() => _type = v);
                    },
                    children: const {
                      'annuity': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Аннуитет'),
                      ),
                      'differentiated': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text('Дифф.'),
                      ),
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _principalController,
                    placeholder: 'Сумма кредита',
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
                  child: CupertinoTextField(
                    controller: _rateController,
                    placeholder: 'Ставка % годовых',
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
                  child: CupertinoTextField(
                    controller: _termController,
                    placeholder: 'Срок (мес.)',
                    keyboardType: TextInputType.number,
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
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _pickDate,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.calendar, size: 18),
                        const SizedBox(width: 8),
                        Text('Начало: ${formatFullDate(_startDate)}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SectionLabel('Счёт (опционально)'),
                _chipRow(
                  store.activeAccounts,
                  _accountId,
                  (a) => a.name,
                  (id) => setState(() => _accountId = id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipRow<T>(
    List<T> items,
    String? selectedId,
    String Function(T) labelOf,
    void Function(String) onSelect,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final id = (item as dynamic).id as String;
        final selected = selectedId == id;
        return CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => onSelect(id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? context.colors.accent
                  : context.colors.cardElevated,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              labelOf(item),
              style: TextStyle(
                color: selected
                    ? const Color(0xFFFFFFFF)
                    : context.colors.label,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _pickDate() {
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: context.colors.background,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _startDate,
          onDateTimeChanged: (d) => setState(() => _startDate = d),
        ),
      ),
    );
  }

  Future<void> _save(FinanceStore store) async {
    FocusScope.of(context).unfocus();
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      await showAppAlert(context, title: 'Введите название');
      return;
    }
    final principal = parseMoneyToMinor(_principalController.text);
    if (principal <= 0) {
      await showAppAlert(context, title: 'Введите сумму');
      return;
    }
    final rate =
        double.tryParse(_rateController.text.replaceAll(',', '.')) ?? 0;
    final term = int.tryParse(_termController.text) ?? 0;
    if (term <= 0) {
      await showAppAlert(context, title: 'Введите срок');
      return;
    }
    final now = DateTime.now();
    final loan = Loan(
      id: widget.loan?.id ?? newId(),
      title: title,
      principalMinor: principal,
      annualRatePercent: rate,
      termMonths: term,
      loanType: _type,
      startDate: _startDate,
      accountId: _accountId,
      remainingMinor: widget.loan?.remainingMinor ?? principal,
      createdAt: widget.loan?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.loan == null) {
      await store.addLoan(loan);
    } else {
      await store.updateLoan(loan);
    }
    if (mounted) Navigator.of(context).pop();
  }
}
