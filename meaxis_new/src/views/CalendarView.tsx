import React, { useMemo, useState } from 'react';
import {
  Calendar as CalendarIcon,
  Check,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Circle,
  Plus,
  Repeat,
  Timer,
  Wallet,
} from 'lucide-react';
import {
  addDaysIsoDate,
  calculateCashflowForecast,
  formatDateRu,
  formatMoney,
  todayIsoDate,
} from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

type CalendarMode = 'day' | 'week' | 'month' | 'agenda';

export const CalendarView: React.FC = () => {
  const {
    state,
    navigate,
    openTaskModal,
    toggleTaskDone,
    incrementHabit,
    setSelectedTaskId,
  } = useMeAxis();

  const today = todayIsoDate();
  const [selectedDate, setSelectedDate] = useState(today);
  const [mode, setMode] = useState<CalendarMode>('month');
  const [cursorYear, setCursorYear] = useState(() => Number(today.slice(0, 4)));
  const [cursorMonth, setCursorMonth] = useState(() => Number(today.slice(5, 7)) - 1);

  const hidden = state.settings.privacyHideAmounts;
  const totalBalanceMinor = state.accounts
    .filter((a) => !a.isArchived && a.currency === 'RUB')
    .reduce((sum, a) => sum + a.balanceMinor, 0);

  const forecast = useMemo(
    () =>
      calculateCashflowForecast({
        currentBalanceMinor: totalBalanceMinor,
        recurringPayments: state.recurringPayments,
        todayDate: today,
      }),
    [totalBalanceMinor, state.recurringPayments, today]
  );

  // Calendar Grid Helpers (Monday-first for RU)
  const monthLabel = useMemo(() => {
    const raw = new Date(cursorYear, cursorMonth, 1).toLocaleDateString('ru-RU', {
      month: 'long',
      year: 'numeric',
    });
    return raw.charAt(0).toUpperCase() + raw.slice(1);
  }, [cursorYear, cursorMonth]);

  const monthDays = useMemo(() => {
    const firstWeekday = (new Date(cursorYear, cursorMonth, 1).getDay() + 6) % 7;
    const totalDays = new Date(cursorYear, cursorMonth + 1, 0).getDate();
    const cells: Array<{ date: string; day: number } | null> = [];
    for (let i = 0; i < firstWeekday; i++) cells.push(null);
    for (let d = 1; d <= totalDays; d++) {
      const iso = `${cursorYear}-${String(cursorMonth + 1).padStart(2, '0')}-${String(d).padStart(
        2,
        '0'
      )}`;
      cells.push({ date: iso, day: d });
    }
    return cells;
  }, [cursorYear, cursorMonth]);

  const weekDays = useMemo(() => {
    const [y, m, d] = selectedDate.split('-').map(Number);
    const dt = new Date(y, m - 1, d);
    const offset = (dt.getDay() + 6) % 7;
    const mondayIso = addDaysIsoDate(selectedDate, -offset);
    return Array.from({ length: 7 }, (_, i) => addDaysIsoDate(mondayIso, i));
  }, [selectedDate]);

  // Unified Aggregator for a given civil date
  const getItemsForDate = (date: string) => {
    const tasks = state.tasks.filter(
      (t) => !t.archived && !t.deletedAt && t.deadlineDate === date
    );
    const payments = state.recurringPayments.filter(
      (r) => r.active && r.nextDate === date
    );
    const sessions = state.focusSessions.filter((s) => s.date === date);
    const [y, m, d] = date.split('-').map(Number);
    const isoWeekday = ((new Date(y, m - 1, d).getDay() + 6) % 7) + 1;
    const habits = state.habits.filter(
      (h) => !h.archived && h.fixedWeekdays.includes(isoWeekday)
    );
    return { tasks, payments, sessions, habits };
  };

  const dayItems = getItemsForDate(selectedDate);

  const shiftMonth = (delta: number) => {
    const dt = new Date(cursorYear, cursorMonth + delta, 1);
    setCursorYear(dt.getFullYear());
    setCursorMonth(dt.getMonth());
  };

  return (
    <div className="space-y-4">
      {/* Mode Switcher & Action */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center p-1 rounded-xl bg-[var(--raised)]">
          {(
            [
              ['day', 'День'],
              ['week', 'Неделя'],
              ['month', 'Месяц'],
              ['agenda', 'Список'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              onClick={() => setMode(id)}
              className={`h-9 px-3 rounded-lg text-xs font-semibold whitespace-nowrap ${
                mode === id
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <button
          onClick={() => openTaskModal({ kind: 'event', date: selectedDate })}
          className="h-10 px-3.5 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold flex items-center gap-1.5"
        >
          <Plus className="w-4 h-4" />
          <span>Событие</span>
        </button>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
        {/* Left Calendar / Agenda */}
        <div className="lg:col-span-7 space-y-4">
          {mode === 'month' && (
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
              <div className="flex items-center justify-between mb-3">
                <button
                  onClick={() => shiftMonth(-1)}
                  aria-label="Предыдущий месяц"
                  className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
                >
                  <ChevronLeft className="w-5 h-5" />
                </button>
                <h2 className="text-base font-bold">{monthLabel}</h2>
                <button
                  onClick={() => shiftMonth(1)}
                  aria-label="Следующий месяц"
                  className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
                >
                  <ChevronRight className="w-5 h-5" />
                </button>
              </div>

              <div className="grid grid-cols-7 gap-1 text-center mb-1">
                {['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'].map((d) => (
                  <div key={d} className="text-xs font-medium text-[var(--muted)] py-1">
                    {d}
                  </div>
                ))}
              </div>

              <div className="grid grid-cols-7 gap-1">
                {monthDays.map((cell, i) => {
                  if (!cell) return <div key={`e-${i}`} />;
                  const items = getItemsForDate(cell.date);
                  const hasData =
                    items.tasks.length > 0 ||
                    items.payments.length > 0 ||
                    items.sessions.length > 0 ||
                    items.habits.length > 0;
                  const isSel = cell.date === selectedDate;
                  const isToday = cell.date === today;

                  return (
                    <button
                      key={cell.date}
                      onClick={() => setSelectedDate(cell.date)}
                      className={`h-11 rounded-xl flex flex-col items-center justify-center text-sm font-mono-num transition-colors ${
                        isSel
                          ? 'bg-[var(--accent)] text-[var(--onaccent)] font-bold'
                          : isToday
                          ? 'bg-[var(--tint)] text-[var(--accent)] font-bold'
                          : 'hover:bg-[var(--raised)]'
                      }`}
                    >
                      <span>{cell.day}</span>
                      {hasData && (
                        <span
                          className={`text-[10px] leading-none ${
                            isSel ? 'text-white/85' : 'text-[var(--accent)]'
                          }`}
                        >
                          •
                        </span>
                      )}
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {mode === 'week' && (
            <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)]">
              <div className="grid grid-cols-7 gap-1.5">
                {weekDays.map((d) => {
                  const isSel = d === selectedDate;
                  return (
                    <button
                      key={d}
                      onClick={() => setSelectedDate(d)}
                      className={`py-2.5 rounded-xl text-center transition-colors ${
                        isSel
                          ? 'bg-[var(--accent)] text-[var(--onaccent)] font-bold'
                          : 'bg-[var(--bg)] hover:bg-[var(--raised)]'
                      }`}
                    >
                      <div className="text-[11px] opacity-75">
                        {new Date(d + 'T00:00:00').toLocaleDateString('ru-RU', {
                          weekday: 'short',
                        })}
                      </div>
                      <div className="font-mono-num text-sm font-bold">{d.slice(8, 10)}</div>
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {/* Selected Day Aggregated Feed */}
          <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="text-base font-bold">
                {mode === 'agenda' ? 'Ближайшие события' : formatDateRu(selectedDate)}
              </h2>
              {selectedDate !== today && (
                <button
                  onClick={() => setSelectedDate(today)}
                  className="text-xs font-semibold text-[var(--accent)] hover:underline"
                >
                  Сегодня
                </button>
              )}
            </div>

            {mode === 'agenda' ? (
              <div className="divide-y divide-[var(--line)]">
                {state.tasks
                  .filter((t) => !t.archived && !t.deletedAt && t.deadlineDate)
                  .sort((a, b) => (a.deadlineDate ?? '').localeCompare(b.deadlineDate ?? ''))
                  .map((t) => (
                    <div key={t.id} className="py-2.5 flex items-center justify-between gap-2">
                      <div className="flex items-center gap-2.5 min-w-0">
                        <CalendarIcon className="w-4 h-4 text-[var(--accent)] shrink-0" />
                        <div className="min-w-0">
                          <div className="text-sm font-semibold truncate">{t.title}</div>
                          <div className="text-xs text-[var(--muted)] tabular-nums">
                            {formatDateRu(t.deadlineDate!)} {t.deadlineTime ?? ''} ·{' '}
                            {t.kind === 'event' ? 'Событие' : 'Задача'}
                          </div>
                        </div>
                      </div>
                    </div>
                  ))}
              </div>
            ) : dayItems.tasks.length === 0 &&
              dayItems.payments.length === 0 &&
              dayItems.sessions.length === 0 &&
              dayItems.habits.length === 0 ? (
              <div className="py-8 text-center text-sm text-[var(--muted)]">
                На эту дату записей нет
              </div>
            ) : (
              <div className="divide-y divide-[var(--line)]">
                {dayItems.tasks.map((t) => (
                  <div key={t.id} className="py-2.5 flex items-center gap-2.5">
                    <button
                      onClick={() => toggleTaskDone(t.id)}
                      className="w-9 h-9 rounded-lg flex items-center justify-center text-[var(--accent)] hover:bg-[var(--raised)] shrink-0"
                    >
                      {t.status === 'done' ? (
                        <Check className="w-4 h-4" />
                      ) : (
                        <Circle className="w-4 h-4" />
                      )}
                    </button>
                    <button
                      onClick={() => {
                        setSelectedTaskId(t.id);
                        navigate('tasks', { taskId: t.id });
                      }}
                      className="flex-1 min-w-0 text-left"
                    >
                      <div
                        className={`text-sm font-semibold truncate ${
                          t.status === 'done' ? 'line-through text-[var(--muted)]' : ''
                        }`}
                      >
                        {t.title}
                      </div>
                      <div className="text-xs text-[var(--muted)] tabular-nums">
                        {t.kind === 'event' ? 'Событие' : 'Задача'}
                        {t.deadlineTime ? ` · ${t.deadlineTime}` : ''}
                      </div>
                    </button>
                  </div>
                ))}

                {dayItems.payments.map((rec) => (
                  <button
                    key={rec.id}
                    onClick={() => navigate('payments')}
                    className="w-full py-2.5 flex items-center justify-between gap-2 text-left hover:bg-[var(--raised)] rounded-lg px-1"
                  >
                    <div className="flex items-center gap-2.5 min-w-0">
                      <span className="w-9 h-9 rounded-lg bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                        <Repeat className="w-4 h-4" />
                      </span>
                      <div className="min-w-0">
                        <div className="text-sm font-semibold truncate">{rec.title}</div>
                        <div className="text-xs text-[var(--muted)]">Регулярный платёж</div>
                      </div>
                    </div>
                    <span
                      className={`font-mono-num text-sm font-bold ${
                        rec.type === 'income' ? 'text-[var(--green)]' : 'text-[var(--red)]'
                      }`}
                    >
                      {formatMoney(rec.amountMinor, 'RUB', hidden, { signed: true })}
                    </span>
                  </button>
                ))}

                {dayItems.sessions.map((s) => (
                  <div key={s.id} className="py-2.5 flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2.5 min-w-0">
                      <span className="w-9 h-9 rounded-lg bg-[var(--raised)] text-[var(--muted)] flex items-center justify-center shrink-0">
                        <Timer className="w-4 h-4" />
                      </span>
                      <div className="min-w-0">
                        <div className="text-sm font-semibold truncate">{s.title}</div>
                        <div className="text-xs text-[var(--muted)]">Фокус-сессия</div>
                      </div>
                    </div>
                    <span className="font-mono-num text-xs font-semibold text-[var(--muted)]">
                      {Math.round(s.durationSeconds / 60)} мин
                    </span>
                  </div>
                ))}

                {dayItems.habits.map((h) => {
                  const done = (h.completions[selectedDate] ?? 0) >= h.targetCount;
                  return (
                    <button
                      key={h.id}
                      onClick={() => incrementHabit(h.id, selectedDate)}
                      className="w-full py-2.5 flex items-center justify-between gap-2 text-left hover:bg-[var(--raised)] rounded-lg px-1"
                    >
                      <div className="flex items-center gap-2.5 min-w-0">
                        <span
                          className={`w-9 h-9 rounded-lg flex items-center justify-center shrink-0 ${
                            done
                              ? 'bg-[var(--green-tint)] text-[var(--green)]'
                              : 'bg-[var(--raised)] text-[var(--muted)]'
                          }`}
                        >
                          <CheckCircle2 className="w-4 h-4" />
                        </span>
                        <div className="min-w-0">
                          <div className="text-sm font-semibold truncate">{h.title}</div>
                          <div className="text-xs text-[var(--muted)]">Привычка</div>
                        </div>
                      </div>
                      <span className="font-mono-num text-xs font-semibold text-[var(--muted)]">
                        {h.completions[selectedDate] ?? 0}/{h.targetCount}
                      </span>
                    </button>
                  );
                })}
              </div>
            )}
          </div>
        </div>

        {/* Right Forecast Panel */}
        <div className="lg:col-span-5 rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold flex items-center gap-2">
              <Wallet className="w-4 h-4 text-[var(--accent)]" />
              Прогноз остатка
            </h2>
            <button
              onClick={() => navigate('forecast')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline"
            >
              Подробнее
            </button>
          </div>
          <p className="text-xs text-[var(--muted)]">
            Текущие счета + известные регулярные поступления и списания (не является гарантией).
          </p>
          <div className="divide-y divide-[var(--line)]">
            {forecast.map((pt) => (
              <div key={pt.days} className="py-2.5 flex items-center justify-between gap-2">
                <div>
                  <div className="text-sm font-semibold">Через {pt.days} дней</div>
                  <div className="text-xs text-[var(--muted)] tabular-nums">
                    до {formatDateRu(pt.targetDate)}
                  </div>
                </div>
                <div className="font-mono-num text-base font-bold">
                  {formatMoney(pt.projectedBalanceMinor, 'RUB', hidden)}
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
};
