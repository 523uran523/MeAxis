import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/utils/app_utils.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../state/finance_store.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.transaction});

  final FinanceTransaction? transaction;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _tagsController;
  late TransactionType _type;
  late DateTime _date;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String? _memberId;
  String? _receiptPath;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _amountController = TextEditingController(
        text: t == null ? '' : (t.amountMinor / 100.0).toStringAsFixed(2));
    _noteController = TextEditingController(text: t?.note ?? '');
    _tagsController = TextEditingController(text: t == null ? '' : t.tags.join(', '));
    _type = t?.type ?? TransactionType.expense;
    _date = t?.date ?? DateTime.now();
    _accountId = t?.accountId;
    _toAccountId = t?.toAccountId;
    _categoryId = t?.categoryId;
    _memberId = t?.memberId;
    _receiptPath = t?.receiptPath;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (_accountId == null && store.activeAccounts.isNotEmpty) {
      _accountId = store.activeAccounts.first.id;
    }
    if (_toAccountId == null && store.activeAccounts.length > 1) {
      _toAccountId = store.activeAccounts
          .firstWhere((a) => a.id != _accountId,
              orElse: () => store.activeAccounts.first)
          .id;
    }

    final cats = store.categories.where((c) {
      if (c.isArchived) return false;
      if (_type == TransactionType.income) return c.type == CategoryType.income;
      if (_type == TransactionType.expense)
        return c.type == CategoryType.expense;
      return false;
    }).toList();

    if (_categoryId == null && cats.isNotEmpty) {
      _categoryId = cats.first.id;
    }

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.transaction == null
            ? 'Новая операция'
            : 'Редактировать'),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(8),
                  child: CupertinoSlidingSegmentedControl<TransactionType>(
                    groupValue: _type,
                    onValueChanged: (v) {
                      if (v != null) setState(() => _type = v);
                    },
                    children: const {
                      TransactionType.expense: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          child: Text('Расход')),
                      TransactionType.income: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          child: Text('Доход')),
                      TransactionType.transfer: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          child: Text('Перевод')),
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _amountController,
                    placeholder: 'Сумма',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Повторить последнюю операцию',
                  onPressed: () {
                    if (store.transactions.isEmpty) return;
                    final last = store.transactions.first;
                    setState(() {
                      _type = last.type;
                      _amountController.text =
                          (last.amountMinor / 100.0).toStringAsFixed(2);
                      _accountId = last.accountId;
                      _categoryId = last.categoryId;
                      _memberId = last.memberId;
                      _noteController.text = last.note ?? '';
                      _date = DateTime.now();
                    });
                  },
                ),
                _chipRow(
                  items: store.activeAccounts,
                  selectedId: _accountId,
                  labelOf: (a) => a.name,
                  onSelect: (id) {
                    setState(() => _accountId = id);
                    if (_categoryId == null) {
                      try {
                        final last = store.transactions
                            .firstWhere((t) => t.accountId == id && t.categoryId != null);
                        setState(() => _categoryId = last.categoryId);
                      } catch (_) {}
                    }
                  },
                ),
                if (_type == TransactionType.transfer) ...[
                  const SizedBox(height: 12),
                  SectionLabel('Куда'),
                  _chipRow(
                    items: store.activeAccounts,
                    selectedId: _toAccountId,
                    labelOf: (a) => a.name,
                    onSelect: (id) => setState(() => _toAccountId = id),
                  ),
                ],
                if (_type != TransactionType.transfer) ...[
                  const SizedBox(height: 12),
                  SectionLabel('Категория'),
                  _chipRow(
                    items: cats,
                    selectedId: _categoryId,
                    labelOf: (c) => c.name,
                    onSelect: (id) => setState(() => _categoryId = id),
                  ),
                  if (store.members.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SectionLabel('Участник'),
                    _chipRow(
                      items: store.members,
                      selectedId: _memberId,
                      labelOf: (m) => m.name,
                      onSelect: (id) => setState(() => _memberId = id),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _noteController,
                    placeholder: 'Заметка',
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoTextField(
                    controller: _tagsController,
                    placeholder: 'Теги через запятую',
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: const BoxDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(CupertinoIcons.photo, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Чек')),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            child: Text(_receiptPath == null ? 'Прикрепить' : 'Заменить'),
                            onPressed: _pickReceipt,
                          ),
                          if (_receiptPath != null)
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              child: const Icon(CupertinoIcons.trash, size: 18),
                              onPressed: () {
                                if (_receiptPath != null) {
                                  try {
                                    File(_receiptPath!).deleteSync();
                                  } catch (_) {}
                                }
                                setState(() => _receiptPath = null);
                              },
                            ),
                        ],
                      ),
                      if (_receiptPath != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_receiptPath!),
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Text('Фото недоступно'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Разбить чек по категориям',
                  onPressed: () => _splitReceipt(store),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.calendar, size: 18),
                        const SizedBox(width: 8),
                        Text(formatFullDate(_date)),
                      ],
                    ),
                    onPressed: _pickDate,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipRow<T>({
    required List<T> items,
    required String? selectedId,
    required String Function(T) labelOf,
    required void Function(String) onSelect,
  }) {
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
              color: selected ? context.colors.accent : context.colors.cardElevated,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              labelOf(item),
              style: TextStyle(
                color: selected
                    ? const Color(0xFFFFFFFF)
                    : context.colors.label,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _pickDate() {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: context.colors.card,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _date,
          onDateTimeChanged: (d) => setState(() => _date = d),
        ),
      ),
    );
  }

  Future<void> _splitReceipt(FinanceStore store) async {
    final cats = store.categories
        .where((c) => !c.isArchived && (c.type == (_type == TransactionType.income ? CategoryType.income : CategoryType.expense)))
        .toList();
    if (cats.isEmpty) {
      await showAppAlert(context, title: 'Нет категорий');
      return;
    }
    final rows = <_SplitRow>[
      _SplitRow(category: cats.first.id),
    ];
    final result = await showCupertinoModalPopup<List<({String categoryId, int amountMinor})>>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(builder: (context, setSheetState) {
          return CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: const Text('Разбиение чека'),
              leading: CupertinoButton(
                padding: EdgeInsets.zero,
                child: const Text('Отмена'),
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
              trailing: CupertinoButton(
                padding: EdgeInsets.zero,
                child: const Text('Готово'),
                onPressed: () {
                  final out = <({String categoryId, int amountMinor})>[];
                  for (final r in rows) {
                    final a = parseMoneyToMinor(r.amount.text);
                    if (a > 0) out.add((categoryId: r.category, amountMinor: a));
                  }
                  Navigator.of(sheetContext).pop(out);
                },
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ...rows.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: CupertinoTextField(
                                controller: r.amount,
                                placeholder: 'Сумма',
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: const BoxDecoration(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                child: Text(
                                  cats
                                      .firstWhere((c) => c.id == r.category)
                                      .name,
                                  style: TextStyle(color: context.colors.label),
                                ),
                                onPressed: () async {
                                  final picked = await showCupertinoModalPopup<String>(
                                    context: context,
                                    builder: (_) => CupertinoActionSheet(
                                      title: const Text('Категория'),
                                      actions: cats
                                          .map((c) =>
                                              CupertinoActionSheetAction(
                                                child: Text(c.name),
                                                onPressed: () =>
                                                    Navigator.pop(context, c.id),
                                              ))
                                          .toList(),
                                      cancelButton:
                                          CupertinoActionSheetAction(
                                        child: const Text('Отмена'),
                                        onPressed: () =>
                                            Navigator.pop(context),
                                      ),
                                    ),
                                  );
                                  if (picked != null) {
                                    setSheetState(() => r.category = picked);
                                  }
                                },
                              ),
                            ),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              child: const Icon(CupertinoIcons.trash,
                                  size: 18),
                              onPressed: () {
                                setSheetState(() => rows.remove(r));
                              },
                            ),
                          ],
                        ),
                      )),
                  SecondaryButton(
                    label: 'Добавить строку',
                    onPressed: () {
                      setSheetState(() {
                        rows.add(_SplitRow(category: cats.first.id));
                      });
                    },
                  ),
                ],
              ),
            ),
          );
        });
      },
    );

    if (result == null || result.isEmpty) return;
    if (_accountId == null) {
      await showAppAlert(context, title: 'Выберите счёт');
      return;
    }
    final now = DateTime.now();
    for (final line in result) {
      final tx = FinanceTransaction(
        id: newId(),
        type: _type,
        amountMinor: line.amountMinor,
        accountId: _accountId!,
        categoryId: line.categoryId,
        date: _date,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        tags: const ['split'],
        createdAt: now,
        updatedAt: now,
      );
      await store.addTransaction(tx);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    try {
      final baseDir = await getApplicationDocumentsDirectory();
      final receiptDir = Directory(p.join(baseDir.path, 'receipts'));
      if (!receiptDir.existsSync()) receiptDir.createSync(recursive: true);
      final ext = p.extension(picked.path);
      final newPath = p.join(receiptDir.path, '${newId()}$ext');
      await File(picked.path).copy(newPath);
      if (_receiptPath != null) {
        try {
          File(_receiptPath!).deleteSync();
        } catch (_) {}
      }
      setState(() => _receiptPath = newPath);
    } catch (e) {
      if (mounted) {
        await showAppAlert(context, title: 'Ошибка', message: e.toString());
      }
    }
  }

  Future<void> _save(FinanceStore store) async {
    final amount = parseMoneyToMinor(_amountController.text);
    if (amount <= 0) {
      await showAppAlert(context, title: 'Введите сумму');
      return;
    }
    if (_accountId == null) {
      await showAppAlert(context, title: 'Выберите счёт');
      return;
    }
    if (_type == TransactionType.transfer && _toAccountId == _accountId) {
      await showAppAlert(context, title: 'Счёт отправителя и получателя должны различаться');
      return;
    }
    if (_type != TransactionType.transfer && _categoryId == null) {
      await showAppAlert(context, title: 'Выберите категорию');
      return;
    }
    final now = DateTime.now();
    final tags = _tagsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final tx = FinanceTransaction(
      id: widget.transaction?.id ?? newId(),
      type: _type,
      amountMinor: amount,
      accountId: _accountId!,
      toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      memberId: _memberId,
      date: _date,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      receiptPath: _receiptPath,
      tags: tags.isEmpty ? (widget.transaction?.tags ?? const []) : tags,
      createdAt: widget.transaction?.createdAt ?? now,
      updatedAt: now,
    );
    if (widget.transaction == null) {
      await store.addTransaction(tx);
    } else {
      await store.updateTransaction(tx);
    }
    if (mounted) Navigator.of(context).pop();
  }
}

class _SplitRow {
  _SplitRow({required this.category}) : amount = TextEditingController();
  final TextEditingController amount;
  String category;
}
