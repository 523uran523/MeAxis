import 'package:flutter/widgets.dart' show BuildContext;

import '../../l10n/app_localizations.dart';

/// Что именно создаёт шаблон.
enum TemplateKind { solo, family }

/// Запись шаблона: список шагов, которые применяются к базе.
///
/// Шаблон — это данные, а не код: один апплаер умеет применить любой шаблон,
/// поэтому новый сценарий не требует правок в UI.
class TemplateDefinition {
  const TemplateDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    this.steps = const <TemplateStep>[],
    this.requiresFamily = false,
  });

  final String id;
  final String title;
  final String description;
  final TemplateKind kind;

  /// Показывать ли только в семейном режиме.
  final bool requiresFamily;

  final List<TemplateStep> steps;
}

/// Один шаг применения шаблона.
class TemplateStep {
  const TemplateStep({
    required this.kind,
    required this.title,
    this.subtitle,
    this.amountMinor,
    this.period,
    this.targetCount = 1,
    this.unit = 'times',
    this.repeatDays,
    this.memberSlot,
    this.ownerSlot,
    this.isSubscription = false,
    this.cancelBeforeDays,
    this.annualRatePercent,
    this.termMonths,
    this.loanType,
  });

  final TemplateStepKind kind;
  final String title;
  final String? subtitle;
  final int? amountMinor;
  final String? period;
  final int targetCount;
  final String unit;

  /// Повтор каждые N дней (для задач и платежей).
  final int? repeatDays;

  /// Какой участник подставляется: `self`, `partner`, `child`.
  final String? memberSlot;

  /// Чьим будет элемент (бюджет/счёт/цель/долг): `self`, `partner`, `child`.
  ///
  /// Без него семейный шаблон пишет общий элемент, с ним — личный,
  /// например карманный лимит ребёнка.
  final String? ownerSlot;

  /// Регулярный платёж — это подписка, а не обычный счёт.
  final bool isSubscription;

  /// За сколько дней напомнить об отмене подписки.
  final int? cancelBeforeDays;

  /// Годовая ставка кредита, %.
  final double? annualRatePercent;

  /// Срок кредита в месяцах.
  final int? termMonths;

  /// Тип кредита: `annuity` или `differentiated`.
  final String? loanType;
}

enum TemplateStepKind {
  task,
  event,
  habit,
  list,
  budget,
  account,
  goal,
  recurring,
  debt,
  loan,
}

extension TemplateStepKindLabel on TemplateStepKind {
  String get label => switch (this) {
    TemplateStepKind.task => 'Задача',
    TemplateStepKind.event => 'Событие',
    TemplateStepKind.habit => 'Привычка',
    TemplateStepKind.list => 'Список',
    TemplateStepKind.budget => 'Бюджет',
    TemplateStepKind.account => 'Счёт',
    TemplateStepKind.goal => 'Цель',
    TemplateStepKind.recurring => 'Регулярный платёж',
    TemplateStepKind.debt => 'Долг',
    TemplateStepKind.loan => 'Кредит',
  };
}

extension TemplateKindLabel on TemplateKind {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      TemplateKind.solo => l10n.tplKindSolo,
      TemplateKind.family => l10n.tplKindFamily,
    };
  }
}

/// Результат применения шаблона: что создано и что можно откатить.
class TemplateApplyResult {
  const TemplateApplyResult({
    required this.templateId,
    required this.created,
    this.skipped = const <String>[],
  });

  final String templateId;
  final List<TemplateCreatedRow> created;
  final List<String> skipped;

  int get createdCount => created.length;

  bool get isEmpty => created.isEmpty;
}

/// Одна созданная строка: таблица + id, чтобы откат удалил ровно её.
class TemplateCreatedRow {
  const TemplateCreatedRow({
    required this.table,
    required this.id,
  });

  final String table;
  final String id;
}
