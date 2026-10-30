import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/category.dart';
import '../categories/category_form_screen.dart';
import '../../state/finance_store.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  bool _showArchive = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (store.categories.isEmpty) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar: CupertinoNavigationBar(
          middle: const Text('Категории'),
          backgroundColor: colors.bar,
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            child: const Icon(CupertinoIcons.add),
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => const CategoryFormScreen(),
                fullscreenDialog: true,
              ),
            ),
          ),
        ),
        child: SafeArea(
          child: Center(
            child: EmptyState(
              title: 'Нет категорий',
              message: 'Добавьте первую категорию',
              tip: 'Категории можно архивировать и восстанавливать.',
              actions: [
                PrimaryButton(
                  label: 'Добавить категорию',
                  onPressed: () => Navigator.of(context).push(
                    CupertinoPageRoute(
                      builder: (_) => const CategoryFormScreen(),
                      fullscreenDialog: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final archivedCount = store.categories.where((c) => c.isArchived).length;
    List<Category> of(CategoryType t) {
      final base = store.categories.where((c) => c.type == t);
      if (_showArchive) return base.toList();
      return base.where((c) => !c.isArchived).toList();
    }

    final expense = of(CategoryType.expense);
    final income = of(CategoryType.income);

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Категории'),
        backgroundColor: colors.bar,
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.add),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => const CategoryFormScreen(),
              fullscreenDialog: true,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionLabel('Расходы'),
            if (expense.isEmpty)
              AppCard(
                child: Text(
                  'Нет данных',
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              )
            else
              ...expense.map((c) => _row(context, store, colors, c)),
            SectionLabel('Доходы'),
            if (income.isEmpty)
              AppCard(
                child: Text(
                  'Нет данных',
                  style: TextStyle(color: colors.secondaryLabel),
                ),
              )
            else
              ...income.map((c) => _row(context, store, colors, c)),
            if (archivedCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: CupertinoButton(
                  onPressed: () => setState(() => _showArchive = !_showArchive),
                  child: Text(
                    _showArchive
                        ? 'Скрыть архив'
                        : 'Показать архив ($archivedCount)',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    FinanceStore store,
    AppColors colors,
    Category c,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          CupertinoPageRoute(
            builder: (_) => CategoryFormScreen(category: c),
            fullscreenDialog: true,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color(c.color),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Icon(
                  _categoryIcon(c.icon),
                  size: 16,
                  color: CupertinoColors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(c.name)),
            if (c.isArchived)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.separator,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Архив',
                  style: TextStyle(color: colors.secondaryLabel, fontSize: 11),
                ),
              ),
            if (c.isDefault)
              Text(
                'По умолчанию',
                style: TextStyle(color: colors.tertiaryLabel, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _categoryIcon(int code) {
  switch (code) {
    case 0xf616:
      return CupertinoIcons.creditcard;
    case 0xf8e3:
      return CupertinoIcons.house_alt;
    case 0xf8e9:
      return CupertinoIcons.money_dollar;
    case 0xf5b0:
      return CupertinoIcons.calendar;
    case 0xf5c7:
      return CupertinoIcons.chart_pie;
    case 0xf8ca:
      return CupertinoIcons.compass;
    case 0xf647:
      return CupertinoIcons.ellipsis_circle;
    default:
      return CupertinoIcons.tag;
  }
}
