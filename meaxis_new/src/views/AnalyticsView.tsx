import React, { useMemo, useState } from 'react';
import { Check, Table } from 'lucide-react';
import {
  addDaysIsoDate,
  computeCategorySpending,
  formatMoney,
  todayIsoDate,
} from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

type AnalyticsTab = 'overview' | 'money' | 'time' | 'tasks';
type AnalyticsPeriod = 'week' | 'month' | 'year';

export const AnalyticsView: React.FC = () => {
  const { state, navigate } = useMeAxis();
  const [tab, setTab] = useState<AnalyticsTab>('overview');
  const [period, setPeriod] = useState<AnalyticsPeriod>('month');
  const [showTable, setShowTable] = useState(false);

  const today = todayIsoDate();
  const hidden = state.settings.privacyHideAmounts;
  const activeSpace = state.settings.activeSpace;

  const periodStartDate = useMemo(() => {
    if (period === 'week') return addDaysIsoDate(today, -6);
    if (period === 'month') return `${today.slice(0, 7)}-01`;
    return `${today.slice(0, 4)}-01-01`;
  }, [period, today]);

  // Real filtered transactions (transfers NEVER counted as income/expense)
  const scopedTx = useMemo(
    () =>
      state.transactions.filter(
        (tx) =>
          tx.date >= periodStartDate &&
          tx.date <= today &&
          (activeSpace === 'all' || tx.spaceId === activeSpace)
      ),
    [state.transactions, periodStartDate, today, activeSpace]
  );

  // Exclude refund inflows from gross income since they offset expense category (TZ §6)
  const incomeMinor = useMemo(
    () =>
      scopedTx
        .filter((tx) => tx.type === 'income' && !tx.refundOfTxId)
        .reduce((s, tx) => s + tx.amountMinor, 0),
    [scopedTx]
  );

  const categoryMap = useMemo(
    () =>
      computeCategorySpending(
        state.transactions.filter((tx) => activeSpace === 'all' || tx.spaceId === activeSpace),
        (d) => d >= periodStartDate && d <= today
      ),
    [state.transactions, activeSpace, periodStartDate, today]
  );

  const expenseMinor = useMemo(() => {
    let sum = 0;
    for (const val of categoryMap.values()) sum += val;
    return sum;
  }, [categoryMap]);

  const categoryBreakdown = useMemo(() => {
    return Array.from(categoryMap.entries())
      .filter(([, amountMinor]) => amountMinor > 0)
      .map(([category, amountMinor]) => ({
        category,
        amountMinor,
        percent:
          expenseMinor > 0 ? Math.round((amountMinor / expenseMinor) * 100) : 0,
      }))
      .sort((a, b) => b.amountMinor - a.amountMinor);
  }, [categoryMap, expenseMinor]);

  const chartBuckets = useMemo(() => {
    const days = Array.from({ length: 7 }, (_, i) => addDaysIsoDate(today, i - 6));
    return days.map((d) => {
      const dayIncome = state.transactions
        .filter(
          (tx) =>
            tx.date === d &&
            tx.type === 'income' &&
            !tx.refundOfTxId &&
            (activeSpace === 'all' || tx.spaceId === activeSpace)
        )
        .reduce((s, tx) => s + tx.amountMinor, 0);
      const dayExpense = state.transactions
        .filter(
          (tx) =>
            tx.date === d &&
            tx.type === 'expense' &&
            (activeSpace === 'all' || tx.spaceId === activeSpace)
        )
        .reduce((s, tx) => s + tx.amountMinor, 0);
      const label = new Date(d + 'T00:00:00').toLocaleDateString('ru-RU', {
        weekday: 'short',
      });
      return { date: d, label, incomeMinor: dayIncome, expenseMinor: dayExpense };
    });
  }, [state.transactions, today, activeSpace]);

  const maxChartVal = Math.max(
    1,
    ...chartBuckets.flatMap((b) => [b.incomeMinor, b.expenseMinor])
  );

  const totalFocusMinutes = useMemo(() => {
    const secs = state.focusSessions
      .filter((s) => s.date >= periodStartDate && s.date <= today)
      .reduce((acc, s) => acc + s.durationSeconds, 0);
    return Math.round(secs / 60);
  }, [state.focusSessions, periodStartDate, today]);

  const activeTasks = state.tasks.filter(
    (t) =>
      !t.archived &&
      !t.deletedAt &&
      (activeSpace === 'all' || t.spaceId === activeSpace)
  );
  const doneTasks = activeTasks.filter((t) => t.status === 'done').length;
  const tasksPct = activeTasks.length
    ? Math.round((doneTasks / activeTasks.length) * 100)
    : 0;

  return (
    <div className="space-y-4">
      {/* Tabs & Period Filter */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center p-1 rounded-xl bg-[var(--raised)] overflow-x-auto">
          {(
            [
              ['overview', 'Обзор'],
              ['money', 'Деньги'],
              ['time', 'Время'],
              ['tasks', 'Задачи'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              onClick={() => setTab(id)}
              className={`h-9 px-3 rounded-lg text-xs font-semibold whitespace-nowrap ${
                tab === id
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <div className="flex items-center p-1 rounded-xl bg-[var(--raised)]">
          {(
            [
              ['week', 'Неделя'],
              ['month', 'Месяц'],
              ['year', 'Год'],
            ] as const
          ).map(([p, label]) => (
            <button
              key={p}
              onClick={() => setPeriod(p)}
              className={`h-9 px-3 rounded-lg text-xs font-semibold whitespace-nowrap ${
                period === p
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      {(tab === 'overview' || tab === 'money') && (
        <>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
              <div className="text-xs text-[var(--muted)]">Доходы за период</div>
              <div className="font-mono-num text-2xl font-bold text-[var(--green)] mt-1">
                {formatMoney(incomeMinor, 'RUB', hidden)}
              </div>
            </div>
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
              <div className="text-xs text-[var(--muted)]">Расходы за период</div>
              <div className="font-mono-num text-2xl font-bold text-[var(--red)] mt-1">
                {formatMoney(expenseMinor, 'RUB', hidden)}
              </div>
            </div>
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
              <div className="text-xs text-[var(--muted)]">Денежный поток</div>
              <div className="font-mono-num text-2xl font-bold mt-1">
                {formatMoney(incomeMinor - expenseMinor, 'RUB', hidden, { signed: true })}
              </div>
            </div>
          </div>

          <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4">
            <div className="flex items-center justify-between gap-2">
              <div>
                <h2 className="text-base font-bold">Финансовая динамика (7 дней)</h2>
                <p className="text-xs text-[var(--muted)]">
                  Переводы исключены; учтены разделения чеков и возвраты
                </p>
              </div>
              <button
                onClick={() => setShowTable((prev) => !prev)}
                className="h-9 px-3 rounded-xl border border-[var(--line)] text-xs font-semibold flex items-center gap-1.5"
              >
                <Table className="w-4 h-4" />
                <span>{showTable ? 'График' : 'Таблица'}</span>
              </button>
            </div>

            {showTable ? (
              <div className="overflow-x-auto">
                <table className="w-full text-xs text-left">
                  <thead>
                    <tr className="border-b border-[var(--line)] text-[var(--muted)]">
                      <th className="py-2 pr-3">День</th>
                      <th className="py-2 pr-3 text-right">Доходы</th>
                      <th className="py-2 text-right">Расходы</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[var(--line)] font-mono-num">
                    {chartBuckets.map((b) => (
                      <tr key={b.date}>
                        <td className="py-2 pr-3 font-sans">
                          {b.label} ({b.date.slice(8, 10)}.{b.date.slice(5, 7)})
                        </td>
                        <td className="py-2 pr-3 text-right text-[var(--green)]">
                          {formatMoney(b.incomeMinor, 'RUB', hidden)}
                        </td>
                        <td className="py-2 text-right text-[var(--red)]">
                          {formatMoney(b.expenseMinor, 'RUB', hidden)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : (
              <>
                <div className="h-40 flex items-end gap-2 sm:gap-4 pt-4 border-b border-[var(--line)]">
                  {chartBuckets.map((b) => {
                    const incH =
                      b.incomeMinor > 0
                        ? Math.max(8, Math.round((b.incomeMinor / maxChartVal) * 100))
                        : 3;
                    const expH =
                      b.expenseMinor > 0
                        ? Math.max(8, Math.round((b.expenseMinor / maxChartVal) * 100))
                        : 3;
                    return (
                      <div
                        key={b.date}
                        className="flex-1 flex flex-col items-center gap-2 h-full justify-end"
                      >
                        <div className="w-full flex items-end justify-center gap-1.5 h-28">
                          <div
                            title={`Доход: ${formatMoney(b.incomeMinor, 'RUB', hidden)}`}
                            className="w-3 sm:w-4 rounded-t bg-[var(--green)] transition-all"
                            style={{ height: `${incH}%` }}
                          />
                          <div
                            title={`Расход: ${formatMoney(b.expenseMinor, 'RUB', hidden)}`}
                            className="w-3 sm:w-4 rounded-t bg-[var(--accent)] transition-all"
                            style={{ height: `${expH}%` }}
                          />
                        </div>
                        <span className="text-[11px] text-[var(--muted)] pb-1">{b.label}</span>
                      </div>
                    );
                  })}
                </div>
                <div className="flex items-center gap-4 text-xs text-[var(--muted)]">
                  <span className="flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-xs bg-[var(--green)]" />
                    Доходы
                  </span>
                  <span className="flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-xs bg-[var(--accent)]" />
                    Расходы
                  </span>
                </div>
              </>
            )}
          </section>

          <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
            <h2 className="text-base font-bold">Расходы по категориям</h2>
            {categoryBreakdown.length === 0 ? (
              <div className="py-6 text-center text-sm text-[var(--muted)]">
                За выбранный период расходов нет
              </div>
            ) : (
              <div className="space-y-3">
                {categoryBreakdown.map((row) => (
                  <div key={row.category} className="space-y-1">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-semibold">{row.category}</span>
                      <span className="font-mono-num text-[var(--muted)]">
                        {formatMoney(row.amountMinor, 'RUB', hidden)} · {row.percent}%
                      </span>
                    </div>
                    <div className="h-1.5 rounded-full bg-[var(--raised)] overflow-hidden">
                      <div
                        className="h-full bg-[var(--accent)] rounded-full"
                        style={{ width: `${row.percent}%` }}
                      />
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>
        </>
      )}

      {(tab === 'overview' || tab === 'time' || tab === 'tasks') && (
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-2">
            <div className="text-xs text-[var(--muted)]">Задачи выполнены</div>
            <div className="font-mono-num text-2xl font-bold">
              {doneTasks} / {activeTasks.length} ({tasksPct}%)
            </div>
            <div className="h-2 rounded-full bg-[var(--raised)] overflow-hidden">
              <div
                className="h-full bg-[var(--accent)] rounded-full"
                style={{ width: `${tasksPct}%` }}
              />
            </div>
            <button
              onClick={() => navigate('tasks')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline pt-1"
            >
              Перейти к задачам →
            </button>
          </section>

          <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-2">
            <div className="text-xs text-[var(--muted)]">Время фокуса за период</div>
            <div className="font-mono-num text-2xl font-bold">
              {Math.floor(totalFocusMinutes / 60)} ч {totalFocusMinutes % 60} мин
            </div>
            <div className="text-xs text-[var(--muted)]">
              Сессий: {state.focusSessions.length}
            </div>
            <button
              onClick={() => navigate('focus')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline pt-1"
            >
              Открыть историю фокуса →
            </button>
          </section>
        </div>
      )}

      {tab === 'overview' && (
        <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-2.5">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold">Отчёты и закрытие месяца</h2>
            <button
              onClick={() => navigate('reports')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline"
            >
              Открыть раздел →
            </button>
          </div>
          <div className="divide-y divide-[var(--line)] text-sm">
            {[
              { label: 'Сверить фактические остатки счетов', route: 'accounts' as const },
              { label: 'Проверить выполнение плана месяца', route: 'plan' as const },
              { label: 'Оплатить или перенести регулярные платежи', route: 'payments' as const },
            ].map((item) => (
              <button
                key={item.route}
                onClick={() => navigate(item.route)}
                className="w-full py-2.5 flex items-center justify-between text-left hover:bg-[var(--raised)]/60 px-1 rounded-lg"
              >
                <span className="flex items-center gap-2.5">
                  <Check className="w-4 h-4 text-[var(--accent)]" />
                  <span>{item.label}</span>
                </span>
                <span className="text-xs text-[var(--accent)] font-semibold">Проверить</span>
              </button>
            ))}
          </div>
        </section>
      )}
    </div>
  );
};
