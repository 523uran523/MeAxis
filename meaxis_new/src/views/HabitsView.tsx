import React, { useMemo, useState } from 'react';
import { Archive, Check, Minus, Plus, RotateCcw } from 'lucide-react';
import { addDaysIsoDate, todayIsoDate } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

const WEEKDAYS = [
  { num: 1, label: 'Пн' },
  { num: 2, label: 'Вт' },
  { num: 3, label: 'Ср' },
  { num: 4, label: 'Чт' },
  { num: 5, label: 'Пт' },
  { num: 6, label: 'Сб' },
  { num: 7, label: 'Вс' },
];

export const HabitsView: React.FC = () => {
  const {
    state,
    incrementHabit,
    decrementHabit,
    addHabit,
    updateHabitWeekdays,
    toggleArchiveHabit,
  } = useMeAxis();
  const [title, setTitle] = useState('');
  const [targetCount, setTargetCount] = useState('1');
  const [unit, setUnit] = useState<'times' | 'minutes'>('times');
  const [newWeekdays, setNewWeekdays] = useState<number[]>([1, 2, 3, 4, 5, 6, 7]);
  const [showArchived, setShowArchived] = useState(false);

  const today = todayIsoDate();
  const last7Days = useMemo(
    () => Array.from({ length: 7 }, (_, i) => addDaysIsoDate(today, i - 6)),
    [today]
  );

  const handleAdd = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    addHabit({
      title: title.trim(),
      targetCount: Math.max(1, Number.parseInt(targetCount, 10) || 1),
      unit,
      period: 'day',
      fixedWeekdays: newWeekdays.length > 0 ? newWeekdays : [1, 2, 3, 4, 5, 6, 7],
      spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
    });
    setTitle('');
    setTargetCount('1');
    setNewWeekdays([1, 2, 3, 4, 5, 6, 7]);
  };

  const toggleNewDay = (num: number) => {
    setNewWeekdays((prev) =>
      prev.includes(num)
        ? prev.length > 1
          ? prev.filter((x) => x !== num)
          : prev
        : [...prev, num].sort((a, b) => a - b)
    );
  };

  const toggleExistingDay = (habitId: string, currentDays: number[], num: number) => {
    const next = currentDays.includes(num)
      ? currentDays.length > 1
        ? currentDays.filter((x) => x !== num)
        : currentDays
      : [...currentDays, num].sort((a, b) => a - b);
    updateHabitWeekdays(habitId, next);
  };

  const activeHabits = state.habits.filter((h) => !h.archived);
  const archivedHabits = state.habits.filter((h) => h.archived);

  return (
    <div className="space-y-4">
      {/* Add Habit Form */}
      <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold">Новая привычка</h2>
        <form onSubmit={handleAdd} className="space-y-2.5">
          <div className="flex flex-wrap gap-2">
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Например: Чтение или Зарядка"
              className="flex-1 min-w-[180px] h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            />
            <input
              type="number"
              min={1}
              max={240}
              value={targetCount}
              onChange={(e) => setTargetCount(e.target.value)}
              className="w-20 h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm tabular-nums"
            />
            <select
              value={unit}
              onChange={(e) => setUnit(e.target.value as 'times' | 'minutes')}
              className="h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            >
              <option value="times">раз</option>
              <option value="minutes">минут</option>
            </select>
            <button
              type="submit"
              className="h-11 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
            >
              Добавить
            </button>
          </div>
          <div className="flex items-center gap-1.5 flex-wrap">
            <span className="text-xs text-[var(--muted)] mr-1">Дни:</span>
            {WEEKDAYS.map((wd) => {
              const active = newWeekdays.includes(wd.num);
              return (
                <button
                  type="button"
                  key={wd.num}
                  onClick={() => toggleNewDay(wd.num)}
                  className={`h-8 px-2.5 rounded-lg text-xs font-semibold border ${
                    active
                      ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                      : 'bg-[var(--bg)] border-[var(--line)] text-[var(--muted)]'
                  }`}
                >
                  {wd.label}
                </button>
              );
            })}
          </div>
        </form>
      </div>

      {/* Active Habits List */}
      <div className="space-y-3">
        {activeHabits.map((habit) => {
          const val = habit.completions[today] ?? 0;
          const done = val >= habit.targetCount;
          const pct = Math.min(100, Math.round((val / habit.targetCount) * 100));

          return (
            <div
              key={habit.id}
              className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3"
            >
              <div className="flex items-center justify-between gap-3">
                <div className="min-w-0">
                  <div className="text-base font-bold truncate">{habit.title}</div>
                  <div className="text-xs text-[var(--muted)] tabular-nums">
                    Сегодня: {val} из {habit.targetCount}{' '}
                    {habit.unit === 'minutes' ? 'мин' : 'раз'}
                  </div>
                </div>
                <div className="flex items-center gap-1.5 shrink-0">
                  <button
                    onClick={() => decrementHabit(habit.id, today)}
                    aria-label={`Уменьшить ${habit.title}`}
                    className="w-10 h-10 rounded-xl border border-[var(--line)] hover:bg-[var(--raised)] flex items-center justify-center"
                  >
                    <Minus className="w-4 h-4" />
                  </button>
                  <button
                    onClick={() => incrementHabit(habit.id, today)}
                    aria-label={`Отметить ${habit.title}`}
                    className={`h-10 px-3.5 rounded-xl text-xs font-semibold flex items-center gap-1.5 ${
                      done
                        ? 'bg-[var(--green)] text-white'
                        : 'bg-[var(--accent)] text-[var(--onaccent)]'
                    }`}
                  >
                    {done ? <Check className="w-4 h-4" /> : <Plus className="w-4 h-4" />}
                    <span>{done ? 'Выполнено' : 'Отметить'}</span>
                  </button>
                  <button
                    onClick={() => toggleArchiveHabit(habit.id)}
                    aria-label={`Архивировать ${habit.title}`}
                    className="w-10 h-10 rounded-xl border border-[var(--line)] hover:bg-[var(--raised)] text-[var(--muted)] flex items-center justify-center"
                  >
                    <Archive className="w-4 h-4" />
                  </button>
                </div>
              </div>

              <div className="h-1.5 rounded-full bg-[var(--raised)] overflow-hidden">
                <div
                  className={`h-full rounded-full transition-all ${
                    done ? 'bg-[var(--green)]' : 'bg-[var(--accent)]'
                  }`}
                  style={{ width: `${pct}%` }}
                />
              </div>

              {/* Weekday schedule */}
              <div className="flex items-center justify-between gap-2 flex-wrap">
                <div className="flex items-center gap-1">
                  {WEEKDAYS.map((wd) => {
                    const active = habit.fixedWeekdays.includes(wd.num);
                    return (
                      <button
                        key={wd.num}
                        onClick={() => toggleExistingDay(habit.id, habit.fixedWeekdays, wd.num)}
                        className={`w-7 h-7 rounded-md text-[11px] font-semibold ${
                          active
                            ? 'bg-[var(--tint)] text-[var(--accent)]'
                            : 'bg-[var(--bg)] text-[var(--muted)]'
                        }`}
                      >
                        {wd.label}
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* 7-day strip */}
              <div className="grid grid-cols-7 gap-1.5 pt-1">
                {last7Days.map((d) => {
                  const dayVal = habit.completions[d] ?? 0;
                  const dayDone = dayVal >= habit.targetCount;
                  const dayNum = d.slice(8, 10);
                  return (
                    <button
                      key={d}
                      onClick={() => incrementHabit(habit.id, d)}
                      className={`h-9 rounded-lg text-xs font-mono-num font-semibold border transition-colors ${
                        dayDone
                          ? 'bg-[var(--green-tint)] border-[var(--green)]/40 text-[var(--green)]'
                          : d === today
                          ? 'border-[var(--accent)] text-[var(--accent)]'
                          : 'border-[var(--line)] text-[var(--muted)]'
                      }`}
                    >
                      {dayNum}
                    </button>
                  );
                })}
              </div>
            </div>
          );
        })}
      </div>

      {/* Archived Habits */}
      {archivedHabits.length > 0 && (
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2">
          <button
            onClick={() => setShowArchived((prev) => !prev)}
            className="text-xs font-semibold text-[var(--muted)] hover:text-[var(--ink)]"
          >
            {showArchived
              ? `Скрыть архивные (${archivedHabits.length})`
              : `Показать архивные (${archivedHabits.length})`}
          </button>
          {showArchived && (
            <div className="divide-y divide-[var(--line)]">
              {archivedHabits.map((h) => (
                <div key={h.id} className="py-2 flex items-center justify-between gap-2">
                  <span className="text-sm text-[var(--muted)]">{h.title}</span>
                  <button
                    onClick={() => toggleArchiveHabit(h.id)}
                    className="h-8 px-3 rounded-lg bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold flex items-center gap-1"
                  >
                    <RotateCcw className="w-3.5 h-3.5" />
                    <span>Восстановить</span>
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
};
