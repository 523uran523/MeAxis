import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/theme/app_theme.dart';
import '../../app/ui.dart';
import '../../core/app_mode.dart';
import '../../core/templates/template_applier.dart';
import '../../core/templates/template_models.dart';
import '../../core/templates/template_registry.dart';
import '../../state/finance_store.dart';
import '../../state/focus_store.dart';
import '../../state/lists_store.dart';
import '../../state/settings_controller.dart';
import '../../l10n/app_localizations.dart';

/// Готовые наборы данных: «Мой день», «Семейный котёл», «Покупки».
///
/// Шаблон создаёт строки детерминированными id, поэтому повторное применение
/// не плодит дубли, а «Отменить» удаляет ровно созданное.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  TemplateKind _kind = TemplateKind.solo;
  bool _busy = false;
  TemplateApplyResult? _lastApplied;

  Future<void> _apply(TemplateDefinition template) async {
    final ok = await showAppConfirm(
      context,
      title: 'Применить «${template.title}»?',
      message:
          '${template.description}\n\n'
          'Создастся ${template.steps.length} элементов. '
          'Повторное применение ничего не задублирует.',
      confirmLabel: AppLocalizations.of(context)!.templatesApply,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final db = context.read<Database>();
    final settings = context.read<SettingsController>();
    final applier = TemplateApplier(db, settings: settings);
    final result = await applier.apply(template);
    await _reloadStores();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _lastApplied = result;
    });
    await showAppAlert(
      context,
      title: result.isEmpty ? AppLocalizations.of(context)!.templatesAlreadyApplied : AppLocalizations.of(context)!.templatesDone,
      message: result.isEmpty
          ? AppLocalizations.of(context)!.templatesAllExist
          : 'Создано ${result.createdCount} из ${template.steps.length}.',
    );
  }

  Future<void> _rollback() async {
    final applied = _lastApplied;
    if (applied == null || applied.isEmpty) return;
    final ok = await showAppConfirm(
      context,
      title: 'Отменить применение?',
      message: 'Будут удалены только элементы, созданные этим шаблоном.',
      confirmLabel: AppLocalizations.of(context)!.templatesCancelBtn,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final db = context.read<Database>();
    final settings = context.read<SettingsController>();
    await TemplateApplier(db, settings: settings).rollback(applied);
    await _reloadStores();
    if (!mounted) return;
    setState(() => _lastApplied = null);
  }

  Future<void> _reloadStores() async {
    await context.read<FinanceStore>().load();
    await context.read<FocusStore>().load();
    await context.read<ListsStore>().load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final settings = context.watch<SettingsController>();
    final family = settings.appMode != AppMode.solo;
    final templates = templatesFor(family: family)
        .where((t) => t.kind == _kind)
        .toList(growable: false);
    final applied = _lastApplied;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(AppLocalizations.of(context)!.templatesTitle),
        backgroundColor: colors.bar,
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: AppSpacing.page,
              children: [
                AppSegmented<TemplateKind>(
                  values: family
                      ? TemplateKind.values
                      : const <TemplateKind>[TemplateKind.solo],
                  selected: _kind,
                  labelOf: (kind) => kind.label(context),
                  onChanged: (kind) => setState(() => _kind = kind),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: Center(child: CupertinoActivityIndicator()),
                  ),
                AppSection(
                  title: 'Готовые наборы',
                  footer:
                      'Шаблон создаёт задачи, привычки, списки и бюджеты. '
                      'Его можно применить повторно — дубли не появятся.',
                  children: [
                    for (final template in templates)
                      AppListTile(
                        icon: _iconOf(template.kind),
                        iconColor: template.kind == TemplateKind.family
                            ? colors.purple
                            : colors.accent,
                        title: template.title,
                        subtitle: template.description,
                        info: '${template.steps.length}',
                        onTap: _busy ? null : () => _apply(template),
                      ),
                  ],
                ),
                if (applied != null && !applied.isEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SecondaryButton(
                    label: AppLocalizations.of(context)!.templatesUndoLast,
                    icon: CupertinoIcons.arrow_uturn_left,
                    destructive: true,
                    onPressed: _busy ? null : _rollback,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconOf(TemplateKind kind) => switch (kind) {
    TemplateKind.solo => CupertinoIcons.person,
    TemplateKind.family => CupertinoIcons.person_2,
  };
}
