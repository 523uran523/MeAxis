import React, { useMemo, useState } from 'react';
import {
  Archive,
  Calendar as CalendarIcon,
  Check,
  CheckSquare,
  ChevronRight,
  Circle,
  CopyCheck,
  Folder,
  Kanban,
  List,
  Paperclip,
  Play,
  Plus,
  Search,
  ShoppingCart,
  Trash2,
  Wallet,
  X,
} from 'lucide-react';
import { formatDateRu, formatMoney, todayIsoDate } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';
import type { Task, TaskStatus } from '../types/meaxis';

type TaskFilterTab = 'all' | 'today' | 'upcoming' | 'inbox' | 'overdue';
type TaskViewMode = 'list' | 'kanban' | 'calendar';

const PRIORITY_LABELS: Record<Task['priority'], string> = {
  low: 'Низкий',
  medium: 'Обычный',
  high: 'Высокий',
  urgent: 'Срочный',
};

const REPEAT_LABELS: Record<string, string> = {
  daily: 'Каждый день',
  weekdays: 'По будням',
  weekly: 'Еженедельно',
  monthly: 'Ежемесячно',
  yearly: 'Ежегодно',
};

export const TasksView: React.FC = () => {
  const {
    state,
    navigate,
    selectedTaskId,
    setSelectedTaskId,
    taskProjectFilter,
    setTaskProjectFilter,
    openTaskModal,
    toggleTaskDone,
    setTaskStatus,
    bulkCompleteTasks,
    archiveTask,
    softDeleteTask,
    toggleSubtask,
    addSubtask,
    payFinancialTask,
    setFocusTask,
    startFocus,
    showToast,
  } = useMeAxis();

  const [filterTab, setFilterTab] = useState<TaskFilterTab>('all');
  const [viewMode, setViewMode] = useState<TaskViewMode>('list');
  const [query, setQuery] = useState('');
  const [bulkMode, setBulkMode] = useState(false);
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [mobileDetailOpen, setMobileDetailOpen] = useState(false);

  const today = todayIsoDate();
  const hidden = state.settings.privacyHideAmounts;
  const activeSpace = state.settings.activeSpace;

  const filteredTasks = useMemo(() => {
    return state.tasks.filter((t) => {
      if (t.archived || t.deletedAt) return false;
      if (activeSpace !== 'all' && t.spaceId !== activeSpace) return false;
      if (taskProjectFilter !== 'all') {
        if (taskProjectFilter === 'inbox' && t.projectId !== null) return false;
        if (taskProjectFilter !== 'inbox' && t.projectId !== taskProjectFilter) return false;
      }
      if (query.trim()) {
        const q = query.trim().toLowerCase();
        const hit =
          t.title.toLowerCase().includes(q) ||
          t.tags.some((tag) => tag.toLowerCase().includes(q));
        if (!hit) return false;
      }

      switch (filterTab) {
        case 'today':
          return (
            t.deadlineDate === today ||
            (t.status !== 'done' && t.deadlineDate !== null && t.deadlineDate < today)
          );
        case 'upcoming':
          return t.deadlineDate !== null && t.deadlineDate > today;
        case 'inbox':
          return t.projectId === null && t.deadlineDate === null;
        case 'overdue':
          return t.status !== 'done' && t.deadlineDate !== null && t.deadlineDate < today;
        default:
          return true;
      }
    });
  }, [state.tasks, activeSpace, taskProjectFilter, query, filterTab, today]);

  const activeTask = useMemo(
    () =>
      filteredTasks.find((t) => t.id === selectedTaskId) ??
      state.tasks.find((t) => t.id === selectedTaskId && !t.archived && !t.deletedAt) ??
      filteredTasks[0] ??
      null,
    [filteredTasks, state.tasks, selectedTaskId]
  );

  const toggleSelectId = (id: string) => {
    setSelectedIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]
    );
  };

  const handleOpenTask = (id: string) => {
    setSelectedTaskId(id);
    setMobileDetailOpen(true);
  };

  const handleLaunchFocus = (taskId: string) => {
    if (state.activeFocus.status !== 'idle') {
      navigate('focus');
      showToast('Сначала завершите текущую сессию');
      return;
    }
    setFocusTask(taskId);
    startFocus();
    navigate('focus');
  };

  return (
    <div className="space-y-4">
      {/* Top Toolbar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center gap-1.5 overflow-x-auto pb-1">
          {(
            [
              ['all', 'Все'],
              ['today', 'Сегодня'],
              ['upcoming', 'Предстоящие'],
              ['inbox', 'Входящие'],
              ['overdue', 'Просрочено'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              onClick={() => setFilterTab(id)}
              className={`h-10 px-3.5 rounded-xl text-xs font-semibold border transition-colors whitespace-nowrap shrink-0 ${
                filterTab === id
                  ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                  : 'bg-[var(--surface)] border-[var(--line)] text-[var(--muted)] hover:text-[var(--ink)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <div className="flex items-center p-1 rounded-xl bg-[var(--raised)]">
            {(
              [
                ['list', 'Список', <List className="w-4 h-4" />],
                ['kanban', 'Канбан', <Kanban className="w-4 h-4" />],
                ['calendar', 'Календарь', <CalendarIcon className="w-4 h-4" />],
              ] as const
            ).map(([mode, label, icon]) => (
              <button
                key={mode}
                onClick={() => setViewMode(mode)}
                aria-label={label}
                aria-pressed={viewMode === mode}
                className={`h-8 px-2.5 rounded-lg text-xs font-semibold flex items-center gap-1.5 whitespace-nowrap ${
                  viewMode === mode
                    ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                    : 'text-[var(--muted)]'
                }`}
              >
                {icon}
                <span>{label}</span>
              </button>
            ))}
          </div>

          <button
            onClick={() => openTaskModal({ kind: 'task' })}
            className="h-10 px-3.5 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold flex items-center gap-1.5 whitespace-nowrap shrink-0"
          >
            <Plus className="w-4 h-4" />
            <span>Задача</span>
          </button>
        </div>
      </div>

      {/* Search, Project Filter & Bulk Action Bar */}
      <div className="flex flex-wrap items-center gap-2">
        <div className="relative flex-1 min-w-[200px]">
          <Search className="w-4 h-4 text-[var(--muted)] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Фильтр по названию или тегу…"
            className="w-full h-10 pl-10 pr-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-sm"
          />
        </div>

        <select
          aria-label="Проект"
          value={taskProjectFilter}
          onChange={(e) => setTaskProjectFilter(e.target.value)}
          className="h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--surface)] text-xs font-medium"
        >
          <option value="all">Все проекты</option>
          <option value="inbox">Входящие</option>
          {state.projects
            .filter((p) => !p.archived)
            .map((p) => (
              <option key={p.id} value={p.id}>
                {p.name}
              </option>
            ))}
        </select>

        <button
          onClick={() => {
            setBulkMode((prev) => !prev);
            setSelectedIds([]);
          }}
          className={`h-10 px-3 rounded-xl border text-xs font-semibold whitespace-nowrap ${
            bulkMode
              ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
              : 'bg-[var(--surface)] border-[var(--line)] text-[var(--muted)]'
          }`}
        >
          {bulkMode ? 'Отмена выбора' : 'Выбрать'}
        </button>

        {bulkMode && selectedIds.length > 0 && (
          <button
            onClick={() => {
              bulkCompleteTasks(selectedIds);
              setSelectedIds([]);
              setBulkMode(false);
            }}
            className="h-10 px-3.5 rounded-xl bg-[var(--green)] text-white text-xs font-semibold whitespace-nowrap"
          >
            Выполнить ({selectedIds.length})
          </button>
        )}
      </div>

      {/* Main Content Area */}
      {viewMode === 'kanban' ? (
        <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
          {(
            [
              ['todo', 'Очередь'],
              ['in_progress', 'В работе'],
              ['done', 'Готово'],
            ] as const
          ).map(([colStatus, colLabel]) => {
            const colTasks = filteredTasks.filter((t) => t.status === colStatus);
            return (
              <div
                key={colStatus}
                onDragOver={(e) => e.preventDefault()}
                onDrop={(e) => {
                  const id = e.dataTransfer.getData('text/plain');
                  if (id) setTaskStatus(id, colStatus);
                }}
                className="rounded-2xl p-3.5 bg-[var(--surface)] border border-[var(--line)] flex flex-col gap-2.5 min-h-[260px]"
              >
                <div className="flex items-center justify-between px-1">
                  <h2 className="text-sm font-bold">{colLabel}</h2>
                  <span className="text-xs font-mono-num text-[var(--muted)]">
                    {colTasks.length}
                  </span>
                </div>

                {colTasks.length === 0 ? (
                  <div className="py-8 text-center text-xs text-[var(--muted)]">Нет задач</div>
                ) : (
                  <div className="space-y-2">
                    {colTasks.map((t) => {
                      const proj = state.projects.find((p) => p.id === t.projectId);
                      return (
                        <div
                          key={t.id}
                          draggable
                          onDragStart={(e) => e.dataTransfer.setData('text/plain', t.id)}
                          className="p-3 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-2 cursor-grab active:cursor-grabbing"
                        >
                          <button
                            onClick={() => handleOpenTask(t.id)}
                            className="text-left w-full"
                          >
                            <div
                              className={`text-sm font-semibold ${
                                t.status === 'done' ? 'line-through text-[var(--muted)]' : ''
                              }`}
                            >
                              {t.title}
                            </div>
                            <div className="text-xs text-[var(--muted)] mt-1 tabular-nums">
                              {[proj?.name ?? 'Входящие', t.deadlineDate ? formatDateRu(t.deadlineDate) : null]
                                .filter(Boolean)
                                .join(' · ')}
                            </div>
                          </button>

                          {/* Accessible non-gesture status move controls */}
                          <div className="flex items-center gap-1 pt-1 border-t border-[var(--line)]">
                            {(['todo', 'in_progress', 'done'] as TaskStatus[])
                              .filter((s) => s !== colStatus)
                              .map((targetStatus) => (
                                <button
                                  key={targetStatus}
                                  onClick={() => setTaskStatus(t.id, targetStatus)}
                                  className="px-2 py-1 rounded-lg text-[11px] font-medium bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)]"
                                >
                                  →{' '}
                                  {targetStatus === 'todo'
                                    ? 'Очередь'
                                    : targetStatus === 'in_progress'
                                    ? 'В работу'
                                    : 'Готово'}
                                </button>
                              ))}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      ) : viewMode === 'calendar' ? (
        <div className="rounded-2xl p-4 bg-[var(--surface)] border border-[var(--line)] space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold">Задачи по датам</h2>
            <button
              onClick={() => navigate('calendar')}
              className="text-xs font-semibold text-[var(--accent)] hover:underline"
            >
              Открыть единый календарь →
            </button>
          </div>
          <div className="divide-y divide-[var(--line)]">
            {filteredTasks
              .slice()
              .sort((a, b) => (a.deadlineDate ?? '9999').localeCompare(b.deadlineDate ?? '9999'))
              .map((t) => (
                <div key={t.id} className="py-2.5 flex items-center justify-between gap-3">
                  <div className="flex items-center gap-2.5 min-w-0">
                    <button
                      onClick={() => toggleTaskDone(t.id)}
                      className="w-9 h-9 rounded-lg flex items-center justify-center text-[var(--accent)] hover:bg-[var(--raised)]"
                    >
                      {t.status === 'done' ? (
                        <Check className="w-5 h-5" />
                      ) : (
                        <Circle className="w-5 h-5" />
                      )}
                    </button>
                    <button onClick={() => handleOpenTask(t.id)} className="text-left min-w-0">
                      <div
                        className={`text-sm font-semibold truncate ${
                          t.status === 'done' ? 'line-through text-[var(--muted)]' : ''
                        }`}
                      >
                        {t.title}
                      </div>
                      <div className="text-xs text-[var(--muted)] tabular-nums">
                        {t.deadlineDate ? formatDateRu(t.deadlineDate) : 'Без даты'}{' '}
                        {t.deadlineTime ? `в ${t.deadlineTime}` : ''}
                      </div>
                    </button>
                  </div>
                  <ChevronRight className="w-4 h-4 text-[var(--muted)] shrink-0" />
                </div>
              ))}
          </div>
        </div>
      ) : (
        /* List + Desktop Two-Pane Detail */
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
          <div className="lg:col-span-7 rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
            {filteredTasks.length === 0 ? (
              <div className="py-12 px-4 text-center space-y-3">
                <div className="text-sm text-[var(--muted)]">
                  По выбранному фильтру задач нет
                </div>
                <button
                  onClick={() => openTaskModal({ kind: 'task' })}
                  className="h-10 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
                >
                  Создать задачу
                </button>
              </div>
            ) : (
              filteredTasks.map((t) => {
                const proj = state.projects.find((p) => p.id === t.projectId);
                const isOverdue =
                  t.status !== 'done' && t.deadlineDate !== null && t.deadlineDate < today;
                const isSelected = activeTask?.id === t.id;

                return (
                  <div
                    key={t.id}
                    className={`px-3.5 py-2.5 flex items-center gap-2.5 transition-colors ${
                      isSelected ? 'lg:bg-[var(--tint)]/45' : 'hover:bg-[var(--raised)]/60'
                    }`}
                  >
                    {bulkMode ? (
                      <input
                        type="checkbox"
                        checked={selectedIds.includes(t.id)}
                        onChange={() => toggleSelectId(t.id)}
                        aria-label={`Выбрать ${t.title}`}
                        className="w-5 h-5 accent-[var(--accent)] shrink-0"
                      />
                    ) : (
                      <button
                        onClick={() => toggleTaskDone(t.id)}
                        aria-label={t.status === 'done' ? 'Вернуть' : 'Выполнить'}
                        className="w-10 h-10 -ml-1 rounded-xl flex items-center justify-center text-[var(--accent)] hover:bg-[var(--raised)] shrink-0"
                      >
                        {t.status === 'done' ? (
                          <Check className="w-5 h-5" />
                        ) : (
                          <Circle className="w-5 h-5" />
                        )}
                      </button>
                    )}

                    <button
                      onClick={() => handleOpenTask(t.id)}
                      className="flex-1 min-w-0 text-left py-1"
                    >
                      <div
                        className={`text-sm font-semibold truncate ${
                          t.status === 'done' ? 'line-through text-[var(--muted)]' : ''
                        }`}
                      >
                        {t.title}
                      </div>
                      <div className="text-xs text-[var(--muted)] flex flex-wrap items-center gap-x-2 gap-y-0.5 tabular-nums">
                        <span className={isOverdue ? 'text-[var(--red)] font-semibold' : ''}>
                          {t.deadlineDate ? formatDateRu(t.deadlineDate) : 'Без даты'}
                          {t.deadlineTime ? ` ${t.deadlineTime}` : ''}
                        </span>
                        <span>·</span>
                        <span>{proj?.name ?? 'Входящие'}</span>
                        {t.priority === 'urgent' || t.priority === 'high' ? (
                          <>
                            <span>·</span>
                            <span className="text-[var(--amber)] font-medium">
                              {PRIORITY_LABELS[t.priority]}
                            </span>
                          </>
                        ) : null}
                        {t.budgetMinor > 0 && (
                          <>
                            <span>·</span>
                            <span className={t.financialPaid ? 'text-[var(--green)]' : ''}>
                              {formatMoney(t.budgetMinor, 'RUB', hidden)}
                              {t.financialPaid ? ' (оплачено)' : ''}
                            </span>
                          </>
                        )}
                      </div>
                    </button>

                    {t.status !== 'done' && (
                      <button
                        onClick={() => handleLaunchFocus(t.id)}
                        aria-label={`Фокус: ${t.title}`}
                        className="w-10 h-10 rounded-xl hover:bg-[var(--tint)] text-[var(--accent)] flex items-center justify-center shrink-0"
                      >
                        <Play className="w-4 h-4" />
                      </button>
                    )}
                  </div>
                );
              })
            )}
          </div>

          {/* Desktop Detail Pane (>= 1024px) */}
          <div className="hidden lg:block lg:col-span-5 sticky top-20">
            {activeTask ? (
              <TaskDetailCard
                task={activeTask}
                onEdit={() => openTaskModal({ taskId: activeTask.id })}
                onToggleDone={() => toggleTaskDone(activeTask.id)}
                onArchive={() => archiveTask(activeTask.id)}
                onDelete={() => softDeleteTask(activeTask.id)}
                onFocus={() => handleLaunchFocus(activeTask.id)}
                subtasks={state.subtasks.filter((s) => s.taskId === activeTask.id)}
                onToggleSubtask={toggleSubtask}
                onAddSubtask={(title) => addSubtask(activeTask.id, title)}
                accounts={state.accounts.filter((a) => !a.isArchived)}
                onPayTask={(accId) => payFinancialTask(activeTask.id, accId)}
                hidden={hidden}
                projects={state.projects}
              />
            ) : (
              <div className="rounded-2xl p-8 bg-[var(--surface)] border border-[var(--line)] text-center text-sm text-[var(--muted)]">
                Выберите задачу для просмотра деталей
              </div>
            )}
          </div>
        </div>
      )}

      {/* Workspace Quick Navigation Tiles */}
      <section className="grid grid-cols-2 sm:grid-cols-5 gap-2.5 pt-2">
        {[
          { label: 'Проекты и теги', icon: <Folder className="w-5 h-5" />, route: 'projects' as const },
          { label: 'Шаблоны', icon: <CopyCheck className="w-5 h-5" />, route: 'templates' as const },
          { label: 'Списки покупок', icon: <ShoppingCart className="w-5 h-5" />, route: 'lists' as const },
          { label: 'Привычки', icon: <CheckSquare className="w-5 h-5" />, route: 'habits' as const },
          { label: 'Архив и корзина', icon: <Trash2 className="w-5 h-5" />, route: 'trash' as const },
        ].map((item) => (
          <button
            key={item.route}
            onClick={() => navigate(item.route)}
            className="p-3.5 rounded-2xl bg-[var(--surface)] border border-[var(--line)] hover:bg-[var(--raised)] flex items-center gap-3 text-left transition-colors"
          >
            <span className="text-[var(--accent)] shrink-0">{item.icon}</span>
            <span className="text-xs font-semibold truncate">{item.label}</span>
          </button>
        ))}
      </section>

      {/* Mobile Task Detail Modal */}
      {mobileDetailOpen && activeTask && (
        <div
          className="lg:hidden fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end justify-center"
          onClick={() => setMobileDetailOpen(false)}
        >
          <div
            role="dialog"
            aria-modal="true"
            onClick={(e) => e.stopPropagation()}
            className="w-full bg-[var(--surface)] border-t border-[var(--line)] rounded-t-3xl p-4 max-h-[90dvh] overflow-y-auto"
          >
            <div className="flex justify-end mb-1">
              <button
                onClick={() => setMobileDetailOpen(false)}
                aria-label="Закрыть карточку задачи"
                className="w-10 h-10 rounded-xl hover:bg-[var(--raised)] flex items-center justify-center"
              >
                <X className="w-5 h-5" />
              </button>
            </div>
            <TaskDetailCard
              task={activeTask}
              onEdit={() => {
                setMobileDetailOpen(false);
                openTaskModal({ taskId: activeTask.id });
              }}
              onToggleDone={() => toggleTaskDone(activeTask.id)}
              onArchive={() => {
                archiveTask(activeTask.id);
                setMobileDetailOpen(false);
              }}
              onDelete={() => {
                softDeleteTask(activeTask.id);
                setMobileDetailOpen(false);
              }}
              onFocus={() => {
                setMobileDetailOpen(false);
                handleLaunchFocus(activeTask.id);
              }}
              subtasks={state.subtasks.filter((s) => s.taskId === activeTask.id)}
              onToggleSubtask={toggleSubtask}
              onAddSubtask={(title) => addSubtask(activeTask.id, title)}
              accounts={state.accounts.filter((a) => !a.isArchived)}
              onPayTask={(accId) => payFinancialTask(activeTask.id, accId)}
              hidden={hidden}
              projects={state.projects}
            />
          </div>
        </div>
      )}
    </div>
  );
};

interface TaskDetailCardProps {
  task: Task;
  subtasks: Array<{ id: string; title: string; done: boolean }>;
  accounts: Array<{ id: string; name: string; currency: string }>;
  projects: Array<{ id: string; name: string }>;
  hidden: boolean;
  onEdit: () => void;
  onToggleDone: () => void;
  onArchive: () => void;
  onDelete: () => void;
  onFocus: () => void;
  onToggleSubtask: (id: string) => void;
  onAddSubtask: (title: string) => void;
  onPayTask: (accountId: string) => boolean;
}

const TaskDetailCard: React.FC<TaskDetailCardProps> = ({
  task,
  subtasks,
  accounts,
  projects,
  hidden,
  onEdit,
  onToggleDone,
  onArchive,
  onDelete,
  onFocus,
  onToggleSubtask,
  onAddSubtask,
  onPayTask,
}) => {
  const [newSub, setNewSub] = useState('');
  const [payAccountId, setPayAccountId] = useState(
    task.financialAccountId ?? accounts[0]?.id ?? ''
  );

  const project = projects.find((p) => p.id === task.projectId);

  return (
    <div className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4">
      <div>
        <div className="text-xs text-[var(--muted)] mb-1 flex flex-wrap gap-x-2">
          <span>{project?.name ?? 'Входящие'}</span>
          <span>·</span>
          <span>{PRIORITY_LABELS[task.priority]}</span>
          {task.repeat && task.repeat.type !== 'none' && (
            <>
              <span>·</span>
              <span>{REPEAT_LABELS[task.repeat.type] ?? task.repeat.type}</span>
            </>
          )}
        </div>
        <h2
          className={`text-lg font-bold tracking-tight ${
            task.status === 'done' ? 'line-through text-[var(--muted)]' : ''
          }`}
        >
          {task.title}
        </h2>
        {task.description && (
          <p className="text-sm text-[var(--muted)] mt-1.5">{task.description}</p>
        )}
      </div>

      {/* Date / Time / Tags / Attachments */}
      <div className="text-xs text-[var(--muted)] space-y-1.5 pt-2 border-t border-[var(--line)]">
        <div>
          Срок:{' '}
          <span className="text-[var(--ink)] font-medium">
            {task.deadlineDate ? formatDateRu(task.deadlineDate) : 'Не задан'}
            {task.deadlineTime ? ` в ${task.deadlineTime}` : ''}
          </span>
        </div>
        {task.tags.length > 0 && (
          <div>
            Теги: <span className="text-[var(--ink)]">{task.tags.join(', ')}</span>
          </div>
        )}
        {task.attachments && task.attachments.length > 0 && (
          <div className="pt-1 space-y-1">
            <div className="font-semibold text-[var(--muted)] flex items-center gap-1">
              <Paperclip className="w-3.5 h-3.5" />
              <span>Вложения ({task.attachments.length})</span>
            </div>
            <div className="flex flex-wrap gap-1.5">
              {task.attachments.map((att) =>
                att.dataUrl ? (
                  <a
                    key={att.id}
                    href={att.dataUrl}
                    download={att.name}
                    className="px-2.5 py-1 rounded-lg bg-[var(--bg)] border border-[var(--line)] text-xs text-[var(--accent)] hover:underline truncate max-w-[200px]"
                  >
                    {att.name}
                  </a>
                ) : (
                  <span
                    key={att.id}
                    className="px-2.5 py-1 rounded-lg bg-[var(--bg)] border border-[var(--line)] text-xs text-[var(--ink)] truncate max-w-[200px]"
                  >
                    {att.name}
                  </span>
                )
              )}
            </div>
          </div>
        )}
      </div>

      {/* Primary Actions */}
      <div className="grid grid-cols-2 gap-2">
        <button
          onClick={onToggleDone}
          className="h-10 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
        >
          {task.status === 'done' ? 'Вернуть в работу' : 'Выполнить'}
        </button>
        <button
          onClick={onFocus}
          className="h-10 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold"
        >
          Начать фокус
        </button>
      </div>

      {/* Financial Task Payment Section */}
      {task.budgetMinor > 0 && (
        <div className="p-3.5 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-2.5">
          <div className="flex items-center justify-between">
            <span className="text-xs font-semibold flex items-center gap-1.5">
              <Wallet className="w-4 h-4 text-[var(--accent)]" />
              Бюджет задачи
            </span>
            <span className="font-mono-num text-sm font-bold">
              {formatMoney(task.budgetMinor, 'RUB', hidden)}
            </span>
          </div>
          {task.financialPaid ? (
            <div className="text-xs font-semibold text-[var(--green)]">
              Оплачено · операция записана в финансы
            </div>
          ) : (
            <div className="flex items-center gap-2">
              <select
                value={payAccountId}
                onChange={(e) => setPayAccountId(e.target.value)}
                className="flex-1 h-9 px-2.5 rounded-lg border border-[var(--line)] bg-[var(--surface)] text-xs"
              >
                {accounts.map((a) => (
                  <option key={a.id} value={a.id}>
                    {a.name}
                  </option>
                ))}
              </select>
              <button
                onClick={() => payAccountId && onPayTask(payAccountId)}
                className="h-9 px-3 rounded-lg bg-[var(--green)] text-white text-xs font-semibold whitespace-nowrap"
              >
                Оплатить
              </button>
            </div>
          )}
        </div>
      )}

      {/* Subtasks */}
      <div className="space-y-2 pt-2 border-t border-[var(--line)]">
        <div className="text-xs font-bold text-[var(--muted)]">Подзадачи</div>
        {subtasks.length > 0 && (
          <div className="space-y-1">
            {subtasks.map((s) => (
              <button
                key={s.id}
                onClick={() => onToggleSubtask(s.id)}
                className="w-full py-1.5 px-2 rounded-lg hover:bg-[var(--raised)] flex items-center gap-2 text-left text-sm"
              >
                <span className="text-[var(--accent)]">
                  {s.done ? <Check className="w-4 h-4" /> : <Circle className="w-4 h-4" />}
                </span>
                <span className={s.done ? 'line-through text-[var(--muted)]' : ''}>{s.title}</span>
              </button>
            ))}
          </div>
        )}
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!newSub.trim()) return;
            onAddSubtask(newSub);
            setNewSub('');
          }}
          className="flex gap-2"
        >
          <input
            type="text"
            value={newSub}
            onChange={(e) => setNewSub(e.target.value)}
            placeholder="Добавить подзадачу…"
            className="flex-1 h-9 px-3 rounded-lg border border-[var(--line)] bg-[var(--bg)] text-xs"
          />
          <button
            type="submit"
            className="h-9 px-3 rounded-lg bg-[var(--raised)] text-xs font-semibold"
          >
            Добавить
          </button>
        </form>
      </div>

      {/* Edit / Archive / Delete */}
      <div className="flex items-center justify-between gap-2 pt-2 border-t border-[var(--line)]">
        <button
          onClick={onEdit}
          className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-semibold hover:bg-[var(--raised)]"
        >
          Редактировать
        </button>
        <div className="flex items-center gap-1.5">
          <button
            onClick={onArchive}
            className="h-9 px-3 rounded-lg hover:bg-[var(--raised)] text-xs font-medium text-[var(--muted)] flex items-center gap-1"
          >
            <Archive className="w-3.5 h-3.5" />
            <span>Архив</span>
          </button>
          <button
            onClick={onDelete}
            className="h-9 px-3 rounded-lg hover:bg-[var(--red-tint)] text-xs font-medium text-[var(--red)] flex items-center gap-1"
          >
            <Trash2 className="w-3.5 h-3.5" />
            <span>Удалить</span>
          </button>
        </div>
      </div>
    </div>
  );
};
