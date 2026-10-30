import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/category.dart';
import '../categories/category_form_screen.dart';
import '../../state/finance_store.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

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
        child: store.categories.isEmpty
            ? Center(
                child: EmptyState(
                  title: 'Нет категорий',
                  message: 'Добавьте первую категорию',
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
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SectionLabel('Расходы'),
                  ...store.categoriesByType(CategoryType.expense).map((c) => _row(
                      context, store, c)),
                  SectionLabel('Доходы'),
                  ...store.categoriesByType(CategoryType.income).map((c) => _row(
                      context, store, c)),
                ],
              ),
      ),
    );
  }

  Widget _row(BuildContext context, FinanceStore store, Category c) {
    final colors = context.colors;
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
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(c.name)),
            if (c.isDefault)
              Text('по умолчанию',
                  style: TextStyle(
                      color: colors.tertiaryLabel, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
