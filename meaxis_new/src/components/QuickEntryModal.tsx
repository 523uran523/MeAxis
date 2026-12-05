import React, { useEffect, useMemo, useRef, useState } from 'react';
import { Delete, Paperclip, X } from 'lucide-react';
import { currencySymbol, formatMoney, parseAmountInputToMinor, todayIsoDate } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';
import type { TransactionType } from '../types/meaxis';

export const QuickEntryModal: React.FC = () => {
  const { state, quickEntry, closeQuickEntry, addTransaction, showToast } = useMeAxis();

  const [type, setType] = useState<TransactionType>('expense');
  const [amountStr, setAmountStr] = useState('');
  const [toAmountStr, setToAmountStr] = useState('');
  const [accountId, setAccountId] = useState('');
  const [toAccountId, setToAccountId] = useState('');
  const [category, setCategory] = useState('Продукты');
  const [date, setDate] = useState(todayIsoDate());
  const [note, setNote] = useState('');
  const [receiptName, setReceiptName] = useState<string | null>(null);
  const [receiptDataUrl, setReceiptDataUrl] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const receiptInputRef = useRef<HTMLInputElement | null>(null);

  const activeAccounts = state.accounts.filter((a) => !a.isArchived);

  const fromAccount = activeAccounts.find((a) => a.id === accountId);
  const toAccount = activeAccounts.find((a) => a.id === toAccountId);
  const isCrossCurrency =
    type === 'transfer' &&
    fromAccount &&
    toAccount &&
    fromAccount.currency !== toAccount.currency;

  const dynamicCategories = useMemo(() => {
    const list = state.categories
      .filter((c) => c.type === (type === 'income' ? 'income' : 'expense'))
      .map((c) => c.name);
    if (!list.includes('Другое')) list.push('Другое');
    return list;
  }, [state.categories, type]);

  useEffect(() => {
    if (!quickEntry.open) return;
    setType(quickEntry.initialType);
    setAmountStr('');
    setToAmountStr('');
    setDate(todayIsoDate());
    setNote('');
    setReceiptName(null);
    setReceiptDataUrl(null);
    setError(null);
    setSubmitting(false);
    const firstAcc = activeAccounts[0]?.id ?? '';
    const secondAcc = activeAccounts[1]?.id ?? firstAcc;
    setAccountId(firstAcc);
    setToAccountId(secondAcc);
    setCategory(quickEntry.initialType === 'income' ? 'Зарплата' : 'Продукты');
  }, [quickEntry.open, quickEntry.initialType]); // eslint-disable-line react-hooks/exhaustive-deps

  // Auto-suggest category based on note keywords
  useEffect(() => {
    if (type === 'transfer' || !note.trim()) return;
    const lower = note.toLowerCase();
    const matched = state.categories.find(
      (c) =>
        c.type === (type === 'income' ? 'income' : 'expense') &&
        c.keywords.some((kw) => lower.includes(kw.toLowerCase()))
    );
    if (matched) setCategory(matched.name);
  }, [note, type, state.categories]);

  if (!quickEntry.open) return null;

  const handleDigit = (key: string) => {
    setError(null);
    setAmountStr((prev) => {
      if (key === '⌫') return prev.slice(0, -1);
      if (key === ',') {
        if (prev.includes(',') || prev.includes('.')) return prev;
        return (prev || '0') + ',';
      }
      const normalized = prev.replace(',', '.');
      if (normalized.includes('.')) {
        const [, frac] = normalized.split('.');
        if (frac.length >= 2) return prev;
      }
      if (prev.length >= 12) return prev;
      if (prev === '0') return key;
      return prev + key;
    });
  };

  const handleReceiptPick = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (file.size > 2 * 1024 * 1024) {
      setError('Файл чека не должен превышать 2 МБ');
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      setReceiptName(file.name);
      setReceiptDataUrl(typeof reader.result === 'string' ? reader.result : null);
    };
    reader.readAsDataURL(file);
    e.target.value = '';
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (submitting) return;
    setError(null);

    const amountMinor = parseAmountInputToMinor(amountStr);
    if (!amountMinor) {
      setError('Введите корректную сумму больше нуля');
      return;
    }
    if (!accountId) {
      setError('Выберите счёт');
      return;
    }

    let toAmountMinor: number | null = null;
    if (isCrossCurrency) {
      toAmountMinor = parseAmountInputToMinor(toAmountStr);
      if (!toAmountMinor) {
        setError(`Укажите точную сумму зачисления в ${toAccount?.currency}`);
        return;
      }
    }

    setSubmitting(true);
    const title =
      type === 'transfer'
        ? `Перевод: ${fromAccount?.name ?? ''} → ${toAccount?.name ?? ''}`
        : note.trim() || category;

    const result = addTransaction({
      type,
      title,
      category: type === 'transfer' ? 'Перевод' : category,
      amountMinor,
      accountId,
      toAccountId: type === 'transfer' ? toAccountId : null,
      toAmountMinor,
      exchangeRate:
        isCrossCurrency && toAmountMinor ? Number((toAmountMinor / amountMinor).toFixed(4)) : null,
      date,
      note: note.trim() || undefined,
      receiptName,
      receiptDataUrl,
      tags: [],
      spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
    });

    setSubmitting(false);
    if (!result.ok) {
      setError(result.error ?? 'Ошибка сохранения');
      return;
    }
    closeQuickEntry();
  };

  const applyRecentPair = (pair: { accountId: string; category: string; type: TransactionType }) => {
    setType(pair.type);
    setAccountId(pair.accountId);
    setCategory(pair.category);
    showToast(`Выбрано: ${pair.category}`);
  };

  const curSym = currencySymbol(fromAccount?.currency ?? 'RUB');

  return (
    <div
      className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
      onClick={closeQuickEntry}
    >
      <section
        role="dialog"
        aria-modal="true"
        aria-label="Быстрый ввод операции"
        onClick={(e) => e.stopPropagation()}
        className="w-full md:max-w-lg bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl max-h-[92dvh] overflow-y-auto"
      >
        <div className="w-10 h-1 rounded-full bg-[var(--line)] mx-auto mb-3 md:hidden" />
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-xl font-bold tracking-tight">Быстрая операция</h2>
          <button
            onClick={closeQuickEntry}
            aria-label="Закрыть"
            className="w-11 h-11 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Type Segmented Control */}
        <div className="grid grid-cols-3 gap-1 p-1 bg-[var(--raised)] rounded-xl mb-4">
          {(
            [
              ['expense', 'Расход'],
              ['income', 'Доход'],
              ['transfer', 'Перевод'],
            ] as const
          ).map(([val, label]) => (
            <button
              key={val}
              type="button"
              onClick={() => {
                setType(val);
                setCategory(val === 'income' ? 'Зарплата' : 'Продукты');
                setError(null);
              }}
              className={`h-10 rounded-lg text-sm font-semibold transition-colors whitespace-nowrap ${
                type === val
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)] hover:text-[var(--ink)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        {/* Recent Pairs */}
        {state.settings.recentQuickPairs.length > 0 && type !== 'transfer' && (
          <div className="mb-4">
            <div className="text-xs text-[var(--muted)] mb-1.5">Недавние пары</div>
            <div className="flex gap-1.5 overflow-x-auto pb-1">
              {state.settings.recentQuickPairs.map((pair, idx) => {
                const accName = activeAccounts.find((a) => a.id === pair.accountId)?.name;
                if (!accName) return null;
                return (
                  <button
                    key={idx}
                    type="button"
                    onClick={() => applyRecentPair(pair)}
                    className="px-3 h-9 rounded-lg border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-medium whitespace-nowrap shrink-0"
                  >
                    {accName} · {pair.category}
                  </button>
                );
              })}
            </div>
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="qe-amount" className="block text-xs text-[var(--muted)] mb-1">
              Сумма ({curSym})
            </label>
            <input
              id="qe-amount"
              type="text"
              inputMode="decimal"
              value={amountStr}
              onChange={(e) => {
                setError(null);
                setAmountStr(e.target.value);
              }}
              placeholder="0,00"
              className="w-full h-14 px-4 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-center font-mono-num text-3xl font-bold text-[var(--ink)] focus:outline-2 focus:outline-[var(--accent)]"
            />
          </div>

          {error && (
            <div className="text-sm font-medium text-[var(--red)] bg-[var(--red-tint)] px-3 py-2 rounded-xl">
              {error}
            </div>
          )}

          {/* Account & Target Account */}
          <div className={`grid gap-3 ${type === 'transfer' ? 'grid-cols-2' : 'grid-cols-1'}`}>
            <div>
              <label htmlFor="qe-account" className="block text-xs text-[var(--muted)] mb-1">
                {type === 'transfer' ? 'Со счёта' : 'Счёт'}
              </label>
              <select
                id="qe-account"
                value={accountId}
                onChange={(e) => setAccountId(e.target.value)}
                className="w-full h-12 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-medium"
              >
                {activeAccounts.map((acc) => (
                  <option key={acc.id} value={acc.id}>
                    {acc.name} ({formatMoney(acc.balanceMinor, acc.currency, state.settings.privacyHideAmounts)})
                  </option>
                ))}
              </select>
            </div>

            {type === 'transfer' && (
              <div>
                <label htmlFor="qe-to-account" className="block text-xs text-[var(--muted)] mb-1">
                  На счёт
                </label>
                <select
                  id="qe-to-account"
                  value={toAccountId}
                  onChange={(e) => setToAccountId(e.target.value)}
                  className="w-full h-12 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-medium"
                >
                  {activeAccounts.map((acc) => (
                    <option key={acc.id} value={acc.id}>
                      {acc.name} ({formatMoney(acc.balanceMinor, acc.currency, state.settings.privacyHideAmounts)})
                    </option>
                  ))}
                </select>
              </div>
            )}
          </div>

          {/* Explicit Cross-Currency Destination Amount (no silent 1:1 fallback per TZ §6) */}
          {isCrossCurrency && (
            <div className="p-3 rounded-xl bg-[var(--amber-tint)] space-y-2">
              <div className="text-xs font-semibold text-[var(--amber)]">
                Разные валюты ({fromAccount?.currency} → {toAccount?.currency}): укажите сумму зачисления
              </div>
              <input
                type="text"
                inputMode="decimal"
                value={toAmountStr}
                onChange={(e) => setToAmountStr(e.target.value)}
                placeholder={`Сумма в ${toAccount?.currency}`}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm font-mono-num"
              />
            </div>
          )}

          {/* Category Grid */}
          {type !== 'transfer' && (
            <div>
              <div className="text-xs text-[var(--muted)] mb-1.5">Категория</div>
              <div className="grid grid-cols-3 sm:grid-cols-4 gap-1.5">
                {dynamicCategories.map((cat) => (
                  <button
                    key={cat}
                    type="button"
                    onClick={() => setCategory(cat)}
                    className={`h-10 px-2 rounded-xl text-xs font-semibold border transition-colors truncate ${
                      category === cat
                        ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                        : 'bg-[var(--bg)] border-[var(--line)] text-[var(--ink)] hover:bg-[var(--raised)]'
                    }`}
                  >
                    {cat}
                  </button>
                ))}
              </div>
            </div>
          )}

          {/* Date, Note & Receipt Attachment */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div>
              <label htmlFor="qe-date" className="block text-xs text-[var(--muted)] mb-1">
                Дата
              </label>
              <input
                id="qe-date"
                type="date"
                value={date}
                onChange={(e) => setDate(e.target.value)}
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
            </div>
            <div>
              <label htmlFor="qe-note" className="block text-xs text-[var(--muted)] mb-1">
                Заметка
              </label>
              <input
                id="qe-note"
                type="text"
                value={note}
                onChange={(e) => setNote(e.target.value)}
                placeholder="Например: такси"
                className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
            </div>
          </div>

          <div className="flex items-center justify-between gap-2">
            <button
              type="button"
              onClick={() => receiptInputRef.current?.click()}
              className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center gap-1.5"
            >
              <Paperclip className="w-4 h-4" />
              <span>{receiptName ? `Чек: ${receiptName}` : 'Прикрепить чек'}</span>
            </button>
            {receiptName && (
              <button
                type="button"
                onClick={() => {
                  setReceiptName(null);
                  setReceiptDataUrl(null);
                }}
                className="text-xs text-[var(--red)] font-medium"
              >
                Убрать
              </button>
            )}
            <input
              ref={receiptInputRef}
              type="file"
              accept="image/*,application/pdf"
              onChange={handleReceiptPick}
              className="hidden"
            />
          </div>

          {/* Touch Keypad */}
          <div className="grid grid-cols-3 gap-1.5">
            {['1', '2', '3', '4', '5', '6', '7', '8', '9', ',', '0', '⌫'].map((k) => (
              <button
                key={k}
                type="button"
                onClick={() => handleDigit(k)}
                className="h-12 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] font-mono-num text-lg font-semibold flex items-center justify-center"
              >
                {k === '⌫' ? <Delete className="w-5 h-5" /> : k}
              </button>
            ))}
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="w-full h-12 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] font-semibold text-sm hover:opacity-95 disabled:opacity-50 transition-opacity"
          >
            {submitting ? 'Сохранение…' : 'Сохранить операцию'}
          </button>
        </form>
      </section>
    </div>
  );
};
