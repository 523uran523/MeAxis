import '../../l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../data/models/category.dart';
import '../../state/finance_store.dart';
import '../categories/category_form_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  CategoryType _type = CategoryType.expense;
  bool _showArchive = false;

  Future<void> _openForm([Category? category]) {
    return Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CategoryFormScreen(category: category),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    final colors = context.colors;

    if (store.categories.isEmpty) {
      return CupertinoPageScaffold(
        backgroundColor: colors.background,
        navigationBar:  CupertinoNavigationBar(middle: Text(AppLocalizations.of(context)!.navCategories)),
        child: SafeArea(
          child: Center(
            child: EmptyState(
              title: AppLocalizations.of(context)!.categoriesEmpty,
              message: AppLocalizations.of(context)!.categoriesAddFirstDesc,
              tip: AppLocalizations.of(context)!.categoriesArchiveCanBeRestored,
              actions: [
                PrimaryButton(
                  label: AppLocalizations.of(context)!.categoriesAddCategory,
                  onPressed: () => _openForm(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final archivedCount = store.categories.where((c) => c.isArchived).length;
    final visible = store.categories
        .where((c) => c.type == _type)
        .where((c) => _showArchive || !c.isArchived)
        .toList();

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle:  Text(AppLocalizations.of(context)!.navCategories),
        backgroundColor: colors.bar,
        trailing: Semantics(
          button: true,
          label: AppLocalizations.of(context)!.categoriesAddCategory,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _openForm(),
            child:  Icon(CupertinoIcons.add),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            AppSegmented<CategoryType>(
              values:  [CategoryType.expense, CategoryType.income],
              selected: _type,
              labelOf: (value) =>
                  value == CategoryType.expense ? AppLocalizations.of(context)!.dashboardExpenseLabel : AppLocalizations.of(context)!.dashboardIncomeLabel,
              onChanged: (value) => setState(() => _type = value),
            ),
             SizedBox(height: AppSpacing.sm),
            Expanded(
              child: ListView(
                padding:  EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  if (visible.isEmpty)
                    EmptyState(
                      title: AppLocalizations.of(context)!.emptyGroup,
                      message: _showArchive
                          ? AppLocalizations.of(context)!.categoriesGroupEmpty
                          : AppLocalizations.of(context)!.categoriesActiveNoneSeeArchive,
                      actions: [
                        if (!_showArchive && archivedCount > 0)
                          PrimaryButton(
                            label: AppLocalizations.of(context)!.categoriesShowArchive,
                            onPressed: () =>
                                setState(() => _showArchive = true),
                          )
                        else
                          PrimaryButton(
                            label: AppLocalizations.of(context)!.categoriesAddCategory,
                            onPressed: () => _openForm(),
                          ),
                      ],
                    )
                  else
                    AppSection(
                      title: _type == CategoryType.expense
                          ? AppLocalizations.of(context)!.categoriesExpenseGroup
                          : AppLocalizations.of(context)!.categoriesIncomeGroup,
                      margin: EdgeInsets.zero,
                      children: [
                        for (final category in visible)
                          AppListTile(
                            title: category.name,
                            subtitle: category.isArchived
                                ? AppLocalizations.of(context)!.membersInArchive
                                : (category.isDefault
                                      ? AppLocalizations.of(context)!.defaultCategoryLabel
                                      : null),
                            leading: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Color(category.color),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.chip - 1,
                                ),
                              ),
                              child: Icon(
                                _categoryIcon(category.icon),
                                size: 16,
                                color:  Color(0xFFFFFFFF),
                              ),
                            ),
                            showChevron: false,
                            trailing: Semantics(
                              button: true,
                              label: 'Действия с категорией ${category.name}',
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize:  Size(32, 32),
                                onPressed: () =>
                                    _showActions(store, category),
                                child: Icon(
                                  CupertinoIcons.ellipsis,
                                  size: 16,
                                  color: colors.tertiaryLabel,
                                ),
                              ),
                            ),
                            onTap: () => _openForm(category),
                          ),
                      ],
                    ),
                  if (archivedCount > 0) ...[
                     SizedBox(height: AppSpacing.md),
                    SecondaryButton(
                      label: _showArchive
                          ? AppLocalizations.of(context)!.commonHideArchive
                          : 'Показать архив ($archivedCount)',
                      icon: _showArchive
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.archivebox,
                      onPressed: () =>
                          setState(() => _showArchive = !_showArchive),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showActions(FinanceStore store, Category category) async {
    final actions = <String, Future<void> Function()>{
      AppLocalizations.of(context)!.commonEdit: () => _openForm(category),
      if (category.isArchived)
        AppLocalizations.of(context)!.commonRestore: () => store.archiveCategory(category.id, false)
      else if (!category.isDefault)
        AppLocalizations.of(context)!.commonArchive: () => store.archiveCategory(category.id, true),
    };

    final choice = await showAppActionSheet<String>(
      context,
      title: category.name,
      options: actions.keys.toList(),
      labelOf: (value) => value,
    );
    if (choice == null) return;
    await actions[choice]!.call();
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
