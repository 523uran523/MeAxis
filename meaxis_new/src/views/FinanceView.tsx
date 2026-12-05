import React, { useMemo } from 'react';
import {
  ArrowDownLeft,
  ArrowLeftRight,
  ArrowUpRight,
  BarChart3,
  Calendar,
  ChevronRight,
  CreditCard,
  Folder,
  Landmark,
  Receipt,
  Repeat,
  Tag,
  Target,
  Users,
  Wallet,
} from 'lucide-react';
import {
  calculateBudgetSpent,
  calculateFreeBalance,
  formatDateRu,
  formatMoney,
  todayIsoDate,
} from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

export const FinanceView: React.FC = () => {
  const { state, navigate, openQuickEntry, setSelectedAccountId } = useMeAxis();

  const today = todayIsoDate();
  const monthKey = today.slice(0, 7);
  const hidden = state.settings.privacyHideAmounts;
  const activeSpace = state.settings.activeSpace;

  const scopedAccounts = useMemo(
    () =>
      state.accounts.filter(
        (a) => !a.isArchived && (activeSpace === 'all' || a.spaceId === activeSpace)
      ),
    [state.accounts, activeSpace]
  );

  const freeBalance = useMemo(
    () =>
      calculateFreeBalance({
        accounts: scopedAccounts,
        planItems: state.planItems,
        recurringPayments: state.recurringPayments,
        monthKey,
        todayDate: today,
      }),
    [scopedAccounts, state.planItems, state.recurringPayments, monthKey, today]
  );

  const scopedTransactions = useMemo(
    () =>
      state.transactions.filter(
        (tx) => activeSpace === 'all' || tx.spaceId === activeSpace
      ),
    [state.transactions, activeSpace]
  );

  const budgetRows = useMemo(
    () => calculateBudgetSpent(state.budgets, scopedTransactions, monthKey),
    [state.budgets, scopedTransactions, monthKey]
  );

  const totalBudgetLimit = budgetRows.reduce((s, b) => s + b.limitMinor, 0);
  const totalBudgetSpent = budgetRows.reduce((s, b) => s + b.spentMinor, 0);
  const budgetPct =
    totalBudgetLimit > 0 ? Math.min(100, Math.round((totalBudgetSpent / totalBudgetLimit) * 100)) : 0;

  const pendingRequestsCount = state.spendingRequests.filter((r) => r.status === 'pending').length;

  return (
    <div className="space-y-4">
      {/* Total & Free Balance Hero */}
      <section className="rounded-2xl p-5 md:p-6 bg-gradient-to-br from-[var(--hero-from)] to-[var(--hero-to)] border border-[var(--hero-border)] text-white space-y-4">
        <div>
          <div className="text-sm text-white/85">Общий баланс (RUB)</div>
          <div className="font-mono-num text-3xl md:text-4xl font-extrabold tracking-tight mt-0.5">
            {formatMoney(freeBalance.totalBalanceMinor, 'RUB', hidden)}
          </div>
          {freeBalance.hasMixedCurrencies && (
            <div className="text-xs text-[#F9BD70] mt-1">
              Есть счета в других валютах ({freeBalance.currencies.join(', ')}) — они не суммируются 1:1
            </div>
          )}
        </div>

        <div className="grid grid-cols-2 gap-4 pt-3 border-t border-white/15">
          <div>
            <div className="text-xs text-white/80">Свободно</div>
            <div className="font-mono-num text-xl font-bold mt-0.5">
              {formatMoney(freeBalance.freeBalanceMinor, 'RUB', hidden)}
            </div>
          </div>
          <div>
            <div className="text-xs text-white/80">Обязательства</div>
            <div className="font-mono-num text-xl font-bold mt-0.5">
              {formatMoney(freeBalance.mandatoryObligationsMinor, 'RUB', hidden)}
            </div>
          </div>
        </div>
      </section>

      {/* Quick Entry Actions */}
      <section className="grid grid-cols-3 gap-2.5">
        <button
          onClick={() => openQuickEntry('expense')}
          className="min-h-[72px] p-3 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] flex flex-col items-center justify-center gap-1.5 text-xs font-semibold"
        >
          <ArrowUpRight className="w-5 h-5 text-[var(--red)]" />
          <span>Расход</span>
        </button>
        <button
          onClick={() => openQuickEntry('income')}
          className="min-h-[72px] p-3 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] flex flex-col items-center justify-center gap-1.5 text-xs font-semibold"
        >
          <ArrowDownLeft className="w-5 h-5 text-[var(--green)]" />
          <span>Доход</span>
        </button>
        <button
          onClick={() => openQuickEntry('transfer')}
          className="min-h-[72px] p-3 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] flex flex-col items-center justify-center gap-1.5 text-xs font-semibold"
        >
          <ArrowLeftRight className="w-5 h-5 text-[var(--accent)]" />
          <span>Перевод</span>
        </button>
      </section>

      {/* Accounts Summary */}
      <section className="space-y-2.5">
        <div className="flex items-center justify-between">
          <h2 className="text-base font-bold">Мои счета</h2>
          <button
            onClick={() => navigate('accounts')}
            className="text-xs font-semibold text-[var(--accent)] hover:underline flex items-center gap-1"
          >
            <span>Все счета</span>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
          {scopedAccounts.map((acc) => (
            <button
              key={acc.id}
              onClick={() => {
                setSelectedAccountId(acc.id);
                navigate('accounts');
              }}
              className="p-4 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] text-left transition-colors space-y-2"
            >
              <div className="flex items-center justify-between text-[var(--muted)]">
                <CreditCard className="w-5 h-5 text-[var(--accent)]" />
                <span className="text-[11px] font-medium">{acc.currency}</span>
              </div>
              <div className="text-sm font-semibold truncate">{acc.name}</div>
              <div className="font-mono-num text-lg font-bold">
                {formatMoney(acc.balanceMinor, acc.currency, hidden)}
              </div>
            </button>
          ))}
        </div>
      </section>

      {/* Core Finance Tools Grid */}
      <section className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
        {[
          { label: 'Бюджеты', icon: <BarChart3 className="w-5 h-5" />, route: 'budgets' as const },
          { label: 'Платежи', icon: <Repeat className="w-5 h-5" />, route: 'payments' as const },
          { label: 'Долги', icon: <Wallet className="w-5 h-5" />, route: 'debts' as const },
          { label: 'Цели', icon: <Target className="w-5 h-5" />, route: 'goals' as const },
        ].map((item) => (
          <button
            key={item.route}
            onClick={() => navigate(item.route)}
            className="p-3.5 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] flex items-center gap-3 text-left transition-colors"
          >
            <span className="text-[var(--accent)] shrink-0">{item.icon}</span>
            <span className="text-xs font-semibold">{item.label}</span>
          </button>
        ))}
      </section>

      {/* Monthly Budget Card */}
      <section className="rounded-2xl p-4 md:p-5 bg-[var(--surface)] border border-[var(--line)] space-y-2.5">
        <div className="flex items-center justify-between">
          <h2 className="text-base font-bold">Бюджет месяца</h2>
          <button
            onClick={() => navigate('budgets')}
            className="text-xs font-semibold text-[var(--accent)] hover:underline flex items-center gap-1"
          >
            <span>Детали</span>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>
        <div className="flex items-baseline justify-between gap-2">
          <div className="font-mono-num text-2xl font-bold">
            {formatMoney(totalBudgetSpent, 'RUB', hidden)}
          </div>
          <div className="text-xs text-[var(--muted)] tabular-nums">
            из {formatMoney(totalBudgetLimit, 'RUB', hidden)} ({budgetPct}%)
          </div>
        </div>
        <div className="h-2 rounded-full bg-[var(--raised)] overflow-hidden">
          <div
            className={`h-full rounded-full ${
              budgetPct >= 95 ? 'bg-[var(--red)]' : 'bg-[var(--accent)]'
            }`}
            style={{ width: `${budgetPct}%` }}
          />
        </div>
      </section>

      {/* Recent Transactions + Secondary Modules */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
        <section className="lg:col-span-7 rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold">Последние операции</h2>
            <button
              onClick={() => navigate('transactions')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline flex items-center gap-1"
            >
              <span>Все операции</span>
              <ChevronRight className="w-4 h-4" />
            </button>
          </div>
          {scopedTransactions.length === 0 ? (
            <div className="py-8 text-center text-sm text-[var(--muted)]">Операций пока нет</div>
          ) : (
            <div className="divide-y divide-[var(--line)]">
              {scopedTransactions.slice(0, 5).map((tx) => (
                <button
                  key={tx.id}
                  onClick={() => navigate('transactions')}
                  className="w-full py-2.5 flex items-center justify-between gap-3 text-left hover:bg-[var(--raised)]/60 rounded-lg px-1"
                >
                  <div className="flex items-center gap-3 min-w-0">
                    <span className="w-9 h-9 rounded-xl bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                      {tx.type === 'expense' ? (
                        <ArrowUpRight className="w-4 h-4 text-[var(--red)]" />
                      ) : tx.type === 'income' ? (
                        <ArrowDownLeft className="w-4 h-4 text-[var(--green)]" />
                      ) : (
                        <ArrowLeftRight className="w-4 h-4 text-[var(--accent)]" />
                      )}
                    </span>
                    <div className="min-w-0">
                      <div className="text-sm font-semibold truncate">{tx.title}</div>
                      <div className="text-xs text-[var(--muted)] tabular-nums">
                        {tx.splits && tx.splits.length > 0
                          ? `Чек разделён (${tx.splits.length})`
                          : tx.category}{' '}
                        · {formatDateRu(tx.date)}
                      </div>
                    </div>
                  </div>
                  <span
                    className={`font-mono-num text-sm font-bold shrink-0 ${
                      tx.type === 'expense'
                        ? 'text-[var(--red)]'
                        : tx.type === 'income'
                        ? 'text-[var(--green)]'
                        : 'text-[var(--ink)]'
                    }`}
                  >
                    {tx.type === 'transfer'
                      ? formatMoney(tx.amountMinor, 'RUB', hidden)
                      : formatMoney(
                          tx.type === 'income' ? tx.amountMinor : -tx.amountMinor,
                          'RUB',
                          hidden,
                          { signed: true }
                        )}
                  </span>
                </button>
              ))}
            </div>
          )}
        </section>

        <section className="lg:col-span-5 rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
          {[
            {
              title: 'План месяца',
              sub: 'Планируемые доходы, обязательства и резервы',
              icon: <Calendar className="w-4 h-4" />,
              route: 'plan' as const,
            },
            {
              title: 'Прогноз баланса',
              sub: 'Ожидаемый остаток на 7 / 14 / 30 дней',
              icon: <Receipt className="w-4 h-4" />,
              route: 'forecast' as const,
            },
            {
              title: 'Конверты',
              sub: 'Виртуальные резервы без двойного списания',
              icon: <Folder className="w-4 h-4" />,
              route: 'envelopes' as const,
            },
            {
              title: 'Кредиты и графики',
              sub: 'Аннуитетный расчёт и остаток долга',
              icon: <Landmark className="w-4 h-4" />,
              route: 'loans' as const,
            },
            {
              title: 'Категории и правила',
              sub: 'Автоподбор категорий по ключевым словам',
              icon: <Tag className="w-4 h-4" />,
              route: 'categories' as const,
            },
            {
              title: 'Отчёты и закрытие месяца',
              sub: 'Итоги периодов и фиксация снимков',
              icon: <BarChart3 className="w-4 h-4" />,
              route: 'reports' as const,
            },
            {
              title: 'Запросы расходов',
              sub:
                pendingRequestsCount > 0
                  ? `Ожидают согласования: ${pendingRequestsCount}`
                  : 'Семейное согласование трат',
              icon: <Users className="w-4 h-4" />,
              route: 'requests' as const,
            },
          ].map((item) => (
            <button
              key={item.route}
              onClick={() => navigate(item.route)}
              className="w-full px-4 py-3 flex items-center justify-between gap-3 text-left hover:bg-[var(--raised)]"
            >
              <div className="flex items-center gap-3 min-w-0">
                <span className="w-9 h-9 rounded-xl bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                  {item.icon}
                </span>
                <div className="min-w-0">
                  <div className="text-sm font-semibold">{item.title}</div>
                  <div className="text-xs text-[var(--muted)] truncate">{item.sub}</div>
                </div>
              </div>
              <ChevronRight className="w-4 h-4 text-[var(--muted)] shrink-0" />
            </button>
          ))}
        </section>
      </div>
    </div>
  );
};
