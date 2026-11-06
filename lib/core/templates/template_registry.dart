import 'template_models.dart';

/// Реестр шаблонов: 12 сценариев соло и семьи.
///
/// Шаблоны держат только данные — применение и откат делает
/// `TemplateApplier`. Так новый сценарий добавляется одной записью.
const List<TemplateDefinition> kTemplates = <TemplateDefinition>[
  // --- соло ---
  TemplateDefinition(
    id: 'solo_day',
    title: 'Мой день',
    description: 'Утро, работа, вечер: базовый ритм одного человека.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Зарядка',
        targetCount: 15,
        period: 'day',
        unit: 'minutes',
      ),
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Вода',
        targetCount: 8,
        period: 'day',
        unit: 'times',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'План на день',
        subtitle: '5 минут утром',
        repeatDays: 1,
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Итоги дня',
        subtitle: 'Что получилось, что перенести',
        repeatDays: 1,
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_money',
    title: 'Деньги под контролем',
    description: 'Счёт, бюджет на месяц и регулярные расходы.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.account,
        title: 'Основная карта',
        amountMinor: 0,
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Продукты',
        amountMinor: 3000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Транспорт',
        amountMinor: 500000,
      ),
      TemplateStep(
        kind: TemplateStepKind.recurring,
        title: 'Подписки',
        amountMinor: 50000,
        period: 'month',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_health',
    title: 'Здоровье',
    description: 'Спорт, сон и вода — три привычки, которые держат форму.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Спорт',
        targetCount: 3,
        period: 'week',
      ),
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Сон 8 часов',
        targetCount: 1,
        period: 'day',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Записаться к врачу',
        subtitle: 'Раз в полгода',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_study',
    title: 'Учёба',
    description: 'Регулярные занятия и одна большая цель.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Занятия',
        targetCount: 5,
        period: 'week',
        unit: 'minutes',
      ),
      TemplateStep(
        kind: TemplateStepKind.goal,
        title: 'Дочитать курс',
        amountMinor: 1000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Что изучить',
        subtitle: 'Темы и книги',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_trip',
    title: 'Поездка',
    description: 'Сборы, бюджет и чек-лист перед выездом.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Собрать чемодан',
        subtitle: 'Документы, зарядки, одежда',
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Поездка',
        amountMinor: 5000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.event,
        title: 'Отпуск',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_week',
    title: 'Неделя',
    description: 'Планирование недели и уборка в выходной.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Планы на неделю',
        repeatDays: 7,
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Уборка',
        repeatDays: 7,
      ),
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Разбор почты',
        targetCount: 5,
        period: 'week',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_sport',
    title: 'Спортивный режим',
    description: 'Тренировки, растяжка и контроль веса.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Тренировка',
        targetCount: 4,
        period: 'week',
        unit: 'minutes',
      ),
      TemplateStep(
        kind: TemplateStepKind.habit,
        title: 'Растяжка',
        targetCount: 10,
        period: 'day',
        unit: 'minutes',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Взвеситься',
        repeatDays: 7,
      ),
    ],
  ),
  TemplateDefinition(
    id: 'solo_home',
    title: 'Дом',
    description: 'Домашние дела по кругу, без авралов.',
    kind: TemplateKind.solo,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Домашние дела',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Полить цветы',
        repeatDays: 3,
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Вынести мусор',
        repeatDays: 2,
      ),
    ],
  ),
  // --- семья ---
  TemplateDefinition(
    id: 'family_pot',
    title: 'Семейный котёл',
    description: 'Общий счёт и бюджеты, которые видят все.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.account,
        title: 'Общий счёт',
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Продукты',
        amountMinor: 4000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Дом',
        amountMinor: 1500000,
      ),
    ],
  ),
  TemplateDefinition(
    id: 'family_chores',
    title: 'Дела по дому',
    description: 'Домашние обязанности с ротацией исполнителей.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Посуда',
        repeatDays: 1,
        memberSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Пылесос',
        repeatDays: 7,
        memberSlot: 'partner',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Мусор',
        repeatDays: 2,
        memberSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Уборка по комнатам',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'family_shopping',
    title: 'Покупки',
    description: 'Общий список, куда пишет вся семья.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Продукты',
        subtitle: 'Общий список покупок',
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Хочу купить',
        subtitle: 'Пожелания на подарки',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'family_goal',
    title: 'Семейная цель',
    description: 'Копим вместе: цель, счёт и регулярный взнос.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.goal,
        title: 'Общая цель',
        amountMinor: 10000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.account,
        title: 'Копилка',
      ),
      TemplateStep(
        kind: TemplateStepKind.recurring,
        title: 'Взнос в копилку',
        amountMinor: 1000000,
        period: 'month',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'family_kid_pocket',
    title: 'Карманные ребёнку',
    description:
        'Личный лимит на месяц, дела-заработки и правило начислений.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Карманные',
        subtitle: 'Личный лимит ребёнка',
        amountMinor: 200000,
        ownerSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Помыть посуду',
        subtitle: 'Заработать карманные',
        memberSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Убрать в своей комнате',
        memberSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Вынести мусор',
        repeatDays: 2,
        memberSlot: 'child',
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Правила карманных',
        subtitle: 'Сколько платим за какое дело',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'family_settle',
    title: 'Кто кому должен',
    description:
        'Взаимные долги участников и сводка расчётов на экране «Долги».',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.debt,
        title: 'За общие продукты',
        amountMinor: 150000,
        ownerSlot: 'partner',
        memberSlot: 'self',
      ),
      TemplateStep(
        kind: TemplateStepKind.debt,
        title: 'Билеты на выходные',
        amountMinor: 100000,
        ownerSlot: 'self',
        memberSlot: 'partner',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'home_birthday',
    title: 'День рождения',
    description: 'Событие, три задачи подготовки, бюджет подарка и вишлист.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.event,
        title: 'День рождения',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Купить подарок',
        memberSlot: 'partner',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Заказать торт',
        memberSlot: 'self',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Пригласить гостей',
      ),
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Подарок и праздник',
        amountMinor: 500000,
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Вишлист',
        subtitle: 'Что хочется имениннику',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'home_trip',
    title: 'Поездка вдвоём',
    description: 'Бюджет, packing list и четыре задачи сборов.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.budget,
        title: 'Поездка',
        amountMinor: 8000000,
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Packing list',
        subtitle: 'Документы, одежда, аптечка',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Купить билеты',
        memberSlot: 'self',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Забронировать жильё',
        memberSlot: 'partner',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Оформить страховку',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Собрать чемоданы',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'home_subscriptions',
    title: 'Учёт подписок',
    description:
        'Все подписки дома: рекурренты с отменой + задачи контроля + список документов.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.recurring,
        title: 'Стриминг',
        amountMinor: 30000,
        period: 'month',
        isSubscription: true,
        cancelBeforeDays: 7,
      ),
      TemplateStep(
        kind: TemplateStepKind.recurring,
        title: 'Облачное хранилище',
        amountMinor: 16000,
        period: 'month',
        isSubscription: true,
        cancelBeforeDays: 7,
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Проверить нужность подписок за месяц',
        repeatDays: 30,
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Сравнить тарифы',
        memberSlot: 'partner',
      ),
      TemplateStep(
        kind: TemplateStepKind.list,
        title: 'Документы подписок',
        subtitle: 'Логины, ссылки, сроки продления',
      ),
    ],
  ),
  TemplateDefinition(
    id: 'home_loan',
    title: 'Кредит семьи',
    description:
        'Кредит + ежемесячный автоплатёж + задача напоминания о платеже.',
    kind: TemplateKind.family,
    requiresFamily: true,
    steps: <TemplateStep>[
      TemplateStep(
        kind: TemplateStepKind.loan,
        title: 'Ипотека / Кредит',
        amountMinor: 50000000,
        annualRatePercent: 18.5,
        termMonths: 240,
        loanType: 'annuity',
        ownerSlot: 'self',
      ),
      TemplateStep(
        kind: TemplateStepKind.recurring,
        title: 'Автоплатёж по кредиту',
        amountMinor: 500000,
        period: 'month',
      ),
      TemplateStep(
        kind: TemplateStepKind.task,
        title: 'Проверить остаток кредита',
        memberSlot: 'self',
        repeatDays: 30,
      ),
    ],
  ),
];

TemplateDefinition? templateById(String id) {
  for (final template in kTemplates) {
    if (template.id == id) return template;
  }
  return null;
}

List<TemplateDefinition> templatesFor({required bool family}) =>
    kTemplates
        .where((t) => !t.requiresFamily || family)
        .toList(growable: false);
