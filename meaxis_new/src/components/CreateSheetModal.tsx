import React from 'react';
import {
  ArrowDownLeft,
  ArrowLeftRight,
  ArrowUpRight,
  Calendar,
  CheckSquare,
  Target,
  Timer,
  X,
} from 'lucide-react';
import { useMeAxis } from '../state/MeAxisContext';

export const CreateSheetModal: React.FC = () => {
  const {
    createMenuOpen,
    setCreateMenuOpen,
    openTaskModal,
    openQuickEntry,
    navigate,
  } = useMeAxis();

  if (!createMenuOpen) return null;

  const actions = [
    {
      title: 'Задача',
      subtitle: 'Дело, срок, подзадачи или бюджет',
      icon: <CheckSquare className="w-5 h-5" />,
      onClick: () => openTaskModal({ kind: 'task' }),
    },
    {
      title: 'Событие',
      subtitle: 'Встреча или напоминание в календаре',
      icon: <Calendar className="w-5 h-5" />,
      onClick: () => openTaskModal({ kind: 'event' }),
    },
    {
      title: 'Расход',
      subtitle: 'Записать трату со счёта',
      icon: <ArrowUpRight className="w-5 h-5 text-[var(--red)]" />,
      onClick: () => openQuickEntry('expense'),
    },
    {
      title: 'Доход',
      subtitle: 'Записать поступление на счёт',
      icon: <ArrowDownLeft className="w-5 h-5 text-[var(--green)]" />,
      onClick: () => openQuickEntry('income'),
    },
    {
      title: 'Перевод',
      subtitle: 'Между своими счетами без влияния на бюджет',
      icon: <ArrowLeftRight className="w-5 h-5 text-[var(--accent)]" />,
      onClick: () => openQuickEntry('transfer'),
    },
    {
      title: 'Фокус-сессия',
      subtitle: 'Запустить таймер Pomodoro или свободный отсчёт',
      icon: <Timer className="w-5 h-5" />,
      onClick: () => navigate('focus'),
    },
    {
      title: 'Цель',
      subtitle: 'Финансовая, задачная или смешанная цель',
      icon: <Target className="w-5 h-5" />,
      onClick: () => navigate('goals'),
    },
  ];

  return (
    <div
      className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end md:items-center justify-center p-0 md:p-4"
      onClick={() => setCreateMenuOpen(false)}
    >
      <section
        role="dialog"
        aria-modal="true"
        aria-label="Создать"
        onClick={(e) => e.stopPropagation()}
        className="w-full md:max-w-md bg-[var(--surface)] border border-[var(--line)] rounded-t-3xl md:rounded-2xl p-5 shadow-2xl max-h-[90dvh] overflow-y-auto"
      >
        <div className="w-10 h-1 rounded-full bg-[var(--line)] mx-auto mb-3 md:hidden" />
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-xl font-bold tracking-tight">Создать</h2>
          <button
            onClick={() => setCreateMenuOpen(false)}
            aria-label="Закрыть"
            className="w-11 h-11 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <div className="divide-y divide-[var(--line)]">
          {actions.map((item) => (
            <button
              key={item.title}
              onClick={item.onClick}
              className="w-full py-3 px-2 flex items-center gap-3.5 text-left hover:bg-[var(--raised)] rounded-xl transition-colors"
            >
              <span className="w-10 h-10 rounded-xl bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0">
                {item.icon}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block font-semibold text-[var(--ink)]">{item.title}</span>
                <span className="block text-xs text-[var(--muted)]">{item.subtitle}</span>
              </span>
            </button>
          ))}
        </div>
      </section>
    </div>
  );
};
