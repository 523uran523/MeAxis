import React, { useMemo, useState } from 'react';
import {
  ArrowDownLeft,
  ArrowLeftRight,
  ArrowUpRight,
  Check,
  CreditCard,
  Edit3,
  Folder,
  Paperclip,
  Plus,
  RotateCcw,
  Search,
  Split,
  Trash2,
  X,
} from 'lucide-react';
import {
  buildLoanSchedule,
  calculateBudgetSpent,
  calculateCashflowForecast,
  formatDateRu,
  formatMoney,
  parseAmountInputToMinor,
  todayIsoDate,
} from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';
import type { AccountType, Transaction, TransactionSplit, TransactionType } from '../types/meaxis';

export const TransactionsView: React.FC = () => {
  const {
    state,
    openQuickEntry,
    editTransaction,
    deleteTransaction,
    refundTransaction,
    splitTransaction,
    showToast,
  } = useMeAxis();

  const [typeFilter, setTypeFilter] = useState<'all' | TransactionType>('all');
  const [accountFilter, setAccountFilter] = useState<string>('all');
  const [query, setQuery] = useState('');
  const [activeTx, setActiveTx] = useState<Transaction | null>(null);
  const [modalMode, setModalMode] = useState<'detail' | 'edit' | 'refund' | 'split'>('detail');

  // Edit fields
  const [editTitle, setEditTitle] = useState('');
  const [editCategory, setEditCategory] = useState('');
  const [editAmountStr, setEditAmountStr] = useState('');
  const [editDate, setEditDate] = useState('');

  // Refund field
  const [refundAmountStr, setRefundAmountStr] = useState('');

  // Split fields
  const [splitRows, setSplitRows] = useState<Array<{ category: string; amountStr: string }>>([]);

  const hidden = state.settings.privacyHideAmounts;
  const activeSpace = state.settings.activeSpace;

  const filtered = useMemo(() => {
    return state.transactions.filter((tx) => {
      if (activeSpace !== 'all' && tx.spaceId !== activeSpace) return false;
      if (typeFilter !== 'all' && tx.type !== typeFilter) return false;
      if (
        accountFilter !== 'all' &&
        tx.accountId !== accountFilter &&
        tx.toAccountId !== accountFilter
      ) {
        return false;
      }
      if (query.trim()) {
        const q = query.trim().toLowerCase();
        if (
          !tx.title.toLowerCase().includes(q) &&
          !tx.category.toLowerCase().includes(q)
        ) {
          return false;
        }
      }
      return true;
    });
  }, [state.transactions, activeSpace, typeFilter, accountFilter, query]);

  const openTxDetail = (tx: Transaction) => {
    setActiveTx(tx);
    setModalMode('detail');
    setEditTitle(tx.title);
    setEditCategory(tx.category);
    setEditAmountStr(String(tx.amountMinor / 100).replace('.', ','));
    setEditDate(tx.date);
    setRefundAmountStr(String(tx.amountMinor / 100).replace('.', ','));
    setSplitRows(
      tx.splits && tx.splits.length > 0
        ? tx.splits.map((s) => ({
            category: s.category,
            amountStr: String(s.amountMinor / 100).replace('.', ','),
          }))
        : [
            {
              category: tx.category,
              amountStr: String(Math.floor(tx.amountMinor / 2) / 100).replace('.', ','),
            },
            {
              category: 'Другое',
              amountStr: String((tx.amountMinor - Math.floor(tx.amountMinor / 2)) / 100).replace(
                '.',
                ','
              ),
            },
          ]
    );
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-1.5 overflow-x-auto">
          {(
            [
              ['all', 'Все'],
              ['expense', 'Расходы'],
              ['income', 'Доходы'],
              ['transfer', 'Переводы'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              onClick={() => setTypeFilter(id)}
              className={`h-10 px-3.5 rounded-xl text-xs font-semibold border whitespace-nowrap ${
                typeFilter === id
                  ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                  : 'bg-[var(--surface)] border-[var(--line)] text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>
        <button
          onClick={() => openQuickEntry('expense')}
          className="h-10 px-3.5 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold flex items-center gap-1.5"
        >
          <Plus className="w-4 h-4" />
          <span>Операция</span>
        </button>
      </div>

      <div className="flex flex-wrap gap-2">
        <div className="relative flex-1 min-w-[200px]">
          <Search className="w-4 h-4 text-[var(--muted)] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Поиск по названию или категории…"
            className="w-full h-10 pl-10 pr-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
          />
        </div>
        <select
          value={accountFilter}
          onChange={(e) => setAccountFilter(e.target.value)}
          className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-xs font-medium"
        >
          <option value="all">Все счета</option>
          {state.accounts.map((a) => (
            <option key={a.id} value={a.id}>
              {a.name}
            </option>
          ))}
        </select>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {filtered.length === 0 ? (
          <div className="py-12 text-center text-sm text-[var(--muted)]">
            Операций по фильтру нет
          </div>
        ) : (
          filtered.map((tx) => {
            const acc = state.accounts.find((a) => a.id === tx.accountId);
            const accName = acc?.name ?? 'Счёт';
            const cur = acc?.currency ?? 'RUB';
            const toName = tx.toAccountId
              ? state.accounts.find((a) => a.id === tx.toAccountId)?.name
              : null;

            return (
              <div key={tx.id} className="px-4 py-3 flex items-center justify-between gap-3">
                <button
                  onClick={() => openTxDetail(tx)}
                  className="flex items-center gap-3 min-w-0 flex-1 text-left"
                >
                  <span className="w-9 h-9 rounded-xl bg-[var(--tint)] flex items-center justify-center shrink-0">
                    {tx.type === 'expense' ? (
                      <ArrowUpRight className="w-4 h-4 text-[var(--red)]" />
                    ) : tx.type === 'income' ? (
                      <ArrowDownLeft className="w-4 h-4 text-[var(--green)]" />
                    ) : (
                      <ArrowLeftRight className="w-4 h-4 text-[var(--accent)]" />
                    )}
                  </span>
                  <div className="min-w-0">
                    <div className="text-sm font-semibold truncate flex items-center gap-1.5">
                      <span>{tx.title}</span>
                      {tx.receiptName && <Paperclip className="w-3.5 h-3.5 text-[var(--muted)]" />}
                    </div>
                    <div className="text-xs text-[var(--muted)] tabular-nums truncate">
                      {tx.splits && tx.splits.length > 0
                        ? `Разделён (${tx.splits.map((s) => s.category).join(', ')})`
                        : tx.category}{' '}
                      · {accName}
                      {toName ? ` → ${toName}` : ''} · {formatDateRu(tx.date)}
                    </div>
                  </div>
                </button>
                <div className="flex items-center gap-2 shrink-0">
                  <span
                    className={`font-mono-num text-sm font-bold ${
                      tx.type === 'expense'
                        ? 'text-[var(--red)]'
                        : tx.type === 'income'
                        ? 'text-[var(--green)]'
                        : ''
                    }`}
                  >
                    {tx.type === 'transfer'
                      ? formatMoney(tx.amountMinor, cur, hidden)
                      : formatMoney(
                          tx.type === 'income' ? tx.amountMinor : -tx.amountMinor,
                          cur,
                          hidden,
                          { signed: true }
                        )}
                  </span>
                  <button
                    onClick={() => deleteTransaction(tx.id)}
                    aria-label={`Удалить операцию ${tx.title}`}
                    className="w-9 h-9 rounded-lg hover:bg-[var(--red-tint)] text-[var(--muted)] hover:text-[var(--red)] flex items-center justify-center"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
            );
          })
        )}
      </div>

      {/* Transaction Detail / Edit / Refund / Split Modal */}
      {activeTx && (
        <div
          className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
          onClick={() => setActiveTx(null)}
        >
          <section
            role="dialog"
            aria-modal="true"
            onClick={(e) => e.stopPropagation()}
            className="w-full md:max-w-lg bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl max-h-[90dvh] overflow-y-auto space-y-4"
          >
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-bold">
                {modalMode === 'edit'
                  ? 'Редактировать операцию'
                  : modalMode === 'refund'
                  ? 'Возврат средств'
                  : modalMode === 'split'
                  ? 'Разделить чек'
                  : 'Детали операции'}
              </h2>
              <button
                onClick={() => setActiveTx(null)}
                className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            {modalMode === 'detail' && (
              <div className="space-y-4">
                <div className="p-4 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-1">
                  <div className="text-xs text-[var(--muted)]">
                    {activeTx.category} · {formatDateRu(activeTx.date)}
                  </div>
                  <div className="font-mono-num text-2xl font-bold">
                    {formatMoney(activeTx.amountMinor, 'RUB', hidden)}
                  </div>
                  <div className="text-sm font-semibold">{activeTx.title}</div>
                  {activeTx.note && (
                    <div className="text-xs text-[var(--muted)]">{activeTx.note}</div>
                  )}
                  {activeTx.receiptDataUrl && (
                    <img
                      src={activeTx.receiptDataUrl}
                      alt={activeTx.receiptName ?? 'Чек'}
                      className="mt-3 max-h-48 rounded-lg object-contain border border-[var(--line)]"
                    />
                  )}
                </div>

                {activeTx.splits && activeTx.splits.length > 0 && (
                  <div className="space-y-1 text-xs">
                    <div className="font-bold text-[var(--muted)]">Доли чека:</div>
                    {activeTx.splits.map((s) => (
                      <div key={s.id} className="flex justify-between">
                        <span>{s.category}</span>
                        <span className="font-mono-num font-semibold">
                          {formatMoney(s.amountMinor, 'RUB', hidden)}
                        </span>
                      </div>
                    ))}
                  </div>
                )}

                <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                  {activeTx.type !== 'transfer' && (
                    <button
                      onClick={() => setModalMode('edit')}
                      className="h-10 px-3 rounded-xl border border-[var(--line)] text-xs font-semibold flex items-center justify-center gap-1.5"
                    >
                      <Edit3 className="w-3.5 h-3.5" />
                      <span>Изменить</span>
                    </button>
                  )}
                  {activeTx.type === 'expense' && (
                    <>
                      <button
                        onClick={() => setModalMode('refund')}
                        className="h-10 px-3 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold flex items-center justify-center gap-1.5"
                      >
                        <RotateCcw className="w-3.5 h-3.5" />
                        <span>Возврат</span>
                      </button>
                      <button
                        onClick={() => setModalMode('split')}
                        className="h-10 px-3 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold flex items-center justify-center gap-1.5"
                      >
                        <Split className="w-3.5 h-3.5" />
                        <span>Разделить</span>
                      </button>
                    </>
                  )}
                </div>
              </div>
            )}

            {modalMode === 'edit' && (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const minor = parseAmountInputToMinor(editAmountStr);
                  if (!minor) return showToast('Введите корректную сумму', { tone: 'error' });
                  const res = editTransaction(activeTx.id, {
                    title: editTitle.trim() || editCategory,
                    category: editCategory,
                    amountMinor: minor,
                    date: editDate,
                  });
                  if (res.ok) setActiveTx(null);
                  else showToast(res.error ?? 'Ошибка', { tone: 'error' });
                }}
                className="space-y-3"
              >
                <input
                  type="text"
                  value={editTitle}
                  onChange={(e) => setEditTitle(e.target.value)}
                  placeholder="Название"
                  className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
                />
                <input
                  type="text"
                  value={editCategory}
                  onChange={(e) => setEditCategory(e.target.value)}
                  placeholder="Категория"
                  className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
                />
                <div className="grid grid-cols-2 gap-2">
                  <input
                    type="text"
                    inputMode="decimal"
                    value={editAmountStr}
                    onChange={(e) => setEditAmountStr(e.target.value)}
                    placeholder="Сумма"
                    className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-mono-num"
                  />
                  <input
                    type="date"
                    value={editDate}
                    onChange={(e) => setEditDate(e.target.value)}
                    className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
                  />
                </div>
                <div className="flex gap-2">
                  <button
                    type="button"
                    onClick={() => setModalMode('detail')}
                    className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs font-semibold"
                  >
                    Назад
                  </button>
                  <button
                    type="submit"
                    className="flex-1 h-10 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                  >
                    Сохранить
                  </button>
                </div>
              </form>
            )}

            {modalMode === 'refund' && (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const minor = parseAmountInputToMinor(refundAmountStr);
                  if (!minor) return showToast('Введите сумму возврата', { tone: 'error' });
                  const res = refundTransaction(activeTx.id, minor, activeTx.accountId);
                  if (res.ok) setActiveTx(null);
                  else showToast(res.error ?? 'Ошибка возврата', { tone: 'error' });
                }}
                className="space-y-3"
              >
                <p className="text-xs text-[var(--muted)]">
                  Возврат создаст связанную приходную операцию и скорректирует расходы категории «
                  {activeTx.category}».
                </p>
                <input
                  type="text"
                  inputMode="decimal"
                  value={refundAmountStr}
                  onChange={(e) => setRefundAmountStr(e.target.value)}
                  placeholder="Сумма возврата, ₽"
                  className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-mono-num"
                />
                <div className="flex gap-2">
                  <button
                    type="button"
                    onClick={() => setModalMode('detail')}
                    className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs font-semibold"
                  >
                    Назад
                  </button>
                  <button
                    type="submit"
                    className="flex-1 h-10 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                  >
                    Оформить возврат
                  </button>
                </div>
              </form>
            )}

            {modalMode === 'split' && (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const splits: TransactionSplit[] = [];
                  for (let i = 0; i < splitRows.length; i++) {
                    const m = parseAmountInputToMinor(splitRows[i].amountStr);
                    if (!m) return showToast('Проверьте суммы долей', { tone: 'error' });
                    splits.push({
                      id: `sp-${i}`,
                      category: splitRows[i].category.trim() || 'Другое',
                      amountMinor: m,
                    });
                  }
                  const res = splitTransaction(activeTx.id, splits);
                  if (res.ok) setActiveTx(null);
                  else showToast(res.error ?? 'Ошибка разделения', { tone: 'error' });
                }}
                className="space-y-3"
              >
                <p className="text-xs text-[var(--muted)]">
                  Сумма долей должна точно равняться{' '}
                  <b>{formatMoney(activeTx.amountMinor, 'RUB', hidden)}</b>.
                </p>
                {splitRows.map((row, idx) => (
                  <div key={idx} className="grid grid-cols-2 gap-2">
                    <input
                      type="text"
                      value={row.category}
                      onChange={(e) =>
                        setSplitRows((prev) =>
                          prev.map((r, i) => (i === idx ? { ...r, category: e.target.value } : r))
                        )
                      }
                      placeholder="Категория"
                      className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs"
                    />
                    <input
                      type="text"
                      inputMode="decimal"
                      value={row.amountStr}
                      onChange={(e) =>
                        setSplitRows((prev) =>
                          prev.map((r, i) => (i === idx ? { ...r, amountStr: e.target.value } : r))
                        )
                      }
                      placeholder="Сумма"
                      className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs font-mono-num"
                    />
                  </div>
                ))}
                <button
                  type="button"
                  onClick={() =>
                    setSplitRows((prev) => [...prev, { category: 'Другое', amountStr: '0' }])
                  }
                  className="text-xs font-semibold text-[var(--accent)]"
                >
                  + Добавить долю
                </button>
                <div className="flex gap-2">
                  <button
                    type="button"
                    onClick={() => setModalMode('detail')}
                    className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs font-semibold"
                  >
                    Назад
                  </button>
                  <button
                    type="submit"
                    className="flex-1 h-10 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                  >
                    Сохранить разделение
                  </button>
                </div>
              </form>
            )}
          </section>
        </div>
      )}
    </div>
  );
};

export const AccountsView: React.FC = () => {
  const { state, selectedAccountId, setSelectedAccountId, addAccount, reconcileAccount } =
    useMeAxis();

  const [newName, setNewName] = useState('');
  const [newBalance, setNewBalance] = useState('');
  const [newCurrency, setNewCurrency] = useState('RUB');
  const [newType, setNewType] = useState<AccountType>('card');
  const [reconcileStr, setReconcileStr] = useState('');
  const [reconcileOpenId, setReconcileOpenId] = useState<string | null>(null);

  const hidden = state.settings.privacyHideAmounts;
  const activeAccounts = state.accounts.filter((a) => !a.isArchived);
  const selected =
    activeAccounts.find((a) => a.id === selectedAccountId) ?? activeAccounts[0];

  const handleAdd = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newName.trim()) return;
    const minor = newBalance.trim() ? parseAmountInputToMinor(newBalance) ?? 0 : 0;
    addAccount({
      name: newName.trim(),
      type: newType,
      currency: newCurrency,
      balanceMinor: minor,
      visibility: 'personal',
      spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
    });
    setNewName('');
    setNewBalance('');
  };

  const handleReconcile = (e: React.FormEvent) => {
    e.preventDefault();
    if (!reconcileOpenId) return;
    const clean = reconcileStr.trim().replace(/\s+/g, '').replace(',', '.');
    const num = Number.parseFloat(clean);
    if (!Number.isFinite(num)) return;
    reconcileAccount(reconcileOpenId, Math.round(num * 100));
    setReconcileOpenId(null);
    setReconcileStr('');
  };

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Добавить счёт</h2>
        <form onSubmit={handleAdd} className="flex flex-wrap gap-2">
          <input
            type="text"
            value={newName}
            onChange={(e) => setNewName(e.target.value)}
            placeholder="Название счёта"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <select
            value={newType}
            onChange={(e) => setNewType(e.target.value as AccountType)}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="card">Карта</option>
            <option value="cash">Наличные</option>
            <option value="savings">Накопительный</option>
            <option value="credit">Кредитный</option>
          </select>
          <select
            value={newCurrency}
            onChange={(e) => setNewCurrency(e.target.value)}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="RUB">RUB</option>
            <option value="USD">USD</option>
            <option value="EUR">EUR</option>
            <option value="KZT">KZT</option>
          </select>
          <input
            type="text"
            inputMode="decimal"
            value={newBalance}
            onChange={(e) => setNewBalance(e.target.value)}
            placeholder="Остаток"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Создать
          </button>
        </form>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
        <div className="lg:col-span-5 rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
          {activeAccounts.map((acc) => (
            <button
              key={acc.id}
              onClick={() => setSelectedAccountId(acc.id)}
              className={`w-full px-4 py-3.5 flex items-center justify-between gap-3 text-left transition-colors ${
                selected?.id === acc.id ? 'bg-[var(--tint)]/50' : 'hover:bg-[var(--raised)]'
              }`}
            >
              <div className="flex items-center gap-3 min-w-0">
                <span className="w-9 h-9 rounded-xl bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                  <CreditCard className="w-4 h-4" />
                </span>
                <div className="min-w-0">
                  <div className="text-sm font-semibold truncate">{acc.name}</div>
                  <div className="text-xs text-[var(--muted)]">
                    {acc.currency} · {acc.visibility === 'shared' ? 'Общий' : 'Личный'}
                  </div>
                </div>
              </div>
              <span className="font-mono-num text-sm font-bold shrink-0">
                {formatMoney(acc.balanceMinor, acc.currency, hidden)}
              </span>
            </button>
          ))}
        </div>

        {selected && (
          <div className="lg:col-span-7 rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4">
            <div className="flex items-start justify-between gap-3">
              <div>
                <div className="text-xs text-[var(--muted)]">
                  {selected.currency} · Последняя сверка:{' '}
                  {selected.reconciledAt ? formatDateRu(selected.reconciledAt) : 'не выполнялась'}
                </div>
                <h2 className="text-xl font-bold mt-0.5">{selected.name}</h2>
                <div className="font-mono-num text-3xl font-extrabold mt-2">
                  {formatMoney(selected.balanceMinor, selected.currency, hidden)}
                </div>
              </div>
              <button
                onClick={() => {
                  setReconcileOpenId(selected.id);
                  setReconcileStr(String(selected.balanceMinor / 100).replace('.', ','));
                }}
                className="h-10 px-3.5 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold shrink-0"
              >
                Сверить баланс
              </button>
            </div>

            {reconcileOpenId === selected.id && (
              <form
                onSubmit={handleReconcile}
                className="p-3.5 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-2.5"
              >
                <div className="text-xs font-semibold">Фактический остаток ({selected.currency})</div>
                <p className="text-xs text-[var(--muted)]">
                  Разница будет оформлена подтверждённой корректирующей операцией в истории.
                </p>
                <div className="flex gap-2">
                  <input
                    type="text"
                    inputMode="decimal"
                    value={reconcileStr}
                    onChange={(e) => setReconcileStr(e.target.value)}
                    className="flex-1 h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm font-mono-num"
                  />
                  <button
                    type="submit"
                    className="h-10 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                  >
                    Применить
                  </button>
                  <button
                    type="button"
                    onClick={() => setReconcileOpenId(null)}
                    className="h-10 px-3 rounded-xl border border-[var(--line)] text-xs"
                  >
                    Отмена
                  </button>
                </div>
              </form>
            )}

            <div className="pt-2 border-t border-[var(--line)]">
              <div className="text-xs font-bold text-[var(--muted)] mb-2">
                Операции по счёту
              </div>
              <div className="divide-y divide-[var(--line)]">
                {state.transactions
                  .filter(
                    (tx) => tx.accountId === selected.id || tx.toAccountId === selected.id
                  )
                  .slice(0, 6)
                  .map((tx) => (
                    <div key={tx.id} className="py-2 flex items-center justify-between gap-2 text-sm">
                      <div className="min-w-0">
                        <div className="font-medium truncate">{tx.title}</div>
                        <div className="text-xs text-[var(--muted)]">{formatDateRu(tx.date)}</div>
                      </div>
                      <span className="font-mono-num font-semibold shrink-0">
                        {formatMoney(tx.amountMinor, selected.currency, hidden)}
                      </span>
                    </div>
                  ))}
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export const BudgetsView: React.FC = () => {
  const { state, updateBudgetLimit, addBudget } = useMeAxis();
  const [cat, setCat] = useState('');
  const [limitStr, setLimitStr] = useState('');
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editStr, setEditStr] = useState('');

  const monthKey = todayIsoDate().slice(0, 7);
  const hidden = state.settings.privacyHideAmounts;
  const rows = useMemo(
    () => calculateBudgetSpent(state.budgets, state.transactions, monthKey),
    [state.budgets, state.transactions, monthKey]
  );

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Добавить лимит категории</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const minor = parseAmountInputToMinor(limitStr);
            if (!cat.trim() || !minor) return;
            addBudget(cat, minor);
            setCat('');
            setLimitStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={cat}
            onChange={(e) => setCat(e.target.value)}
            placeholder="Категория (например: Здоровье)"
            className="flex-1 min-w-[180px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            inputMode="decimal"
            value={limitStr}
            onChange={(e) => setLimitStr(e.target.value)}
            placeholder="Лимит, ₽"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="space-y-3">
        {rows.map((b) => (
          <div
            key={b.id}
            className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2.5"
          >
            <div className="flex items-center justify-between gap-2">
              <div>
                <h3 className="text-base font-bold">{b.category}</h3>
                <div className="text-xs text-[var(--muted)] tabular-nums">
                  Потрачено {formatMoney(b.spentMinor, 'RUB', hidden)} из{' '}
                  {formatMoney(b.limitMinor, 'RUB', hidden)}
                </div>
              </div>
              <div className="flex items-center gap-2">
                <span
                  className={`font-mono-num text-sm font-bold ${
                    b.percent >= 100
                      ? 'text-[var(--red)]'
                      : b.percent >= 80
                      ? 'text-[var(--amber)]'
                      : 'text-[var(--green)]'
                  }`}
                >
                  {b.percent}%
                </span>
                <button
                  onClick={() => {
                    setEditingId(editingId === b.id ? null : b.id);
                    setEditStr(String(b.limitMinor / 100));
                  }}
                  className="h-8 px-2.5 rounded-lg border border-[var(--line)] text-xs font-semibold"
                >
                  Лимит
                </button>
              </div>
            </div>

            <div className="h-2 rounded-full bg-[var(--raised)] overflow-hidden">
              <div
                className={`h-full rounded-full ${
                  b.percent >= 100
                    ? 'bg-[var(--red)]'
                    : b.percent >= 80
                    ? 'bg-[var(--amber)]'
                    : 'bg-[var(--accent)]'
                }`}
                style={{ width: `${Math.min(100, b.percent)}%` }}
              />
            </div>

            {editingId === b.id && (
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const minor = parseAmountInputToMinor(editStr);
                  if (!minor) return;
                  updateBudgetLimit(b.id, minor);
                  setEditingId(null);
                }}
                className="flex gap-2 pt-1"
              >
                <input
                  type="text"
                  inputMode="decimal"
                  value={editStr}
                  onChange={(e) => setEditStr(e.target.value)}
                  className="flex-1 h-9 px-3 rounded-lg border border-[var(--line)] bg-[var(--bg)] text-sm font-mono-num"
                />
                <button
                  type="submit"
                  className="h-9 px-3.5 rounded-lg bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                >
                  Сохранить
                </button>
              </form>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};

export const MonthlyPlanView: React.FC = () => {
  const { state, togglePlanItemDone, addPlanItem } = useMeAxis();
  const [title, setTitle] = useState('');
  const [amountStr, setAmountStr] = useState('');
  const [kind, setKind] = useState<'income' | 'mandatory' | 'saving'>('mandatory');

  const monthKey = todayIsoDate().slice(0, 7);
  const hidden = state.settings.privacyHideAmounts;
  const items = state.planItems.filter((p) => p.monthKey === monthKey);

  const plannedIncome = items
    .filter((i) => i.kind === 'income')
    .reduce((s, i) => s + i.plannedMinor, 0);
  const plannedOut = items
    .filter((i) => i.kind !== 'income')
    .reduce((s, i) => s + i.plannedMinor, 0);

  return (
    <div className="space-y-4">
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <div className="text-xs text-[var(--muted)]">План доходов</div>
          <div className="font-mono-num text-xl font-bold text-[var(--green)] mt-1">
            {formatMoney(plannedIncome, 'RUB', hidden)}
          </div>
        </div>
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <div className="text-xs text-[var(--muted)]">Обязательства и резервы</div>
          <div className="font-mono-num text-xl font-bold text-[var(--red)] mt-1">
            {formatMoney(plannedOut, 'RUB', hidden)}
          </div>
        </div>
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <div className="text-xs text-[var(--muted)]">Плановый остаток</div>
          <div className="font-mono-num text-xl font-bold mt-1">
            {formatMoney(plannedIncome - plannedOut, 'RUB', hidden)}
          </div>
        </div>
      </div>

      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Добавить статью плана</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const minor = parseAmountInputToMinor(amountStr);
            if (!title.trim() || !minor) return;
            addPlanItem({
              title: title.trim(),
              kind,
              monthKey,
              plannedMinor: minor,
              actualMinor: 0,
              done: false,
            });
            setTitle('');
            setAmountStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="Статья плана"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <select
            value={kind}
            onChange={(e) => setKind(e.target.value as 'income' | 'mandatory' | 'saving')}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="mandatory">Обязательный расход</option>
            <option value="income">Ожидаемый доход</option>
            <option value="saving">Накопление / резерв</option>
          </select>
          <input
            type="text"
            inputMode="decimal"
            value={amountStr}
            onChange={(e) => setAmountStr(e.target.value)}
            placeholder="Сумма, ₽"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {items.map((item) => (
          <div key={item.id} className="px-4 py-3 flex items-center justify-between gap-3">
            <button
              onClick={() => togglePlanItemDone(item.id)}
              className="flex items-center gap-3 text-left min-w-0 flex-1"
            >
              <span
                className={`w-6 h-6 rounded-lg border flex items-center justify-center shrink-0 ${
                  item.done
                    ? 'bg-[var(--green)] border-[var(--green)] text-white'
                    : 'border-[var(--line)]'
                }`}
              >
                {item.done && <Check className="w-4 h-4" />}
              </span>
              <div className="min-w-0">
                <div
                  className={`text-sm font-semibold ${
                    item.done ? 'line-through text-[var(--muted)]' : ''
                  }`}
                >
                  {item.title}
                </div>
                <div className="text-xs text-[var(--muted)]">
                  {item.kind === 'income'
                    ? 'Доход'
                    : item.kind === 'saving'
                    ? 'Резерв'
                    : 'Обязательный платёж'}
                </div>
              </div>
            </button>
            <span className="font-mono-num text-sm font-bold shrink-0">
              {formatMoney(item.plannedMinor, 'RUB', hidden)}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
};

export const RecurringPaymentsView: React.FC = () => {
  const { state, payRecurringPayment, skipRecurringPayment, addRecurringPayment } = useMeAxis();
  const [title, setTitle] = useState('');
  const [amountStr, setAmountStr] = useState('');
  const [nextDate, setNextDate] = useState(todayIsoDate());
  const [recType, setRecType] = useState<'expense' | 'income'>('expense');
  const hidden = state.settings.privacyHideAmounts;

  const monthlyTotal = state.recurringPayments
    .filter((r) => r.active && r.type === 'expense' && r.cadence === 'monthly')
    .reduce((s, r) => s + r.amountMinor, 0);

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] flex items-center justify-between">
        <div>
          <div className="text-xs text-[var(--muted)]">Ежемесячные списания</div>
          <div className="font-mono-num text-2xl font-bold mt-0.5">
            {formatMoney(monthlyTotal, 'RUB', hidden)}
          </div>
        </div>
        <div className="text-xs text-[var(--muted)]">
          Оплата создаёт одну операцию и сдвигает дату
        </div>
      </div>

      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Новый регулярный платёж</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const minor = parseAmountInputToMinor(amountStr);
            if (!title.trim() || !minor) return;
            addRecurringPayment({
              title: title.trim(),
              category: recType === 'income' ? 'Зарплата' : 'Сервисы',
              amountMinor: minor,
              nextDate,
              cadence: 'monthly',
              accountId: state.accounts[0]?.id ?? 'acc-1',
              active: true,
              type: recType,
            });
            setTitle('');
            setAmountStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="Название подписки или платежа"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <select
            value={recType}
            onChange={(e) => setRecType(e.target.value as 'expense' | 'income')}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="expense">Списание</option>
            <option value="income">Поступление</option>
          </select>
          <input
            type="text"
            inputMode="decimal"
            value={amountStr}
            onChange={(e) => setAmountStr(e.target.value)}
            placeholder="Сумма, ₽"
            className="w-28 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="date"
            value={nextDate}
            onChange={(e) => setNextDate(e.target.value)}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {state.recurringPayments.map((rec) => (
          <div
            key={rec.id}
            className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
          >
            <div className="min-w-0">
              <div className="text-sm font-bold">{rec.title}</div>
              <div className="text-xs text-[var(--muted)] tabular-nums">
                Следующая дата: {formatDateRu(rec.nextDate)} · {rec.category}
              </div>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              <span
                className={`font-mono-num text-sm font-bold mr-2 ${
                  rec.type === 'income' ? 'text-[var(--green)]' : 'text-[var(--red)]'
                }`}
              >
                {formatMoney(rec.amountMinor, 'RUB', hidden)}
              </span>
              <button
                onClick={() => skipRecurringPayment(rec.id)}
                className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-semibold hover:bg-[var(--raised)]"
              >
                Пропустить
              </button>
              <button
                onClick={() => payRecurringPayment(rec.id)}
                className="h-9 px-3.5 rounded-lg bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
              >
                {rec.type === 'income' ? 'Зачислить' : 'Оплатить'}
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

export const DebtsAndLoansView: React.FC<{ mode: 'debts' | 'loans' }> = ({ mode }) => {
  const { state, addDebtPayment, addDebt, addLoan } = useMeAxis();
  const hidden = state.settings.privacyHideAmounts;
  const [selectedLoanId, setSelectedLoanId] = useState(state.loans[0]?.id ?? '');

  // Debt form
  const [counterparty, setCounterparty] = useState('');
  const [debtDir, setDebtDir] = useState<'owed_by_me' | 'owed_to_me'>('owed_by_me');
  const [debtAmountStr, setDebtAmountStr] = useState('');

  // Loan form
  const [loanTitle, setLoanTitle] = useState('');
  const [loanPrincipalStr, setLoanPrincipalStr] = useState('');
  const [loanRate, setLoanRate] = useState('12');
  const [loanTerm, setLoanTerm] = useState('12');

  if (mode === 'loans') {
    const loan = state.loans.find((l) => l.id === selectedLoanId) ?? state.loans[0];
    const schedule = loan ? buildLoanSchedule(loan) : [];

    return (
      <div className="space-y-4">
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <h2 className="text-base font-bold mb-3">Добавить кредит / рассрочку</h2>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              const principal = parseAmountInputToMinor(loanPrincipalStr);
              const rate = Number.parseFloat(loanRate);
              const term = Number.parseInt(loanTerm, 10);
              if (!loanTitle.trim() || !principal || !Number.isFinite(rate) || !term) return;
              addLoan({
                title: loanTitle.trim(),
                principalMinor: principal,
                remainingMinor: principal,
                annualRatePercent: rate,
                termMonths: term,
                startDate: todayIsoDate(),
                scheduleType: 'annuity',
              });
              setLoanTitle('');
              setLoanPrincipalStr('');
            }}
            className="flex flex-wrap gap-2"
          >
            <input
              type="text"
              value={loanTitle}
              onChange={(e) => setLoanTitle(e.target.value)}
              placeholder="Название кредита"
              className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <input
              type="text"
              inputMode="decimal"
              value={loanPrincipalStr}
              onChange={(e) => setLoanPrincipalStr(e.target.value)}
              placeholder="Сумма, ₽"
              className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <input
              type="number"
              step="0.1"
              value={loanRate}
              onChange={(e) => setLoanRate(e.target.value)}
              placeholder="% год."
              className="w-24 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <input
              type="number"
              min={1}
              value={loanTerm}
              onChange={(e) => setLoanTerm(e.target.value)}
              placeholder="Мес."
              className="w-24 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <button
              type="submit"
              className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
            >
              Добавить
            </button>
          </form>
        </div>

        {state.loans.map((l) => (
          <button
            key={l.id}
            onClick={() => setSelectedLoanId(l.id)}
            className={`w-full text-left rounded-2xl p-4 border transition-colors ${
              loan?.id === l.id
                ? 'bg-[var(--tint)]/40 border-[var(--accent)]'
                : 'bg-[var(--surface)] border-[var(--line)]'
            }`}
          >
            <div className="flex items-center justify-between gap-2">
              <div className="text-base font-bold">{l.title}</div>
              <div className="font-mono-num text-lg font-bold">
                {formatMoney(l.remainingMinor, 'RUB', hidden)}
              </div>
            </div>
            <div className="text-xs text-[var(--muted)] mt-1 tabular-nums">
              Ставка: {l.annualRatePercent}% · Срок: {l.termMonths} мес. · Старт:{' '}
              {formatDateRu(l.startDate)}
            </div>
          </button>
        ))}

        {loan && (
          <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] overflow-x-auto">
            <h2 className="text-base font-bold mb-3">График платежей (расчёт)</h2>
            <table className="w-full text-xs text-left">
              <thead>
                <tr className="border-b border-[var(--line)] text-[var(--muted)]">
                  <th className="py-2 pr-3">№</th>
                  <th className="py-2 pr-3">Дата</th>
                  <th className="py-2 pr-3 text-right">Платёж</th>
                  <th className="py-2 pr-3 text-right">Тело</th>
                  <th className="py-2 pr-3 text-right">Проценты</th>
                  <th className="py-2 text-right">Остаток</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[var(--line)] font-mono-num">
                {schedule.map((row) => (
                  <tr key={row.index}>
                    <td className="py-2 pr-3">{row.index}</td>
                    <td className="py-2 pr-3">{formatDateRu(row.date)}</td>
                    <td className="py-2 pr-3 text-right font-semibold">
                      {formatMoney(row.paymentMinor, 'RUB', hidden)}
                    </td>
                    <td className="py-2 pr-3 text-right">
                      {formatMoney(row.principalMinor, 'RUB', hidden)}
                    </td>
                    <td className="py-2 pr-3 text-right text-[var(--muted)]">
                      {formatMoney(row.interestMinor, 'RUB', hidden)}
                    </td>
                    <td className="py-2 text-right">
                      {formatMoney(row.remainingMinor, 'RUB', hidden)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Новый долг</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const minor = parseAmountInputToMinor(debtAmountStr);
            if (!counterparty.trim() || !minor) return;
            addDebt({
              counterparty: counterparty.trim(),
              direction: debtDir,
              amountMinor: minor,
              dueDate: null,
            });
            setCounterparty('');
            setDebtAmountStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={counterparty}
            onChange={(e) => setCounterparty(e.target.value)}
            placeholder="Контрагент / имя"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <select
            value={debtDir}
            onChange={(e) => setDebtDir(e.target.value as 'owed_by_me' | 'owed_to_me')}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="owed_by_me">Я должен</option>
            <option value="owed_to_me">Мне должны</option>
          </select>
          <input
            type="text"
            inputMode="decimal"
            value={debtAmountStr}
            onChange={(e) => setDebtAmountStr(e.target.value)}
            placeholder="Сумма, ₽"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="space-y-3">
        {state.debts.map((d) => {
          const remaining = Math.max(0, d.amountMinor - d.paidMinor);
          return (
            <div
              key={d.id}
              className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] flex flex-col sm:flex-row sm:items-center justify-between gap-3"
            >
              <div>
                <div className="text-xs font-semibold text-[var(--muted)]">
                  {d.direction === 'owed_to_me' ? 'Мне должны' : 'Я должен'}
                  {d.dueDate ? ` · до ${formatDateRu(d.dueDate)}` : ''}
                </div>
                <div className="text-base font-bold mt-0.5">{d.counterparty}</div>
                {d.note && <div className="text-xs text-[var(--muted)]">{d.note}</div>}
              </div>
              <div className="flex items-center gap-3 shrink-0">
                <div className="text-right">
                  <div
                    className={`font-mono-num text-lg font-bold ${
                      d.direction === 'owed_to_me' ? 'text-[var(--green)]' : 'text-[var(--red)]'
                    }`}
                  >
                    {formatMoney(remaining, 'RUB', hidden)}
                  </div>
                  <div className="text-[11px] text-[var(--muted)] tabular-nums">
                    из {formatMoney(d.amountMinor, 'RUB', hidden)}
                  </div>
                </div>
                {!d.closed && (
                  <button
                    onClick={() => addDebtPayment(d.id, remaining)}
                    className="h-9 px-3 rounded-lg bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
                  >
                    Закрыть
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
};

export const ForecastView: React.FC = () => {
  const { state } = useMeAxis();
  const today = todayIsoDate();
  const hidden = state.settings.privacyHideAmounts;
  const totalBalanceMinor = state.accounts
    .filter((a) => !a.isArchived && a.currency === 'RUB')
    .reduce((s, a) => s + a.balanceMinor, 0);

  const forecast = useMemo(
    () =>
      calculateCashflowForecast({
        currentBalanceMinor: totalBalanceMinor,
        recurringPayments: state.recurringPayments,
        todayDate: today,
      }),
    [totalBalanceMinor, state.recurringPayments, today]
  );

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <div className="text-xs text-[var(--muted)]">Текущие RUB-остатки</div>
        <div className="font-mono-num text-2xl font-bold mt-1">
          {formatMoney(totalBalanceMinor, 'RUB', hidden)}
        </div>
        <p className="text-xs text-[var(--muted)] mt-2">
          Прогноз учитывает только известные регулярные поступления и обязательные платежи.
        </p>
      </div>

      <div className="space-y-3">
        {forecast.map((pt) => (
          <div
            key={pt.days}
            className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2.5"
          >
            <div className="flex items-center justify-between">
              <div>
                <h2 className="text-base font-bold">Через {pt.days} дней</h2>
                <div className="text-xs text-[var(--muted)]">{formatDateRu(pt.targetDate)}</div>
              </div>
              <div className="font-mono-num text-xl font-bold">
                {formatMoney(pt.projectedBalanceMinor, 'RUB', hidden)}
              </div>
            </div>

            {pt.events.length > 0 && (
              <div className="pt-2 border-t border-[var(--line)] space-y-1 text-xs">
                {pt.events.map((ev, idx) => (
                  <div key={idx} className="flex justify-between gap-2">
                    <span className="text-[var(--muted)]">
                      {formatDateRu(ev.date)} · {ev.title}
                    </span>
                    <span
                      className={`font-mono-num font-semibold ${
                        ev.type === 'income' ? 'text-[var(--green)]' : 'text-[var(--red)]'
                      }`}
                    >
                      {formatMoney(
                        ev.type === 'income' ? ev.amountMinor : -ev.amountMinor,
                        'RUB',
                        hidden,
                        { signed: true }
                      )}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};

export const EnvelopesView: React.FC = () => {
  const { state, addEnvelope, reallocateEnvelope, showToast } = useMeAxis();
  const [name, setName] = useState('');
  const [amountStr, setAmountStr] = useState('');
  const [targetStr, setTargetStr] = useState('');
  const [fromId, setFromId] = useState(state.envelopes[0]?.id ?? '');
  const [toId, setToId] = useState(state.envelopes[1]?.id ?? '');
  const [moveStr, setMoveStr] = useState('');

  const hidden = state.settings.privacyHideAmounts;
  const totalAccountsMinor = state.accounts
    .filter((a) => !a.isArchived && a.currency === 'RUB')
    .reduce((s, a) => s + a.balanceMinor, 0);
  const totalReservedMinor = state.envelopes.reduce((s, e) => s + e.reservedMinor, 0);
  const unallocatedMinor = totalAccountsMinor - totalReservedMinor;

  return (
    <div className="space-y-4">
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <div className="text-xs text-[var(--muted)]">Зарезервировано в конвертах</div>
          <div className="font-mono-num text-2xl font-bold mt-1">
            {formatMoney(totalReservedMinor, 'RUB', hidden)}
          </div>
        </div>
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <div className="text-xs text-[var(--muted)]">Нераспределённый остаток счетов</div>
          <div className="font-mono-num text-2xl font-bold mt-1">
            {formatMoney(unallocatedMinor, 'RUB', hidden)}
          </div>
        </div>
      </div>

      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Новый конверт</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const resMinor = amountStr.trim() ? parseAmountInputToMinor(amountStr) ?? 0 : 0;
            const tgtMinor = targetStr.trim() ? parseAmountInputToMinor(targetStr) : null;
            if (!name.trim()) return;
            addEnvelope(name.trim(), resMinor, tgtMinor);
            setName('');
            setAmountStr('');
            setTargetStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Название конверта"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            inputMode="decimal"
            value={amountStr}
            onChange={(e) => setAmountStr(e.target.value)}
            placeholder="Резерв, ₽"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            inputMode="decimal"
            value={targetStr}
            onChange={(e) => setTargetStr(e.target.value)}
            placeholder="Цель, ₽"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Создать
          </button>
        </form>
      </div>

      {state.envelopes.length >= 2 && (
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
          <h2 className="text-base font-bold mb-2">Перераспределение между конвертами</h2>
          <p className="text-xs text-[var(--muted)] mb-3">
            Виртуальное перемещение не меняет фактические остатки на банковских счетах.
          </p>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              const minor = parseAmountInputToMinor(moveStr);
              if (!minor) return showToast('Введите сумму больше нуля', { tone: 'error' });
              const res = reallocateEnvelope(fromId, toId, minor);
              if (res.ok) setMoveStr('');
              else showToast(res.error ?? 'Ошибка', { tone: 'error' });
            }}
            className="flex flex-wrap gap-2"
          >
            <select
              value={fromId}
              onChange={(e) => setFromId(e.target.value)}
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs"
            >
              {state.envelopes.map((e) => (
                <option key={e.id} value={e.id}>
                  Из: {e.name}
                </option>
              ))}
            </select>
            <select
              value={toId}
              onChange={(e) => setToId(e.target.value)}
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs"
            >
              {state.envelopes.map((e) => (
                <option key={e.id} value={e.id}>
                  В: {e.name}
                </option>
              ))}
            </select>
            <input
              type="text"
              inputMode="decimal"
              value={moveStr}
              onChange={(e) => setMoveStr(e.target.value)}
              placeholder="Сумма, ₽"
              className="w-28 h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-xs font-mono-num"
            />
            <button
              type="submit"
              className="h-10 px-4 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
            >
              Перенести
            </button>
          </form>
        </div>
      )}

      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        {state.envelopes.map((env) => {
          const pct = env.targetMinor
            ? Math.min(100, Math.round((env.reservedMinor / env.targetMinor) * 100))
            : null;
          return (
            <div
              key={env.id}
              className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2"
            >
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2">
                  <Folder className="w-4 h-4 text-[var(--accent)]" />
                  <h3 className="text-base font-bold">{env.name}</h3>
                </div>
                <span className="font-mono-num text-base font-bold">
                  {formatMoney(env.reservedMinor, 'RUB', hidden)}
                </span>
              </div>
              {env.note && <div className="text-xs text-[var(--muted)]">{env.note}</div>}
              {pct !== null && env.targetMinor && (
                <>
                  <div className="text-xs text-[var(--muted)] tabular-nums">
                    Цель: {formatMoney(env.targetMinor, 'RUB', hidden)} ({pct}%)
                  </div>
                  <div className="h-1.5 rounded-full bg-[var(--raised)] overflow-hidden">
                    <div
                      className="h-full bg-[var(--accent)] rounded-full"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                </>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
};

export const CategoriesView: React.FC = () => {
  const { state, addCategory } = useMeAxis();
  const [name, setName] = useState('');
  const [type, setType] = useState<'expense' | 'income'>('expense');
  const [keywords, setKeywords] = useState('');

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <h2 className="text-base font-bold mb-3">Новая категория и правило автоподбора</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!name.trim()) return;
            addCategory(
              name.trim(),
              type,
              keywords
                .split(',')
                .map((k) => k.trim())
                .filter(Boolean)
            );
            setName('');
            setKeywords('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Название категории"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <select
            value={type}
            onChange={(e) => setType(e.target.value as 'expense' | 'income')}
            className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          >
            <option value="expense">Расход</option>
            <option value="income">Доход</option>
          </select>
          <input
            type="text"
            value={keywords}
            onChange={(e) => setKeywords(e.target.value)}
            placeholder="Ключевые слова через запятую"
            className="flex-1 min-w-[180px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {state.categories.map((c) => (
          <div key={c.id} className="px-4 py-3 flex items-center justify-between gap-3">
            <div>
              <div className="text-sm font-bold">{c.name}</div>
              <div className="text-xs text-[var(--muted)]">
                {c.type === 'income' ? 'Доход' : 'Расход'}
                {c.keywords.length > 0 ? ` · слова: ${c.keywords.join(', ')}` : ''}
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

export const ReportsAndClosingView: React.FC = () => {
  const { state, closeMonthSnapshot, navigate } = useMeAxis();
  const monthKey = todayIsoDate().slice(0, 7);
  const yearPrefix = todayIsoDate().slice(0, 4);
  const hidden = state.settings.privacyHideAmounts;

  const yearIncome = state.transactions
    .filter((t) => t.type === 'income' && t.date.startsWith(yearPrefix))
    .reduce((s, t) => s + t.amountMinor, 0);
  const yearExpense = state.transactions
    .filter((t) => t.type === 'expense' && t.date.startsWith(yearPrefix))
    .reduce((s, t) => s + t.amountMinor, 0);

  return (
    <div className="space-y-4">
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <div className="flex items-center justify-between gap-2">
          <div>
            <h2 className="text-base font-bold">Годовой отчёт ({yearPrefix})</h2>
            <p className="text-xs text-[var(--muted)]">Сводка по всем учётным операциям без переводов</p>
          </div>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
          <div>
            <div className="text-xs text-[var(--muted)]">Доходы</div>
            <div className="font-mono-num text-xl font-bold text-[var(--green)]">
              {formatMoney(yearIncome, 'RUB', hidden)}
            </div>
          </div>
          <div>
            <div className="text-xs text-[var(--muted)]">Расходы</div>
            <div className="font-mono-num text-xl font-bold text-[var(--red)]">
              {formatMoney(yearExpense, 'RUB', hidden)}
            </div>
          </div>
          <div>
            <div className="text-xs text-[var(--muted)]">Чистый результат</div>
            <div className="font-mono-num text-xl font-bold">
              {formatMoney(yearIncome - yearExpense, 'RUB', hidden, { signed: true })}
            </div>
          </div>
        </div>
      </section>

      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold">Закрытие месяца ({monthKey})</h2>
        <div className="divide-y divide-[var(--line)] text-sm">
          <button
            onClick={() => navigate('accounts')}
            className="w-full py-2.5 flex justify-between items-center text-left"
          >
            <span>1. Сверить остатки счетов</span>
            <span className="text-xs font-semibold text-[var(--accent)]">Перейти</span>
          </button>
          <button
            onClick={() => navigate('plan')}
            className="w-full py-2.5 flex justify-between items-center text-left"
          >
            <span>2. Проверить план месяца и резервы</span>
            <span className="text-xs font-semibold text-[var(--accent)]">Перейти</span>
          </button>
          <button
            onClick={() => navigate('payments')}
            className="w-full py-2.5 flex justify-between items-center text-left"
          >
            <span>3. Закрыть регулярные обязательства</span>
            <span className="text-xs font-semibold text-[var(--accent)]">Перейти</span>
          </button>
        </div>
        <button
          onClick={() => closeMonthSnapshot(monthKey)}
          className="w-full h-11 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
        >
          Зафиксировать закрытие {monthKey}
        </button>
      </section>

      {state.closedMonths.length > 0 && (
        <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-2">
          <h2 className="text-base font-bold">История закрытых месяцев</h2>
          <div className="divide-y divide-[var(--line)] text-sm">
            {state.closedMonths.map((cm) => (
              <div key={cm.monthKey} className="py-2.5 flex items-center justify-between">
                <div>
                  <div className="font-bold">{cm.monthKey}</div>
                  <div className="text-xs text-[var(--muted)]">
                    Закрыт {formatDateRu(cm.closedAt)}
                  </div>
                </div>
                <div className="text-right font-mono-num text-xs">
                  <div className="text-[var(--green)]">+{formatMoney(cm.incomeMinor, 'RUB', hidden)}</div>
                  <div className="text-[var(--red)]">−{formatMoney(cm.expenseMinor, 'RUB', hidden)}</div>
                </div>
              </div>
            ))}
          </div>
        </section>
      )}
    </div>
  );
};

export const RequestsView: React.FC = () => {
  const { state, addSpendingRequest, resolveSpendingRequest, showToast } = useMeAxis();
  const [title, setTitle] = useState('');
  const [amountStr, setAmountStr] = useState('');
  const [category, setCategory] = useState('Дом');
  const hidden = state.settings.privacyHideAmounts;
  const currentMember = state.members.find((m) => m.id === state.settings.currentMemberId);
  const canApprove = currentMember?.role === 'owner' || currentMember?.role === 'admin';

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
        <div className="text-xs text-[var(--muted)] mb-2">
          Активный профиль: <b>{currentMember?.name}</b> ({currentMember?.role})
        </div>
        <h2 className="text-base font-bold mb-3">Создать запрос на расход</h2>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            const minor = parseAmountInputToMinor(amountStr);
            if (!title.trim() || !minor) return;
            addSpendingRequest({
              title: title.trim(),
              category,
              amountMinor: minor,
              accountId: state.accounts[0]?.id ?? 'acc-1',
            });
            setTitle('');
            setAmountStr('');
          }}
          className="flex flex-wrap gap-2"
        >
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="На что нужен расход?"
            className="flex-1 min-w-[160px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            value={category}
            onChange={(e) => setCategory(e.target.value)}
            placeholder="Категория"
            className="w-32 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <input
            type="text"
            inputMode="decimal"
            value={amountStr}
            onChange={(e) => setAmountStr(e.target.value)}
            placeholder="Сумма, ₽"
            className="w-28 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
          />
          <button
            type="submit"
            className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
          >
            Отправить
          </button>
        </form>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {state.spendingRequests.map((req) => {
          const author = state.members.find((m) => m.id === req.requestedByMemberId)?.name ?? 'Участник';
          return (
            <div key={req.id} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div>
                <div className="text-sm font-bold">{req.title}</div>
                <div className="text-xs text-[var(--muted)]">
                  {author} · {req.category} · {formatDateRu(req.createdAt)}
                </div>
              </div>
              <div className="flex items-center gap-2 shrink-0">
                <span className="font-mono-num text-sm font-bold mr-2">
                  {formatMoney(req.amountMinor, 'RUB', hidden)}
                </span>
                {req.status === 'pending' ? (
                  <>
                    <button
                      disabled={!canApprove}
                      onClick={() => {
                        const res = resolveSpendingRequest(req.id, false);
                        if (!res.ok) showToast(res.error ?? 'Нет прав', { tone: 'error' });
                      }}
                      className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-semibold disabled:opacity-40"
                    >
                      Отклонить
                    </button>
                    <button
                      disabled={!canApprove}
                      onClick={() => {
                        const res = resolveSpendingRequest(req.id, true);
                        if (!res.ok) showToast(res.error ?? 'Нет прав', { tone: 'error' });
                      }}
                      className="h-9 px-3.5 rounded-lg bg-[var(--green)] text-white text-xs font-semibold disabled:opacity-40"
                    >
                      Одобрить
                    </button>
                  </>
                ) : (
                  <span
                    className={`text-xs font-semibold ${
                      req.status === 'approved' ? 'text-[var(--green)]' : 'text-[var(--red)]'
                    }`}
                  >
                    {req.status === 'approved' ? 'Одобрено' : 'Отклонено'}
                  </span>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
};
