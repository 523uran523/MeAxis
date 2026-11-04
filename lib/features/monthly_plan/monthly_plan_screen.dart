import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/budget_calculator.dart';
import '../../core/utils/app_utils.dart';
import '../monthly_plan/plan_item_form_screen.dart';
import '../today/today_screen.dart';
import '../../data/models/plan_item.dart';
import '../../state/finance_store.dart';
import '../../state/settings_controller.dart';

class MonthlyPlanScreen extends StatefulWidget {
  const MonthlyPlanScreen({super.key});

  @override
  State<MonthlyPlanScreen> createState() => _MonthlyPlanScreenState();
}

class _MonthlyPlanScreenState extends State<MonthlyPlanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = context.read<FinanceStore>();
      final settings = context.read<SettingsController>();
      if (store.selectedMonthKey.isEmpty) {
        final now = DateTime.now();
        store.loadPlanForMonth(
          '${now.year}-${now.month.toString().padLeft(2, '0')}',
          reserveAnnualMinor: settings.reserveAnnualMinor,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;
    final parts = store.selectedMonthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final monthDate = DateTime(year, month, 1);
    final summary = store.planSummary(store.selectedMonthKey);

    final now = DateTime.now();
    final endOfMonth = DateTime(
      year,
      month + 1,
      1,
    ).subtract(const Duration(days: 1));
    int daysLeft = endOfMonth.difference(now).inDays + 1;
    if (daysLeft < 1) daysLeft = 1;
    final canPerDay = BudgetCalculator.canSpendPerDay(
      remainingToSpend: summary.remainingToSpend,
      upcomingMandatory: 0,
      daysLeft: daysLeft,
    );

    final itemsByKind = <String, List<PlanItem>>{};
    for (final i in store.planItems) {
      itemsByKind.putIfAbsent(i.kind, () => []).add(i);
    }

    final left = <Widget>[
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Свободно к трате',
              style: TextStyle(
                color: colors.label,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatMoney(summary.freeToSpend),
              style: TextStyle(
                color: summary.freeToSpend < 0 ? colors.red : colors.green,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _summaryRow(
              'Ожидаемые доходы',
              summary.plannedIncome,
              colors.green,
            ),
            _summaryRow('Обязательные', summary.mandatoryPlanned, colors.red),
            _summaryRow(
              'Лимиты категорий',
              summary.categoryPlanned,
              colors.orange,
            ),
            _summaryRow('Накопления', summary.savingsPlanned, colors.accent),
            _summaryRow('Резервы', summary.reservePlanned, colors.purple),
            const SizedBox(height: 8),
            _summaryRow(
              'Осталось потратить',
              summary.remainingToSpend,
              colors.label,
            ),
            _summaryRow('Можно в день', canPerDay, colors.accent),
            if (summary.overspent > 0)
              Text(
                'Перерасход: ${formatMoney(summary.overspent)}',
                style: TextStyle(color: colors.red, fontSize: 13),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _actionButtons(context, store),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Добавить лимиты по средним за 6 месяцев',
        onPressed: () => _fillAverageLimits(context, store),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Сохранить как шаблон на каждый месяц',
        icon: CupertinoIcons.square_stack_3d_up,
        onPressed: () => _savePlanTemplate(context, store),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Применить шаблон к этому месяцу',
        icon: CupertinoIcons.arrow_down_doc,
        onPressed: () => _applyPlanTemplate(context, store),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Закрыть месяц / перенести остаток',
        onPressed: () => _closeMonth(context, store),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Добавить резерв (годовая сумма / 12)',
        onPressed: () => _addReserve(context, store),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Баланс, счета и последние операции',
        onPressed: () => Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (_) => const TodayScreen(),
            fullscreenDialog: true,
          ),
        ),
      ),
    ];

    final right = <Widget>[
      _section(
        'Ожидаемые доходы',
        itemsByKind['income'] ?? const [],
        store,
        colors,
      ),
      _section(
        'Обязательные платежи',
        itemsByKind['mandatory'] ?? const [],
        store,
        colors,
      ),
      _section(
        'Лимиты по категориям',
        itemsByKind['categoryLimit'] ?? const [],
        store,
        colors,
      ),
      _section('Накопления', itemsByKind['saving'] ?? const [], store, colors),
      _section('Резервы', itemsByKind['reserve'] ?? const [], store, colors),
      const SizedBox(height: 12),
      SectionLabel('Сверка плана и факта'),
      AppCard(
        child: Column(
          children: [
            _rowFact(
              'Доходы',
              summary.plannedIncome,
              summary.factIncome,
              colors,
            ),
            _rowFact(
              'Обязательные',
              summary.mandatoryPlanned,
              summary.mandatoryFact,
              colors,
            ),
            _rowFact(
              'Категории',
              summary.categoryPlanned,
              summary.categoryFact,
              colors,
            ),
            _rowFact(
              'Накопления',
              summary.savingsPlanned,
              summary.savingsFact,
              colors,
            ),
          ],
        ),
      ),
    ];

    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text('План ${formatMonthDate(monthDate)}'),
        backgroundColor: colors.bar,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.chevron_left),
          onPressed: () =>
              _changeMonth(store, context.read<SettingsController>(), -1),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.chevron_right),
              onPressed: () =>
                  _changeMonth(store, context.read<SettingsController>(), 1),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.add),
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) =>
                      PlanItemFormScreen(monthKey: store.selectedMonthKey),
                  fullscreenDialog: true,
                ),
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: landscape
            ? Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: left,
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: right,
                    ),
                  ),
                ],
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [...left, ...right],
                  ),
                ),
              ),
      ),
    );
  }

  // helpers same as before
  Widget _section(
    String title,
    List<PlanItem> items,
    FinanceStore store,
    AppColors colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(title),
        if (items.isEmpty)
          EmptyState(
            title: title,
            message: 'Нет строк',
            actions: [
              PrimaryButton(
                label: 'Добавить',
                onPressed: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) =>
                        PlanItemFormScreen(monthKey: store.selectedMonthKey),
                    fullscreenDialog: true,
                  ),
                ),
              ),
            ],
          )
        else
          ...items.map((i) {
            final cat = i.categoryId == null
                ? null
                : store.categoryById(i.categoryId!);
            final remain = i.plannedMinor - (i.actualMinor ?? 0);
            final over = remain < 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => PlanItemFormScreen(
                      monthKey: store.selectedMonthKey,
                      item: i,
                    ),
                    fullscreenDialog: true,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            i.title ?? cat?.name ?? i.kind,
                            style: TextStyle(
                              color: colors.label,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'План: ${formatMoney(i.plannedMinor)} · Факт: ${formatMoney(i.actualMinor ?? 0)}',
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(remain.abs()),
                      style: TextStyle(
                        color: over ? colors.red : colors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!store.isChildRestrictedContext)
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        child: Icon(
                          CupertinoIcons.trash,
                          size: 16,
                          color: colors.secondaryLabel,
                        ),
                        onPressed: () async {
                          final ok = await showAppConfirm(
                            context,
                            title: 'Удалить строку плана?',
                            message: 'Строка плана будет удалена.',
                            destructive: true,
                            confirmLabel: 'Удалить',
                          );
                          if (!ok) return;
                          await store.deletePlanItem(i.id);
                        },
                      ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _summaryRow(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            formatMoney(value),
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _rowFact(String label, int planned, int fact, AppColors colors) {
    final remain = planned - fact;
    final over = remain < 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            '${formatMoney(planned)} → ${formatMoney(fact)}',
            style: TextStyle(color: colors.secondaryLabel, fontSize: 12),
          ),
          const SizedBox(width: 8),
          Text(
            formatMoney(remain.abs()),
            style: TextStyle(
              color: over ? colors.red : colors.green,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButtons(BuildContext context, FinanceStore store) {
    return Row(
      children: [
        Expanded(
          child: SecondaryButton(
            label: 'Копировать прошлый месяц',
            onPressed: () async {
              await store.copyPlanFromPrevious();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SecondaryButton(
            label: 'Перенести остаток',
            onPressed: () async {
              await store.rolloverRemaining();
              if (context.mounted) {
                await showAppAlert(
                  context,
                  title: 'Готово',
                  message: 'Остаток перенесён в следующий месяц',
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Future<void> _savePlanTemplate(
    BuildContext context,
    FinanceStore store,
  ) async {
    if (store.planItems.isEmpty) {
      await showAppAlert(
        context,
        title: 'Шаблон не создан',
        message: 'Сначала добавьте строки плана на этот месяц.',
      );
      return;
    }
    final ok = await showAppConfirm(
      context,
      title: 'Сохранить как шаблон?',
      message:
          'Строки этого месяца будут автоматически применяться к каждому '
          'новому месяцу.',
    );
    if (!ok) return;
    await store.savePlanTemplate();
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Готово',
        message: 'Бюджет сохранён как шаблон и будет применяться к каждому '
            'новому месяцу.',
      );
    }
  }

  Future<void> _applyPlanTemplate(
    BuildContext context,
    FinanceStore store,
  ) async {
    final added = await store.applyPlanTemplate();
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Готово',
        message: added == 0
            ? 'Шаблон пуст или все строки уже есть в этом месяце.'
            : 'Добавлено строк из шаблона: $added',
      );
    }
  }

  Future<void> _fillAverageLimits(
    BuildContext context,
    FinanceStore store,
  ) async {
    final averages = store.averageExpenseByCategory(monthsBack: 6);
    final existing = store.planItems
        .where(
          (item) => item.kind == 'categoryLimit' && item.categoryId != null,
        )
        .map((item) => item.categoryId!)
        .toSet();
    int added = 0;
    for (final entry in averages.entries) {
      if (entry.key == 'uncategorized') continue;
      if (entry.value <= 0) continue;
      if (existing.contains(entry.key)) continue;
      final cat = store.categoryById(entry.key);
      if (cat == null) continue;
      await store.addPlanItem(
        PlanItem(
          id: newId(),
          monthKey: store.selectedMonthKey,
          kind: 'categoryLimit',
          categoryId: entry.key,
          title: cat.name,
          plannedMinor: entry.value,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      added++;
    }
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Готово',
        message: added == 0
            ? 'Новых лимитов не добавлено (уже есть или нет данных)'
            : 'Добавлено лимитов: $added',
      );
    }
  }

  Future<void> _closeMonth(BuildContext context, FinanceStore store) async {
    final summary = store.planSummary(store.selectedMonthKey);
    final ok = await showAppConfirm(
      context,
      title: 'Закрыть месяц?',
      message:
          'Свободно: ${formatMoney(summary.freeToSpend)}, '
          'остаток: ${formatMoney(summary.remainingToSpend)}. '
          'Остаток будет перенесён в следующий месяц.',
    );
    if (!ok) return;
    await store.rolloverRemaining();
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Месяц закрыт',
        message: 'План следующего месяца подготовлен',
      );
    }
  }

  Future<void> _addReserve(BuildContext context, FinanceStore store) async {
    final controller = TextEditingController();
    final annualText = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Годовая сумма резерва'),
        content: CupertinoTextField(
          controller: controller,
          placeholder: 'Например, 120000',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('Отмена'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Создать'),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (annualText == null) return;
    final annual = parseMoneyToMinor(annualText);
    if (annual <= 0) return;
    final settings = context.read<SettingsController>();
    await settings.setReserveAnnual(annual);
    await store.loadPlanForMonth(
      store.selectedMonthKey,
      reserveAnnualMinor: annual,
    );
    if (context.mounted) {
      await showAppAlert(
        context,
        title: 'Готово',
        message:
            'Резерв ${formatMoney((annual / 12).round())} будет добавляться автоматически в каждый месяц',
      );
    }
  }

  void _changeMonth(
    FinanceStore store,
    SettingsController settings,
    int delta,
  ) {
    final parts = store.selectedMonthKey.split('-');
    var y = int.parse(parts[0]);
    var m = int.parse(parts[1]) + delta;
    while (m < 1) {
      m += 12;
      y -= 1;
    }
    while (m > 12) {
      m -= 12;
      y += 1;
    }
    store.loadPlanForMonth(
      '$y-${m.toString().padLeft(2, '0')}',
      reserveAnnualMinor: settings.reserveAnnualMinor,
    );
  }

  String formatMonthDate(DateTime d) {
    return formatFullDate(d).split(' ').sublist(1).join(' '); // "month year"
  }
}
