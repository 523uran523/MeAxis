import React, { useState } from 'react';
import { Check, Circle, Plus, Target } from 'lucide-react';
import { formatDateRu, formatMoney, parseAmountInputToMinor } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

export const GoalsView: React.FC = () => {
  const { state, contributeGoal, toggleGoalMilestone, addGoal } = useMeAxis();
  const [contributingGoalId, setContributingGoalId] = useState<string | null>(null);
  const [amountStr, setAmountStr] = useState('');
  const [debitAccountId, setDebitAccountId] = useState<string>('');
  const [showCreate, setShowCreate] = useState(false);

  // Create form
  const [title, setTitle] = useState('');
  const [type, setType] = useState<'financial' | 'task' | 'mixed'>('mixed');
  const [targetStr, setTargetStr] = useState('');
  const [deadline, setDeadline] = useState('2027-06-01');

  const hidden = state.settings.privacyHideAmounts;
  const activeAccounts = state.accounts.filter((a) => !a.isArchived);

  const handleCreateGoal = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    const targetMinor =
      type !== 'task' && targetStr.trim() ? parseAmountInputToMinor(targetStr) : null;

    addGoal({
      title: title.trim(),
      type,
      targetAmountMinor: targetMinor,
      currentAmountMinor: 0,
      projectId: null,
      deadline: deadline || null,
      milestones: [],
      spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
    });
    setTitle('');
    setTargetStr('');
    setShowCreate(false);
  };

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between">
        <p className="text-sm text-[var(--muted)]">
          Отдельный учёт финансовых накоплений и этапов выполнения
        </p>
        <button
          onClick={() => setShowCreate((prev) => !prev)}
          className="h-10 px-3.5 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold flex items-center gap-1.5 shrink-0"
        >
          <Plus className="w-4 h-4" />
          <span>Новая цель</span>
        </button>
      </div>

      {showCreate && (
        <form
          onSubmit={handleCreateGoal}
          className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3"
        >
          <h2 className="text-base font-bold">Создать цель</h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Название цели"
              className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <select
              value={type}
              onChange={(e) => setType(e.target.value as 'financial' | 'task' | 'mixed')}
              className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            >
              <option value="mixed">Смешанная (деньги + этапы)</option>
              <option value="financial">Финансовая</option>
              <option value="task">Задачная</option>
            </select>
            {type !== 'task' && (
              <input
                type="text"
                inputMode="decimal"
                value={targetStr}
                onChange={(e) => setTargetStr(e.target.value)}
                placeholder="Целевая сумма, ₽"
                className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
            )}
            <input
              type="date"
              value={deadline}
              onChange={(e) => setDeadline(e.target.value)}
              className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
          </div>
          <div className="flex justify-end gap-2">
            <button
              type="button"
              onClick={() => setShowCreate(false)}
              className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs font-semibold"
            >
              Отмена
            </button>
            <button
              type="submit"
              className="h-10 px-5 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
            >
              Сохранить
            </button>
          </div>
        </form>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {state.goals.map((goal) => {
          const moneyPct =
            goal.targetAmountMinor && goal.targetAmountMinor > 0
              ? Math.min(
                  100,
                  Math.round((goal.currentAmountMinor / goal.targetAmountMinor) * 100)
                )
              : null;
          const doneMilestones = goal.milestones.filter((m) => m.done).length;
          const taskPct =
            goal.milestones.length > 0
              ? Math.round((doneMilestones / goal.milestones.length) * 100)
              : null;

          return (
            <section
              key={goal.id}
              className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4"
            >
              <div className="flex items-start justify-between gap-3">
                <div>
                  <div className="text-xs text-[var(--muted)]">
                    {goal.type === 'financial'
                      ? 'Финансовая цель'
                      : goal.type === 'task'
                      ? 'Задачная цель'
                      : 'Смешанная цель'}
                    {goal.deadline ? ` · до ${formatDateRu(goal.deadline)}` : ''}
                  </div>
                  <h2 className="text-lg font-bold mt-0.5">{goal.title}</h2>
                </div>
                <span className="w-10 h-10 rounded-xl bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                  <Target className="w-5 h-5" />
                </span>
              </div>

              {goal.targetAmountMinor && (
                <div className="space-y-1.5">
                  <div className="flex items-baseline justify-between gap-2">
                    <span className="font-mono-num text-xl font-bold">
                      {formatMoney(goal.currentAmountMinor, 'RUB', hidden)}
                    </span>
                    <span className="text-xs text-[var(--muted)] tabular-nums">
                      из {formatMoney(goal.targetAmountMinor, 'RUB', hidden)} ({moneyPct}%)
                    </span>
                  </div>
                  <div className="h-2 rounded-full bg-[var(--raised)] overflow-hidden">
                    <div
                      className="h-full bg-[var(--accent)] rounded-full"
                      style={{ width: `${moneyPct}%` }}
                    />
                  </div>
                </div>
              )}

              {goal.milestones.length > 0 && (
                <div className="space-y-2 pt-2 border-t border-[var(--line)]">
                  <div className="flex items-center justify-between text-xs text-[var(--muted)]">
                    <span>Этапы достижения</span>
                    <span className="font-mono-num">
                      {doneMilestones} / {goal.milestones.length} ({taskPct}%)
                    </span>
                  </div>
                  <div className="space-y-1">
                    {goal.milestones.map((m) => (
                      <button
                        key={m.id}
                        onClick={() => toggleGoalMilestone(goal.id, m.id)}
                        className="w-full py-1.5 px-2 rounded-lg hover:bg-[var(--raised)] flex items-center gap-2 text-left text-sm"
                      >
                        <span className="text-[var(--accent)] shrink-0">
                          {m.done ? <Check className="w-4 h-4" /> : <Circle className="w-4 h-4" />}
                        </span>
                        <span className={m.done ? 'line-through text-[var(--muted)]' : ''}>
                          {m.title}
                        </span>
                      </button>
                    ))}
                  </div>
                </div>
              )}

              {goal.targetAmountMinor && (
                <div className="pt-2">
                  {contributingGoalId === goal.id ? (
                    <form
                      onSubmit={(e) => {
                        e.preventDefault();
                        const minor = parseAmountInputToMinor(amountStr);
                        if (!minor) return;
                        contributeGoal(goal.id, minor, debitAccountId || null);
                        setContributingGoalId(null);
                        setAmountStr('');
                      }}
                      className="p-3 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-2"
                    >
                      <input
                        type="text"
                        inputMode="decimal"
                        required
                        value={amountStr}
                        onChange={(e) => setAmountStr(e.target.value)}
                        placeholder="Сумма пополнения, ₽"
                        className="w-full h-10 px-3 rounded-lg border border-[var(--line)] bg-[var(--surface)] text-sm font-mono-num"
                      />
                      <select
                        value={debitAccountId}
                        onChange={(e) => setDebitAccountId(e.target.value)}
                        className="w-full h-10 px-3 rounded-lg border border-[var(--line)] bg-[var(--surface)] text-xs"
                      >
                        <option value="">Только учёт прогресса (без списания)</option>
                        {activeAccounts.map((acc) => (
                          <option key={acc.id} value={acc.id}>
                            Списать со счёта: {acc.name}
                          </option>
                        ))}
                      </select>
                      <div className="flex gap-2">
                        <button
                          type="submit"
                          className="flex-1 h-9 rounded-lg bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                        >
                          Пополнить
                        </button>
                        <button
                          type="button"
                          onClick={() => setContributingGoalId(null)}
                          className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs"
                        >
                          Отмена
                        </button>
                      </div>
                    </form>
                  ) : (
                    <button
                      onClick={() => {
                        setContributingGoalId(goal.id);
                        setAmountStr('');
                        setDebitAccountId('');
                      }}
                      className="w-full h-10 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
                    >
                      Пополнить цель
                    </button>
                  )}
                </div>
              )}
            </section>
          );
        })}
      </div>
    </div>
  );
};
