import React, { useState } from 'react';
import { BellOff, Check, Pause, Play, RotateCcw, Square } from 'lucide-react';
import { formatDateRu } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';

function formatClock(totalSeconds: number): string {
  const m = Math.floor(totalSeconds / 60);
  const s = totalSeconds % 60;
  return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

export const FocusView: React.FC = () => {
  const {
    state,
    focusDisplaySeconds,
    startFocus,
    pauseFocus,
    finishFocus,
    setFocusMode,
    setFocusTask,
    toggleFocusDnd,
    addManualFocusSession,
  } = useMeAxis();

  const [customMin, setCustomMin] = useState('45');
  const [manualTitle, setManualTitle] = useState('');
  const [manualMinutes, setManualMinutes] = useState('25');

  const af = state.activeFocus;
  const activeTask = state.tasks.find((t) => t.id === af.taskId);
  const isIdle = af.status === 'idle';

  const progressRatio =
    af.mode === 'free' || af.targetSeconds <= 0
      ? 1
      : Math.max(0, Math.min(1, focusDisplaySeconds / af.targetSeconds));
  const circumference = 2 * Math.PI * 98;
  const dashOffset = circumference * (1 - progressRatio);

  return (
    <div className="space-y-4">
      {/* Mode Selector */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center p-1 rounded-xl bg-[var(--raised)]">
          {(
            [
              ['pomodoro', 'Pomodoro (25 м)'],
              ['free', 'Свободный'],
              ['custom', 'Свой режим'],
            ] as const
          ).map(([m, label]) => (
            <button
              key={m}
              disabled={!isIdle}
              onClick={() =>
                setFocusMode(
                  m,
                  m === 'custom' ? Math.max(1, Number.parseInt(customMin, 10) || 45) : undefined
                )
              }
              className={`h-9 px-3 rounded-lg text-xs font-semibold transition-colors disabled:opacity-50 whitespace-nowrap ${
                af.mode === m
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        {af.mode === 'custom' && isIdle && (
          <div className="flex items-center gap-2">
            <input
              type="number"
              min={1}
              max={180}
              value={customMin}
              onChange={(e) => {
                setCustomMin(e.target.value);
                const val = Number.parseInt(e.target.value, 10);
                if (val > 0) setFocusMode('custom', val);
              }}
              className="w-20 h-9 px-2.5 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm font-mono-num"
            />
            <span className="text-xs text-[var(--muted)]">мин</span>
          </div>
        )}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
        {/* Main Timer Card */}
        <section className="lg:col-span-7 rounded-2xl p-6 bg-[var(--surface)] border border-[var(--line)] flex flex-col items-center text-center space-y-5">
          <div className="w-full max-w-sm">
            <label htmlFor="focus-task-select" className="block text-xs text-[var(--muted)] mb-1">
              Задача для фокуса
            </label>
            <select
              id="focus-task-select"
              disabled={!isIdle}
              value={af.taskId ?? ''}
              onChange={(e) => setFocusTask(e.target.value || null)}
              className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-medium disabled:opacity-60"
            >
              <option value="">Без привязки (свободная сессия)</option>
              {state.tasks
                .filter((t) => !t.archived && !t.deletedAt && t.status !== 'done')
                .map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.title}
                  </option>
                ))}
            </select>
          </div>

          {/* Circular Progress Dial */}
          <div className="relative w-[224px] h-[224px] flex items-center justify-center">
            <svg className="w-full h-full -rotate-90" viewBox="0 0 224 224">
              <circle
                cx="112"
                cy="112"
                r="98"
                stroke="var(--tint)"
                strokeWidth="10"
                fill="none"
              />
              <circle
                cx="112"
                cy="112"
                r="98"
                stroke="var(--accent)"
                strokeWidth="10"
                strokeLinecap="round"
                fill="none"
                strokeDasharray={circumference}
                strokeDashoffset={dashOffset}
                className="transition-all duration-300"
              />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center">
              <div className="font-mono-num text-5xl font-bold tracking-tight">
                {formatClock(focusDisplaySeconds)}
              </div>
              <div className="text-xs text-[var(--muted)] mt-1">
                {af.mode === 'free' ? 'Прошло времени' : 'Осталось'}
              </div>
            </div>
          </div>

          {activeTask && (
            <div className="text-sm font-semibold text-[var(--ink)]">{activeTask.title}</div>
          )}

          {/* Controls */}
          <div className="flex items-center justify-center gap-2.5 w-full max-w-sm">
            <button
              onClick={() => finishFocus(false)}
              disabled={isIdle && af.accumulatedSeconds === 0}
              className="h-12 px-4 rounded-xl border border-[var(--line)] hover:bg-[var(--raised)] text-sm font-semibold flex items-center gap-1.5 disabled:opacity-40"
            >
              <RotateCcw className="w-4 h-4" />
              <span>Сброс</span>
            </button>

            <button
              onClick={af.status === 'running' ? pauseFocus : startFocus}
              className="flex-1 h-12 px-6 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold flex items-center justify-center gap-2"
            >
              {af.status === 'running' ? (
                <>
                  <Pause className="w-4 h-4" />
                  <span>Пауза</span>
                </>
              ) : (
                <>
                  <Play className="w-4 h-4" />
                  <span>{af.status === 'paused' ? 'Продолжить' : 'Старт'}</span>
                </>
              )}
            </button>

            <button
              onClick={() => finishFocus(true)}
              disabled={isIdle && af.accumulatedSeconds === 0}
              className="h-12 px-4 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-sm font-semibold flex items-center gap-1.5 disabled:opacity-40"
            >
              <Square className="w-4 h-4" />
              <span>Готово</span>
            </button>
          </div>

          {/* DND Toggle */}
          <button
            onClick={toggleFocusDnd}
            className={`h-10 px-4 rounded-xl border text-xs font-semibold flex items-center gap-2 ${
              af.dndEnabled
                ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                : 'border-[var(--line)] text-[var(--muted)]'
            }`}
          >
            <BellOff className="w-4 h-4" />
            <span>Не беспокоить во время фокуса: {af.dndEnabled ? 'Вкл' : 'Выкл'}</span>
            {af.dndEnabled && <Check className="w-3.5 h-3.5" />}
          </button>
        </section>

        {/* Right History & Manual Log */}
        <div className="lg:col-span-5 space-y-4">
          <section className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
            <h2 className="text-base font-bold">Записать время вручную</h2>
            <form
              onSubmit={(e) => {
                e.preventDefault();
                const mins = Number.parseInt(manualMinutes, 10);
                if (!mins || mins <= 0) return;
                addManualFocusSession(manualTitle, mins, af.taskId);
                setManualTitle('');
              }}
              className="space-y-2.5"
            >
              <input
                type="text"
                value={manualTitle}
                onChange={(e) => setManualTitle(e.target.value)}
                placeholder="Над чем работали?"
                className="w-full h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
              />
              <div className="flex gap-2">
                <input
                  type="number"
                  min={1}
                  max={600}
                  value={manualMinutes}
                  onChange={(e) => setManualMinutes(e.target.value)}
                  className="w-28 h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-mono-num"
                />
                <button
                  type="submit"
                  className="flex-1 h-10 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
                >
                  Добавить минуты
                </button>
              </div>
            </form>
          </section>

          <section className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-2">
            <h2 className="text-base font-bold">История сессий</h2>
            {state.focusSessions.length === 0 ? (
              <div className="py-6 text-center text-sm text-[var(--muted)]">
                Завершённых сессий пока нет
              </div>
            ) : (
              <div className="divide-y divide-[var(--line)]">
                {state.focusSessions.slice(0, 8).map((s) => (
                  <div key={s.id} className="py-2.5 flex items-center justify-between gap-2">
                    <div className="min-w-0">
                      <div className="text-sm font-semibold truncate">{s.title}</div>
                      <div className="text-xs text-[var(--muted)]">
                        {formatDateRu(s.date)} · {s.mode}
                      </div>
                    </div>
                    <span className="font-mono-num text-sm font-bold shrink-0">
                      {Math.max(1, Math.round(s.durationSeconds / 60))} мин
                    </span>
                  </div>
                ))}
              </div>
            )}
          </section>
        </div>
      </div>
    </div>
  );
};
