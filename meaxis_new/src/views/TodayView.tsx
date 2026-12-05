import React, { useMemo, useState } from 'react';
import {
  ArrowDown,
  ArrowUp,
  Bell,
  Calendar,
  Check,
  ChevronRight,
  Circle,
  Eye,
  EyeOff,
  HelpCircle,
  Play,
  RotateCcw,
  SlidersHorizontal,
  Target,
  Timer,
  Wallet,
  X,
} from 'lucide-react';
import { calculateFreeBalance, formatMoney, todayIsoDate } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';
import type { DashboardBlockId } from '../types/meaxis';

export const TodayView: React.FC = () => {
  const {
    state,
    navigate,
    openQuickEntry,
    toggleTaskDone,
    setSelectedTaskId,
    setFocusTask,
    startFocus,
    incrementHabit,
    togglePrivacyAmounts,
    moveDashboardBlock,
    toggleDashboardBlock,
    toggleDashboardBlockDensity,
    resetDashboardBlocks,
    showToast,
  } = useMeAxis();

  const [customizeOpen, setCustomizeOpen] = useState(false);
  const [breakdownOpen, setBreakdownOpen] = useState(false);

  const today = todayIsoDate();
  const monthKey = today.slice(0, 7);
  const hidden = state.settings.privacyHideAmounts;
  const activeSpace = state.settings.activeSpace;

  const formattedDate = useMemo(() => {
    const raw = new Date().toLocaleDateString('ru-RU', {
      weekday: 'long',
      day: 'numeric',
      month: 'long',
    });
    return raw.charAt(0).toUpperCase() + raw.slice(1);
  }, []);

  const scopedTasks = useMemo(
    () =>
      state.tasks.filter(
        (t) =>
          !t.archived &&
          !t.deletedAt &&
          (activeSpace === 'all' || t.spaceId === activeSpace)
      ),
    [state.tasks, activeSpace]
  );

  const todayTasks = useMemo(
    () => scopedTasks.filter((t) => t.deadlineDate === today),
    [scopedTasks, today]
  );

  const overdueCount = useMemo(
    () =>
      scopedTasks.filter(
        (t) => t.status !== 'done' && t.deadlineDate !== null && t.deadlineDate < today
      ).length,
    [scopedTasks, today]
  );

  const upcomingPaymentsCount = useMemo(
    () => state.recurringPayments.filter((r) => r.active).length,
    [state.recurringPayments]
  );

  const freeBalance = useMemo(
    () =>
      calculateFreeBalance({
        accounts: state.accounts.filter(
          (a) => activeSpace === 'all' || a.spaceId === activeSpace
        ),
        planItems: state.planItems,
        recurringPayments: state.recurringPayments,
        monthKey,
        todayDate: today,
      }),
    [state.accounts, state.planItems, state.recurringPayments, monthKey, today, activeSpace]
  );

  const todayFocusMinutes = useMemo(() => {
    const secs = state.focusSessions
      .filter((s) => s.date === today)
      .reduce((acc, s) => acc + s.durationSeconds, 0);
    return Math.round(secs / 60);
  }, [state.focusSessions, today]);

  const todayExpensesMinor = useMemo(
    () =>
      state.transactions
        .filter(
          (tx) =>
            tx.type === 'expense' &&
            tx.date === today &&
            (activeSpace === 'all' || tx.spaceId === activeSpace)
        )
        .reduce((acc, tx) => acc + tx.amountMinor, 0),
    [state.transactions, today, activeSpace]
  );

  const doneTodayCount = todayTasks.filter((t) => t.status === 'done').length;
  const tasksPercent = todayTasks.length
    ? Math.round((doneTodayCount / todayTasks.length) * 100)
    : 0;

  const primaryGoal = state.goals[0];

  const handleLaunchFocusForTask = (taskId: string) => {
    if (state.activeFocus.status !== 'idle') {
      navigate('focus');
      showToast('Сначала завершите активную фокус-сессию');
      return;
    }
    setFocusTask(taskId);
    startFocus();
    navigate('focus');
  };

  const modules = state.settings.enabledModules;

  const renderBlock = (id: DashboardBlockId, density: 'compact' | 'expanded') => {
    if (id === 'balance' && !modules.finance) return null;
    if (id === 'tasks' && !modules.tasks) return null;
    if (id === 'habits' && !modules.habits) return null;
    switch (id) {
      case 'balance':
        return (
          <section
            key={id}
            className="rounded-2xl p-5 md:p-6 bg-gradient-to-br from-[var(--hero-from)] to-[var(--hero-to)] border border-[var(--hero-border)] text-white"
          >
            <div className="flex items-center justify-between gap-2 mb-2">
              <button
                onClick={() => setBreakdownOpen(true)}
                className="inline-flex items-center gap-1.5 text-sm text-white/85 hover:text-white transition-colors"
              >
                <span>Свободный баланс</span>
                <HelpCircle className="w-4 h-4" />
              </button>
              <button
                onClick={togglePrivacyAmounts}
                aria-label={hidden ? 'Показать суммы' : 'Скрыть суммы'}
                className="w-10 h-10 -mr-2 rounded-xl hover:bg-white/10 flex items-center justify-center"
              >
                {hidden ? <EyeOff className="w-5 h-5" /> : <Eye className="w-5 h-5" />}
              </button>
            </div>
            <div className="font-mono-num text-3xl md:text-4xl font-extrabold tracking-tight">
              {formatMoney(freeBalance.freeBalanceMinor, 'RUB', hidden)}
            </div>
            {density === 'expanded' && (
              <div className="mt-3 pt-3 border-t border-white/15 flex flex-wrap items-center gap-x-6 gap-y-1 text-xs md:text-sm text-white/85 tabular-nums">
                <span>На счетах: {formatMoney(freeBalance.totalBalanceMinor, 'RUB', hidden)}</span>
                <span>
                  Обязательства: {formatMoney(freeBalance.mandatoryObligationsMinor, 'RUB', hidden)}
                </span>
                {freeBalance.isSurvivalMode && (
                  <span className="font-semibold text-[#F9BD70]">
                    Режим экономии: обязательства выше остатка
                  </span>
                )}
              </div>
            )}
          </section>
        );

      case 'quick':
        return (
          <section key={id} className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
            {[
              {
                label: 'Операция',
                icon: <Wallet className="w-5 h-5 text-[var(--accent)]" />,
                onClick: () => openQuickEntry('expense'),
                visible: modules.finance,
              },
              {
                label: 'Календарь',
                icon: <Calendar className="w-5 h-5 text-[var(--accent)]" />,
                onClick: () => navigate('calendar'),
                visible: true,
              },
              {
                label: 'Фокус',
                icon: <Timer className="w-5 h-5 text-[var(--accent)]" />,
                onClick: () => navigate('focus'),
                visible: modules.focus,
              },
              {
                label: 'Цели',
                icon: <Target className="w-5 h-5 text-[var(--accent)]" />,
                onClick: () => navigate('goals'),
                visible: true,
              },
            ]
              .filter((x) => x.visible)
              .map((item) => (
                <button
                  key={item.label}
                  onClick={item.onClick}
                  className="min-h-[76px] p-3 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] transition-colors flex flex-col items-center justify-center gap-2 text-xs font-semibold"
                >
                  {item.icon}
                  <span className="whitespace-nowrap">{item.label}</span>
                </button>
              ))}
          </section>
        );

      case 'attention':
        if (overdueCount === 0 && upcomingPaymentsCount === 0) return null;
        return (
          <section
            key={id}
            className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] flex items-center justify-between gap-3"
          >
            <div className="flex items-center gap-3 min-w-0">
              <span className="w-10 h-10 rounded-xl bg-[var(--amber-tint)] text-[var(--amber)] flex items-center justify-center shrink-0">
                <Bell className="w-5 h-5" />
              </span>
              <div className="min-w-0">
                <h2 className="text-sm font-bold">Требует внимания</h2>
                <p className="text-xs text-[var(--muted)] truncate">
                  {overdueCount > 0 ? `${overdueCount} просрочено · ` : ''}
                  {upcomingPaymentsCount} регулярных платежей в графике
                </p>
              </div>
            </div>
            <button
              onClick={() => navigate('notifications')}
              className="h-10 px-3 rounded-xl text-xs font-semibold text-[var(--accent)] hover:bg-[var(--tint)] flex items-center gap-1 whitespace-nowrap shrink-0"
            >
              <span>Открыть</span>
              <ChevronRight className="w-4 h-4" />
            </button>
          </section>
        );

      case 'tasks':
        return (
          <section
            key={id}
            className="rounded-2xl p-4 md:p-5 bg-[var(--surface)] border border-[var(--line)]"
          >
            <div className="flex items-center justify-between gap-2 mb-3">
              <div>
                <h2 className="text-base font-bold">Задачи на сегодня</h2>
                <p className="text-xs text-[var(--muted)] tabular-nums">
                  Выполнено {doneTodayCount} из {todayTasks.length}
                </p>
              </div>
              <button
                onClick={() => navigate('tasks')}
                className="h-10 px-3 rounded-xl text-xs font-semibold text-[var(--accent)] hover:bg-[var(--tint)] flex items-center gap-1 whitespace-nowrap shrink-0"
              >
                <span>Все задачи</span>
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>

            <div className="h-1.5 rounded-full bg-[var(--raised)] overflow-hidden mb-3">
              <div
                className="h-full bg-[var(--accent)] rounded-full transition-all"
                style={{ width: `${tasksPercent}%` }}
              />
            </div>

            {todayTasks.length === 0 ? (
              <div className="py-6 text-center text-sm text-[var(--muted)]">
                На сегодня задач нет
              </div>
            ) : (
              <div className="divide-y divide-[var(--line)]">
                {(density === 'compact' ? todayTasks.slice(0, 3) : todayTasks).map((task) => {
                  const project = state.projects.find((p) => p.id === task.projectId);
                  return (
                    <div key={task.id} className="py-2.5 flex items-center gap-2.5">
                      <button
                        onClick={() => toggleTaskDone(task.id)}
                        aria-label={
                          task.status === 'done'
                            ? `Вернуть задачу ${task.title}`
                            : `Выполнить задачу ${task.title}`
                        }
                        className="w-10 h-10 -ml-1.5 rounded-xl flex items-center justify-center text-[var(--accent)] hover:bg-[var(--raised)] shrink-0"
                      >
                        {task.status === 'done' ? (
                          <Check className="w-5 h-5" />
                        ) : (
                          <Circle className="w-5 h-5" />
                        )}
                      </button>
                      <button
                        onClick={() => {
                          setSelectedTaskId(task.id);
                          navigate('tasks', { taskId: task.id });
                        }}
                        className="flex-1 min-w-0 text-left py-1"
                      >
                        <div
                          className={`text-sm font-semibold truncate ${
                            task.status === 'done' ? 'line-through text-[var(--muted)]' : ''
                          }`}
                        >
                          {task.title}
                        </div>
                        <div className="text-xs text-[var(--muted)] truncate tabular-nums">
                          {[
                            task.deadlineTime,
                            project?.name ?? 'Входящие',
                            task.budgetMinor > 0
                              ? formatMoney(task.budgetMinor, 'RUB', hidden)
                              : null,
                          ]
                            .filter(Boolean)
                            .join(' · ')}
                        </div>
                      </button>
                      {task.status !== 'done' && (
                        <button
                          onClick={() => handleLaunchFocusForTask(task.id)}
                          aria-label={`Запустить фокус: ${task.title}`}
                          className="w-10 h-10 rounded-xl hover:bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0"
                        >
                          <Play className="w-4 h-4" />
                        </button>
                      )}
                    </div>
                  );
                })}
              </div>
            )}
          </section>
        );

      case 'summary':
        return (
          <section key={id} className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] flex flex-col justify-between gap-3">
              <div>
                <div className="text-xs text-[var(--muted)]">Фокус сегодня</div>
                <div className="font-mono-num text-2xl font-bold mt-1">
                  {Math.floor(todayFocusMinutes / 60) > 0
                    ? `${Math.floor(todayFocusMinutes / 60)} ч ${todayFocusMinutes % 60} мин`
                    : `${todayFocusMinutes} мин`}
                </div>
              </div>
              <button
                onClick={() => navigate('focus')}
                className="self-start text-xs font-semibold text-[var(--accent)] hover:underline flex items-center gap-1"
              >
                <span>Открыть таймер</span>
                <ChevronRight className="w-3.5 h-3.5" />
              </button>
            </div>

            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] flex flex-col justify-between gap-3">
              <div>
                <div className="text-xs text-[var(--muted)]">Расходы сегодня</div>
                <div className="font-mono-num text-2xl font-bold mt-1">
                  {formatMoney(todayExpensesMinor, 'RUB', hidden)}
                </div>
              </div>
              <button
                onClick={() => navigate('transactions')}
                className="self-start text-xs font-semibold text-[var(--accent)] hover:underline flex items-center gap-1"
              >
                <span>История операций</span>
                <ChevronRight className="w-3.5 h-3.5" />
              </button>
            </div>
          </section>
        );

      case 'habits':
        return (
          <section
            key={id}
            className="rounded-2xl p-4 md:p-5 bg-[var(--surface)] border border-[var(--line)]"
          >
            <div className="flex items-center justify-between gap-2 mb-3">
              <h2 className="text-base font-bold">Привычки сегодня</h2>
              <button
                onClick={() => navigate('habits')}
                className="h-9 px-2.5 rounded-xl text-xs font-semibold text-[var(--accent)] hover:bg-[var(--tint)] flex items-center gap-1"
              >
                <span>Все</span>
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
              {state.habits
                .filter((h) => !h.archived)
                .map((habit) => {
                  const val = habit.completions[today] ?? 0;
                  const done = val >= habit.targetCount;
                  return (
                    <button
                      key={habit.id}
                      onClick={() => incrementHabit(habit.id, today)}
                      className={`p-3 rounded-xl border text-left transition-colors flex items-center justify-between gap-2 ${
                        done
                          ? 'bg-[var(--green-tint)] border-[var(--green)]/30 text-[var(--ink)]'
                          : 'bg-[var(--bg)] border-[var(--line)] hover:bg-[var(--raised)]'
                      }`}
                    >
                      <div className="min-w-0">
                        <div className="text-sm font-semibold truncate">{habit.title}</div>
                        <div className="text-xs text-[var(--muted)] tabular-nums">
                          {val} / {habit.targetCount} {habit.unit === 'minutes' ? 'мин' : 'раз'}
                        </div>
                      </div>
                      <span
                        className={`w-7 h-7 rounded-lg flex items-center justify-center shrink-0 ${
                          done ? 'bg-[var(--green)] text-white' : 'bg-[var(--surface)] text-[var(--muted)]'
                        }`}
                      >
                        {done ? <Check className="w-4 h-4" /> : <Circle className="w-4 h-4" />}
                      </span>
                    </button>
                  );
                })}
            </div>
          </section>
        );

      case 'goals':
        if (!primaryGoal) return null;
        const pct = primaryGoal.targetAmountMinor
          ? Math.min(
              100,
              Math.round((primaryGoal.currentAmountMinor / primaryGoal.targetAmountMinor) * 100)
            )
          : 0;
        return (
          <section
            key={id}
            className="rounded-2xl p-4 md:p-5 bg-[var(--surface)] border border-[var(--line)]"
          >
            <div className="flex items-center justify-between gap-2 mb-2">
              <h2 className="text-base font-bold">Цели</h2>
              <button
                onClick={() => navigate('goals')}
                className="h-9 px-2.5 rounded-xl text-xs font-semibold text-[var(--accent)] hover:bg-[var(--tint)] flex items-center gap-1"
              >
                <span>Все цели</span>
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>
            <div className="flex items-baseline justify-between gap-2">
              <div className="text-sm font-semibold">{primaryGoal.title}</div>
              <div className="text-xs font-mono-num text-[var(--muted)]">
                {pct}%
              </div>
            </div>
            {primaryGoal.targetAmountMinor && (
              <div className="text-xs text-[var(--muted)] tabular-nums mt-0.5">
                {formatMoney(primaryGoal.currentAmountMinor, 'RUB', hidden)} из{' '}
                {formatMoney(primaryGoal.targetAmountMinor, 'RUB', hidden)}
              </div>
            )}
            <div className="h-1.5 rounded-full bg-[var(--raised)] overflow-hidden mt-2.5">
              <div
                className="h-full bg-[var(--accent)] rounded-full"
                style={{ width: `${pct}%` }}
              />
            </div>
          </section>
        );
    }
  };

  return (
    <div className="space-y-4">
      {/* Header sub-row */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <h2 className="text-xl md:text-2xl font-bold tracking-tight">Мой день</h2>
          <p className="text-xs md:text-sm text-[var(--muted)]">{formattedDate}</p>
        </div>
        <button
          onClick={() => setCustomizeOpen(true)}
          className="h-10 px-3.5 rounded-xl border border-[var(--line)] bg-[var(--surface)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center gap-2 whitespace-nowrap shrink-0"
        >
          <SlidersHorizontal className="w-4 h-4" />
          <span>Настроить главный экран</span>
        </button>
      </div>

      {/* Render configured blocks */}
      <div className="space-y-3.5">
        {state.settings.dashboardBlocks
          .filter((b) => b.enabled)
          .map((b) => renderBlock(b.id, b.density))}
      </div>

      {/* Free Balance Breakdown Modal */}
      {breakdownOpen && (
        <div
          className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
          onClick={() => setBreakdownOpen(false)}
        >
          <section
            role="dialog"
            aria-modal="true"
            aria-label="Расчёт свободного баланса"
            onClick={(e) => e.stopPropagation()}
            className="w-full md:max-w-md bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl space-y-4"
          >
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-bold">Расчёт свободного баланса</h3>
              <button
                onClick={() => setBreakdownOpen(false)}
                className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
              >
                <X className="w-5 h-5" />
              </button>
            </div>
            <p className="text-xs text-[var(--muted)]">
              Показывает сумму, которой можно свободно распоряжаться до конца месяца с учётом
              запланированных поступлений и обязательных трат.
            </p>
            <div className="divide-y divide-[var(--line)] text-sm">
              <div className="py-2.5 flex justify-between gap-2">
                <span className="text-[var(--muted)]">Текущие остатки на счетах</span>
                <span className="font-mono-num font-semibold">
                  {formatMoney(freeBalance.totalBalanceMinor, 'RUB', hidden)}
                </span>
              </div>
              <div className="py-2.5 flex justify-between gap-2">
                <span className="text-[var(--muted)]">Ожидаемые доходы</span>
                <span className="font-mono-num font-semibold text-[var(--green)]">
                  +{formatMoney(freeBalance.expectedIncomeMinor, 'RUB', hidden)}
                </span>
              </div>
              <div className="py-2.5 flex justify-between gap-2">
                <span className="text-[var(--muted)]">Обязательства и резервы</span>
                <span className="font-mono-num font-semibold text-[var(--red)]">
                  −{formatMoney(freeBalance.mandatoryObligationsMinor, 'RUB', hidden)}
                </span>
              </div>
              <div className="py-3 flex justify-between gap-2 text-base font-bold">
                <span>Свободный баланс</span>
                <span className="font-mono-num text-[var(--accent)]">
                  {formatMoney(freeBalance.freeBalanceMinor, 'RUB', hidden)}
                </span>
              </div>
            </div>
            <button
              onClick={() => {
                setBreakdownOpen(false);
                navigate('plan');
              }}
              className="w-full h-11 rounded-xl bg-[var(--tint)] text-[var(--accent)] font-semibold text-sm"
            >
              Перейти к плану месяца
            </button>
          </section>
        </div>
      )}

      {/* Dashboard Customizer Modal */}
      {customizeOpen && (
        <div
          className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
          onClick={() => setCustomizeOpen(false)}
        >
          <section
            role="dialog"
            aria-modal="true"
            aria-label="Настройка главного экрана"
            onClick={(e) => e.stopPropagation()}
            className="w-full md:max-w-lg bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl max-h-[90dvh] overflow-y-auto space-y-4"
          >
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-bold">Настройка главного экрана</h3>
              <button
                onClick={() => setCustomizeOpen(false)}
                className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <div className="divide-y divide-[var(--line)]">
              {state.settings.dashboardBlocks.map((block, idx) => (
                <div key={block.id} className="py-3 flex items-center justify-between gap-2">
                  <div className="min-w-0 flex-1">
                    <div className="text-sm font-semibold">{block.label}</div>
                    <div className="text-xs text-[var(--muted)]">
                      {block.enabled ? 'Видимо' : 'Скрыто'} ·{' '}
                      {block.density === 'expanded' ? 'Подробно' : 'Компактно'}
                    </div>
                  </div>
                  <div className="flex items-center gap-1 shrink-0">
                    <button
                      onClick={() => moveDashboardBlock(block.id, -1)}
                      disabled={idx === 0}
                      aria-label={`Переместить ${block.label} вверх`}
                      className="w-9 h-9 rounded-lg border border-[var(--line)] flex items-center justify-center disabled:opacity-40"
                    >
                      <ArrowUp className="w-4 h-4" />
                    </button>
                    <button
                      onClick={() => moveDashboardBlock(block.id, 1)}
                      disabled={idx === state.settings.dashboardBlocks.length - 1}
                      aria-label={`Переместить ${block.label} вниз`}
                      className="w-9 h-9 rounded-lg border border-[var(--line)] flex items-center justify-center disabled:opacity-40"
                    >
                      <ArrowDown className="w-4 h-4" />
                    </button>
                    {(block.id === 'balance' || block.id === 'tasks') && (
                      <button
                        onClick={() => toggleDashboardBlockDensity(block.id)}
                        className="px-2.5 h-9 rounded-lg border border-[var(--line)] text-xs font-medium"
                      >
                        {block.density === 'expanded' ? 'Компакт' : 'Полный'}
                      </button>
                    )}
                    <button
                      onClick={() => toggleDashboardBlock(block.id)}
                      className={`px-3 h-9 rounded-lg text-xs font-semibold ${
                        block.enabled
                          ? 'bg-[var(--tint)] text-[var(--accent)]'
                          : 'bg-[var(--raised)] text-[var(--muted)]'
                      }`}
                    >
                      {block.enabled ? 'Скрыть' : 'Показать'}
                    </button>
                  </div>
                </div>
              ))}
            </div>

            <div className="flex items-center justify-between gap-3 pt-2">
              <button
                onClick={resetDashboardBlocks}
                className="h-11 px-4 rounded-xl border border-[var(--line)] text-sm font-medium flex items-center gap-2"
              >
                <RotateCcw className="w-4 h-4" />
                <span>Сбросить</span>
              </button>
              <button
                onClick={() => setCustomizeOpen(false)}
                className="h-11 px-6 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
              >
                Готово
              </button>
            </div>
          </section>
        </div>
      )}
    </div>
  );
};
