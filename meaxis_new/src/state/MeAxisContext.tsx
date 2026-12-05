import React, { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { addDaysIsoDate, todayIsoDate } from '../core/money';
import type {
  Account,
  ActiveFocusState,
  AppRoute,
  DashboardBlockId,
  Debt,
  DensityMode,
  EnabledModules,
  FocusSession,
  Habit,
  Loan,
  MeAxisStoreState,
  PlanItem,
  Project,
  RecurringPayment,
  SpaceScope,
  Task,
  TaskKind,
  TaskStatus,
  TaskTemplate,
  ThemeMode,
  Transaction,
  TransactionSplit,
  TransactionType,
  UnifiedGoal,
} from '../types/meaxis';
import { createInitialState, DEFAULT_DASHBOARD_BLOCKS } from './seedData';

const STORAGE_KEY = 'meaxis_store_v2';

export interface ToastMessage {
  id: string;
  message: string;
  tone?: 'neutral' | 'success' | 'error';
  undo?: () => void;
}

interface QuickEntryOptions {
  open: boolean;
  initialType: TransactionType;
}

interface TaskModalOptions {
  open: boolean;
  editingTaskId?: string | null;
  initialKind?: TaskKind;
  initialDate?: string | null;
}

interface MeAxisContextValue {
  state: MeAxisStoreState;
  route: AppRoute;
  navigate: (route: AppRoute, options?: { taskId?: string; projectFilter?: string }) => void;
  selectedTaskId: string | null;
  setSelectedTaskId: (id: string | null) => void;
  taskProjectFilter: string;
  setTaskProjectFilter: (id: string) => void;
  selectedAccountId: string | null;
  setSelectedAccountId: (id: string | null) => void;
  createMenuOpen: boolean;
  setCreateMenuOpen: (open: boolean) => void;
  quickEntry: QuickEntryOptions;
  openQuickEntry: (type?: TransactionType) => void;
  closeQuickEntry: () => void;
  taskModal: TaskModalOptions;
  openTaskModal: (opts?: { taskId?: string | null; kind?: TaskKind; date?: string | null }) => void;
  closeTaskModal: () => void;
  onboardingOpen: boolean;
  setOnboardingOpen: (open: boolean) => void;
  isLocked: boolean;
  unlockWithPin: (pin: string) => boolean;
  lockApp: () => void;
  toast: ToastMessage | null;
  showToast: (message: string, options?: { undo?: () => void; tone?: 'neutral' | 'success' | 'error' }) => void;
  dismissToast: () => void;

  // Task operations
  toggleTaskDone: (id: string) => void;
  saveTask: (draft: Omit<Task, 'id' | 'createdAt' | 'sortOrder' | 'archived' | 'deletedAt'>, existingId?: string | null) => void;
  setTaskStatus: (id: string, status: TaskStatus) => void;
  bulkCompleteTasks: (ids: string[]) => void;
  archiveTask: (id: string) => void;
  softDeleteTask: (id: string) => void;
  restoreTask: (id: string) => void;
  purgeTask: (id: string) => void;
  toggleSubtask: (subtaskId: string) => void;
  addSubtask: (taskId: string, title: string) => void;
  payFinancialTask: (taskId: string, accountId: string) => boolean;

  // Templates & Projects & Lists
  applyTemplate: (templateId: string) => void;
  addTemplate: (tpl: Omit<TaskTemplate, 'id'>) => void;
  addProject: (name: string, color?: string) => void;
  toggleProjectPin: (id: string) => void;
  mergeProjects: (sourceId: string, targetId: string) => void;
  toggleShoppingItem: (id: string) => void;
  addShoppingItem: (title: string, quantity?: string) => void;
  clearCompletedShopping: () => void;

  // Habits
  incrementHabit: (habitId: string, date?: string) => void;
  decrementHabit: (habitId: string, date?: string) => void;
  addHabit: (habit: Omit<Habit, 'id' | 'archived' | 'completions'>) => void;
  updateHabitWeekdays: (habitId: string, weekdays: number[]) => void;
  toggleArchiveHabit: (habitId: string) => void;

  // Finance (Minor-unit atomic operations)
  addTransaction: (tx: Omit<Transaction, 'id' | 'createdAt'>) => { ok: boolean; error?: string };
  editTransaction: (txId: string, patch: { title: string; category: string; amountMinor: number; date: string; note?: string }) => { ok: boolean; error?: string };
  deleteTransaction: (txId: string) => void;
  refundTransaction: (originalTxId: string, refundMinor: number, accountId: string) => { ok: boolean; error?: string };
  splitTransaction: (txId: string, splits: TransactionSplit[]) => { ok: boolean; error?: string };
  addAccount: (acc: Omit<Account, 'id' | 'isArchived' | 'reconciledAt'>) => void;
  updateAccountName: (id: string, name: string) => void;
  reconcileAccount: (accountId: string, actualBalanceMinor: number) => void;
  updateBudgetLimit: (budgetId: string, limitMinor: number) => void;
  addBudget: (category: string, limitMinor: number) => void;
  addCategory: (name: string, type: 'expense' | 'income', keywords: string[]) => void;
  addEnvelope: (name: string, reservedMinor: number, targetMinor: number | null, note?: string) => void;
  reallocateEnvelope: (fromId: string, toId: string, amountMinor: number) => { ok: boolean; error?: string };
  setEnvelopeReserved: (id: string, reservedMinor: number) => void;
  addPlanItem: (item: Omit<PlanItem, 'id'>) => void;
  togglePlanItemDone: (id: string) => void;
  payRecurringPayment: (id: string) => void;
  skipRecurringPayment: (id: string) => void;
  addRecurringPayment: (rec: Omit<RecurringPayment, 'id'>) => void;
  addDebtPayment: (debtId: string, paymentMinor: number) => void;
  addDebt: (debt: Omit<Debt, 'id' | 'paidMinor' | 'closed'>) => void;
  addLoan: (loan: Omit<Loan, 'id'>) => void;
  addSpendingRequest: (req: { title: string; category: string; amountMinor: number; accountId: string }) => void;
  resolveSpendingRequest: (reqId: string, approved: boolean) => { ok: boolean; error?: string };
  closeMonthSnapshot: (monthKey: string) => void;

  // Goals
  contributeGoal: (goalId: string, amountMinor: number, debitAccountId?: string | null) => void;
  toggleGoalMilestone: (goalId: string, milestoneId: string) => void;
  addGoal: (goal: Omit<UnifiedGoal, 'id'>) => void;

  // Focus controller
  focusDisplaySeconds: number;
  startFocus: () => void;
  pauseFocus: () => void;
  finishFocus: (save: boolean) => void;
  setFocusMode: (mode: ActiveFocusState['mode'], customMinutes?: number) => void;
  setFocusTask: (taskId: string | null) => void;
  toggleFocusDnd: () => void;
  addManualFocusSession: (title: string, minutes: number, taskId?: string | null) => void;

  // Notifications
  markNotificationRead: (id: string, read?: boolean) => void;
  markAllNotificationsRead: () => void;
  snoozeNotification: (id: string, days: number) => void;

  // Settings & Data management
  setTheme: (theme: ThemeMode) => void;
  setDensity: (density: DensityMode) => void;
  togglePrivacyAmounts: () => void;
  setActiveSpace: (space: SpaceScope) => void;
  setCurrentMember: (memberId: string) => void;
  toggleQuietHours: () => void;
  setPinCode: (pin: string | null) => void;
  setEnabledModules: (modules: EnabledModules) => void;
  completeOnboarding: () => void;
  moveDashboardBlock: (id: DashboardBlockId, delta: -1 | 1) => void;
  toggleDashboardBlock: (id: DashboardBlockId) => void;
  toggleDashboardBlockDensity: (id: DashboardBlockId) => void;
  resetDashboardBlocks: () => void;
  exportJsonBackup: () => string;
  importJsonBackup: (json: string) => { ok: boolean; error?: string };
  importCsvTransactions: (rows: Array<{ date: string; title: string; category: string; amountMinor: number; type: TransactionType; accountId: string }>) => number;
  resetAllDemoData: () => void;
}

const MeAxisContext = createContext<MeAxisContextValue | null>(null);

function loadPersistedState(): MeAxisStoreState {
  const defaults = createInitialState();
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return defaults;
    const parsed = JSON.parse(raw) as Partial<MeAxisStoreState>;
    if (!parsed || !Array.isArray(parsed.tasks) || !Array.isArray(parsed.accounts)) {
      return defaults;
    }
    return {
      ...defaults,
      ...parsed,
      settings: {
        ...defaults.settings,
        ...(parsed.settings ?? {}),
        enabledModules: {
          ...defaults.settings.enabledModules,
          ...(parsed.settings?.enabledModules ?? {}),
        },
      },
    };
  } catch {
    return defaults;
  }
}

function advanceTaskRepeatDate(dateIso: string, repeatType: string): string {
  if (repeatType === 'daily') return addDaysIsoDate(dateIso, 1);
  if (repeatType === 'weekly') return addDaysIsoDate(dateIso, 7);
  if (repeatType === 'weekdays') {
    let next = addDaysIsoDate(dateIso, 1);
    const [y, m, d] = next.split('-').map(Number);
    const day = new Date(y, m - 1, d).getDay();
    if (day === 6) next = addDaysIsoDate(next, 2);
    if (day === 0) next = addDaysIsoDate(next, 1);
    return next;
  }
  const [y, m, d] = dateIso.split('-').map(Number);
  const dt = repeatType === 'yearly' ? new Date(y + 1, m - 1, d) : new Date(y, m, d);
  return `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(
    dt.getDate()
  ).padStart(2, '0')}`;
}

export const MeAxisProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [state, setState] = useState<MeAxisStoreState>(loadPersistedState);
  const [route, setRoute] = useState<AppRoute>('today');
  const [selectedTaskId, setSelectedTaskId] = useState<string | null>(state.tasks[0]?.id ?? null);
  const [taskProjectFilter, setTaskProjectFilter] = useState<string>('all');
  const [selectedAccountId, setSelectedAccountId] = useState<string | null>(state.accounts[0]?.id ?? null);
  const [createMenuOpen, setCreateMenuOpen] = useState(false);
  const [quickEntry, setQuickEntry] = useState<QuickEntryOptions>({ open: false, initialType: 'expense' });
  const [taskModal, setTaskModal] = useState<TaskModalOptions>({ open: false });
  const [onboardingOpen, setOnboardingOpen] = useState(false);
  const [isLocked, setIsLocked] = useState<boolean>(() => Boolean(loadPersistedState().settings.pinCode));
  const [toast, setToast] = useState<ToastMessage | null>(null);
  const toastTimerRef = useRef<number | null>(null);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // Ignore storage quota errors
    }
  }, [state]);

  useEffect(() => {
    const apply = () => {
      const prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
      const isBrand = state.settings.theme === 'brand';
      const isDark =
        isBrand ||
        state.settings.theme === 'dark' ||
        (state.settings.theme === 'system' && prefersDark);
      document.documentElement.classList.toggle('dark', isDark);
      document.documentElement.classList.toggle('theme-brand', isBrand);
    };
    apply();
    const mql = window.matchMedia('(prefers-color-scheme: dark)');
    mql.addEventListener('change', apply);
    return () => mql.removeEventListener('change', apply);
  }, [state.settings.theme]);

  const showToast = useCallback(
    (
      message: string,
      options?: { undo?: () => void; tone?: 'neutral' | 'success' | 'error' }
    ) => {
      if (toastTimerRef.current) window.clearTimeout(toastTimerRef.current);
      const id = String(Date.now());
      setToast({ id, message, undo: options?.undo, tone: options?.tone ?? 'neutral' });
      toastTimerRef.current = window.setTimeout(() => {
        setToast(null);
      }, 6000);
    },
    []
  );

  const dismissToast = useCallback(() => {
    if (toastTimerRef.current) window.clearTimeout(toastTimerRef.current);
    setToast(null);
  }, []);

  const navigate = useCallback(
    (nextRoute: AppRoute, options?: { taskId?: string; projectFilter?: string }) => {
      setRoute(nextRoute);
      if (options?.taskId) setSelectedTaskId(options.taskId);
      if (options?.projectFilter !== undefined) setTaskProjectFilter(options.projectFilter);
      setCreateMenuOpen(false);
    },
    []
  );

  const openQuickEntry = useCallback((type: TransactionType = 'expense') => {
    setCreateMenuOpen(false);
    setQuickEntry({ open: true, initialType: type });
  }, []);

  const closeQuickEntry = useCallback(() => {
    setQuickEntry((prev) => ({ ...prev, open: false }));
  }, []);

  const openTaskModal = useCallback(
    (opts?: { taskId?: string | null; kind?: TaskKind; date?: string | null }) => {
      setCreateMenuOpen(false);
      setTaskModal({
        open: true,
        editingTaskId: opts?.taskId ?? null,
        initialKind: opts?.kind ?? 'task',
        initialDate: opts?.date ?? null,
      });
    },
    []
  );

  const closeTaskModal = useCallback(() => {
    setTaskModal({ open: false });
  }, []);

  const unlockWithPin = useCallback(
    (pin: string) => {
      if (!state.settings.pinCode || pin === state.settings.pinCode) {
        setIsLocked(false);
        return true;
      }
      return false;
    },
    [state.settings.pinCode]
  );

  const lockApp = useCallback(() => {
    if (state.settings.pinCode) setIsLocked(true);
  }, [state.settings.pinCode]);

  // --- Focus Ticker ---
  const [tickNow, setTickNow] = useState<number>(() => Date.now());
  useEffect(() => {
    if (state.activeFocus.status !== 'running') return;
    const id = window.setInterval(() => setTickNow(Date.now()), 500);
    return () => window.clearInterval(id);
  }, [state.activeFocus.status]);

  const computeElapsedSeconds = useCallback((af: ActiveFocusState, nowMs: number) => {
    const runningDelta =
      af.status === 'running' && af.startedAtMs !== null
        ? Math.max(0, Math.floor((nowMs - af.startedAtMs) / 1000))
        : 0;
    return af.accumulatedSeconds + runningDelta;
  }, []);

  const focusDisplaySeconds = useMemo(() => {
    const af = state.activeFocus;
    const elapsed = computeElapsedSeconds(af, tickNow);
    if (af.mode === 'free') return elapsed;
    return Math.max(0, af.targetSeconds - elapsed);
  }, [state.activeFocus, tickNow, computeElapsedSeconds]);

  const finishFocus = useCallback(
    (save: boolean) => {
      setState((prev) => {
        const af = prev.activeFocus;
        const elapsed = computeElapsedSeconds(af, Date.now());
        if (af.status === 'idle' && elapsed === 0) return prev;

        const linkedTask = prev.tasks.find((t) => t.id === af.taskId);
        const sessions =
          save && elapsed >= 10
            ? [
                {
                  id: `fs-${Date.now()}`,
                  taskId: af.taskId,
                  projectId: linkedTask?.projectId ?? af.projectId,
                  title: linkedTask?.title ?? 'Свободный фокус',
                  durationSeconds: elapsed,
                  mode: af.mode,
                  completedAt: new Date().toISOString(),
                  date: todayIsoDate(),
                },
                ...prev.focusSessions,
              ]
            : prev.focusSessions;

        return {
          ...prev,
          focusSessions: sessions,
          activeFocus: {
            ...af,
            status: 'idle',
            accumulatedSeconds: 0,
            startedAtMs: null,
          },
        };
      });
      showToast(save ? 'Фокус-сессия сохранена' : 'Таймер сброшен', {
        tone: save ? 'success' : 'neutral',
      });
    },
    [computeElapsedSeconds, showToast]
  );

  useEffect(() => {
    const af = state.activeFocus;
    if (af.status === 'running' && af.mode !== 'free' && focusDisplaySeconds <= 0) {
      finishFocus(true);
    }
  }, [state.activeFocus, focusDisplaySeconds, finishFocus]);

  const startFocus = useCallback(() => {
    setTickNow(Date.now());
    setState((prev) => ({
      ...prev,
      activeFocus: { ...prev.activeFocus, status: 'running', startedAtMs: Date.now() },
    }));
  }, []);

  const pauseFocus = useCallback(() => {
    setState((prev) => {
      const af = prev.activeFocus;
      if (af.status !== 'running') return prev;
      const elapsed = computeElapsedSeconds(af, Date.now());
      return {
        ...prev,
        activeFocus: { ...af, status: 'paused', accumulatedSeconds: elapsed, startedAtMs: null },
      };
    });
  }, [computeElapsedSeconds]);

  const setFocusMode = useCallback((mode: ActiveFocusState['mode'], customMinutes?: number) => {
    setState((prev) => {
      if (prev.activeFocus.status !== 'idle') return prev;
      const targetSeconds =
        mode === 'free' ? 0 : (customMinutes ?? (mode === 'pomodoro' ? 25 : 45)) * 60;
      return {
        ...prev,
        activeFocus: {
          ...prev.activeFocus,
          mode,
          targetSeconds,
          accumulatedSeconds: 0,
          startedAtMs: null,
        },
      };
    });
  }, []);

  const setFocusTask = useCallback((taskId: string | null) => {
    setState((prev) => {
      const t = prev.tasks.find((x) => x.id === taskId);
      return {
        ...prev,
        activeFocus: { ...prev.activeFocus, taskId, projectId: t?.projectId ?? null },
      };
    });
  }, []);

  const toggleFocusDnd = useCallback(() => {
    setState((prev) => ({
      ...prev,
      activeFocus: { ...prev.activeFocus, dndEnabled: !prev.activeFocus.dndEnabled },
    }));
  }, []);

  const addManualFocusSession = useCallback(
    (title: string, minutes: number, taskId?: string | null) => {
      if (minutes <= 0) return;
      const session: FocusSession = {
        id: `fs-${Date.now()}`,
        taskId: taskId ?? null,
        projectId: null,
        title: title.trim() || 'Ручная запись фокуса',
        durationSeconds: Math.round(minutes * 60),
        mode: 'custom',
        completedAt: new Date().toISOString(),
        date: todayIsoDate(),
      };
      setState((prev) => ({ ...prev, focusSessions: [session, ...prev.focusSessions] }));
      showToast('Время фокуса добавлено', { tone: 'success' });
    },
    [showToast]
  );

  // --- Tasks ---
  const toggleTaskDone = useCallback(
    (id: string) => {
      const target = state.tasks.find((t) => t.id === id);
      if (!target) return;
      const prevStatus: TaskStatus = target.status;
      const nextStatus: TaskStatus = prevStatus === 'done' ? 'todo' : 'done';
      const nextRepeatTaskId =
        nextStatus === 'done' && target.repeat && target.repeat.type !== 'none'
          ? `t-rep-${Date.now()}`
          : null;

      setState((prev) => {
        const updatedTasks = prev.tasks.map((t) =>
          t.id === id ? { ...t, status: nextStatus } : t
        );
        if (nextRepeatTaskId && target.repeat && target.repeat.type !== 'none') {
          const baseDate = target.deadlineDate ?? todayIsoDate();
          const nextDate = advanceTaskRepeatDate(baseDate, target.repeat.type);
          const alreadyExists = updatedTasks.some(
            (t) =>
              t.title === target.title &&
              t.deadlineDate === nextDate &&
              !t.archived &&
              !t.deletedAt
          );
          if (!alreadyExists) {
            updatedTasks.unshift({
              ...target,
              id: nextRepeatTaskId,
              status: 'todo',
              financialPaid: false,
              deadlineDate: nextDate,
              createdAt: todayIsoDate(),
            });
          }
        }
        return { ...prev, tasks: updatedTasks };
      });

      showToast(
        nextRepeatTaskId
          ? 'Задача выполнена · создан следующий повтор'
          : prevStatus === 'done'
          ? 'Задача возвращена в работу'
          : 'Задача выполнена',
        {
          undo: () => {
            setState((prev) => ({
              ...prev,
              tasks: prev.tasks
                .filter((t) => t.id !== nextRepeatTaskId)
                .map((t) => (t.id === id ? { ...t, status: prevStatus } : t)),
            }));
          },
        }
      );
    },
    [state.tasks, showToast]
  );

  const setTaskStatus = useCallback((id: string, status: TaskStatus) => {
    setState((prev) => ({
      ...prev,
      tasks: prev.tasks.map((t) => (t.id === id ? { ...t, status } : t)),
    }));
  }, []);

  const bulkCompleteTasks = useCallback(
    (ids: string[]) => {
      if (ids.length === 0) return;
      const prevMap = new Map<string, TaskStatus>();
      for (const t of state.tasks) {
        if (ids.includes(t.id)) prevMap.set(t.id, t.status);
      }
      setState((prev) => ({
        ...prev,
        tasks: prev.tasks.map((t) => (ids.includes(t.id) ? { ...t, status: 'done' } : t)),
      }));
      showToast(`Выполнено задач: ${ids.length}`, {
        undo: () => {
          setState((prev) => ({
            ...prev,
            tasks: prev.tasks.map((t) =>
              prevMap.has(t.id) ? { ...t, status: prevMap.get(t.id)! } : t
            ),
          }));
        },
      });
    },
    [state.tasks, showToast]
  );

  const saveTask = useCallback(
    (
      draft: Omit<Task, 'id' | 'createdAt' | 'sortOrder' | 'archived' | 'deletedAt'>,
      existingId?: string | null
    ) => {
      if (existingId) {
        setState((prev) => ({
          ...prev,
          tasks: prev.tasks.map((t) => (t.id === existingId ? { ...t, ...draft } : t)),
        }));
        showToast('Задача обновлена', { tone: 'success' });
      } else {
        const newId = `t-${Date.now()}`;
        const created: Task = {
          ...draft,
          id: newId,
          sortOrder: Date.now(),
          archived: false,
          deletedAt: null,
          createdAt: todayIsoDate(),
        };
        setState((prev) => ({ ...prev, tasks: [created, ...prev.tasks] }));
        setSelectedTaskId(newId);
        showToast(draft.kind === 'event' ? 'Событие создано' : 'Задача создана', {
          tone: 'success',
        });
      }
    },
    [showToast]
  );

  const archiveTask = useCallback(
    (id: string) => {
      setState((prev) => ({
        ...prev,
        tasks: prev.tasks.map((t) => (t.id === id ? { ...t, archived: true } : t)),
      }));
      showToast('Задача перемещена в архив', {
        undo: () => {
          setState((prev) => ({
            ...prev,
            tasks: prev.tasks.map((t) => (t.id === id ? { ...t, archived: false } : t)),
          }));
        },
      });
    },
    [showToast]
  );

  const softDeleteTask = useCallback(
    (id: string) => {
      setState((prev) => ({
        ...prev,
        tasks: prev.tasks.map((t) => (t.id === id ? { ...t, deletedAt: todayIsoDate() } : t)),
      }));
      showToast('Задача удалена в корзину', {
        undo: () => {
          setState((prev) => ({
            ...prev,
            tasks: prev.tasks.map((t) => (t.id === id ? { ...t, deletedAt: null } : t)),
          }));
        },
      });
    },
    [showToast]
  );

  const restoreTask = useCallback(
    (id: string) => {
      setState((prev) => ({
        ...prev,
        tasks: prev.tasks.map((t) =>
          t.id === id ? { ...t, archived: false, deletedAt: null } : t
        ),
      }));
      showToast('Задача восстановлена', { tone: 'success' });
    },
    [showToast]
  );

  const purgeTask = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      tasks: prev.tasks.filter((t) => t.id !== id),
      subtasks: prev.subtasks.filter((s) => s.taskId !== id),
    }));
  }, []);

  const toggleSubtask = useCallback((subtaskId: string) => {
    setState((prev) => ({
      ...prev,
      subtasks: prev.subtasks.map((s) => (s.id === subtaskId ? { ...s, done: !s.done } : s)),
    }));
  }, []);

  const addSubtask = useCallback((taskId: string, title: string) => {
    const clean = title.trim();
    if (!clean) return;
    setState((prev) => ({
      ...prev,
      subtasks: [...prev.subtasks, { id: `sub-${Date.now()}`, taskId, title: clean, done: false }],
    }));
  }, []);

  const payFinancialTask = useCallback(
    (taskId: string, accountId: string): boolean => {
      const task = state.tasks.find((t) => t.id === taskId);
      const acc = state.accounts.find((a) => a.id === accountId);
      if (!task || !acc || task.financialPaid || task.budgetMinor <= 0) {
        return false;
      }
      const tx: Transaction = {
        id: `tx-ft-${Date.now()}`,
        type: 'expense',
        title: task.title,
        category: 'Оплата задачи',
        amountMinor: task.budgetMinor,
        accountId: acc.id,
        date: todayIsoDate(),
        note: 'Оплачено из карточки задачи',
        tags: task.tags,
        linkedTaskId: task.id,
        spaceId: task.spaceId,
        createdAt: todayIsoDate(),
      };
      setState((prev) => {
        const latestTask = prev.tasks.find((t) => t.id === taskId);
        if (!latestTask || latestTask.financialPaid) return prev;
        return {
          ...prev,
          tasks: prev.tasks.map((t) =>
            t.id === taskId
              ? { ...t, financialPaid: true, status: 'done', financialAccountId: accountId }
              : t
          ),
          accounts: prev.accounts.map((a) =>
            a.id === accountId ? { ...a, balanceMinor: a.balanceMinor - task.budgetMinor } : a
          ),
          transactions: [tx, ...prev.transactions],
        };
      });
      showToast('Задача оплачена, остаток счёта обновлён', { tone: 'success' });
      return true;
    },
    [state.tasks, state.accounts, showToast]
  );

  // --- Templates, Projects & Shopping ---
  const applyTemplate = useCallback(
    (templateId: string) => {
      const tpl = state.templates.find((t) => t.id === templateId);
      if (!tpl) return;
      const today = todayIsoDate();
      const created: Task[] = tpl.items.map((item, idx) => ({
        id: `t-tpl-${Date.now()}-${idx}`,
        title: item.title,
        status: 'todo',
        kind: 'task',
        priority: item.priority,
        projectId: null,
        tags: item.tags ?? [],
        deadlineDate: today,
        deadlineTime: null,
        allDay: true,
        repeat: null,
        durationMinutes: item.durationMinutes ?? null,
        budgetMinor: 0,
        financialAccountId: null,
        financialPaid: false,
        attachments: [],
        pinned: false,
        sortOrder: Date.now() + idx,
        archived: false,
        deletedAt: null,
        spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
        createdAt: today,
      }));
      setState((prev) => ({ ...prev, tasks: [...created, ...prev.tasks] }));
      showToast(`Применён шаблон «${tpl.name}» (${created.length} задач)`, { tone: 'success' });
    },
    [state.templates, state.settings.activeSpace, showToast]
  );

  const addTemplate = useCallback(
    (tpl: Omit<TaskTemplate, 'id'>) => {
      setState((prev) => ({
        ...prev,
        templates: [...prev.templates, { ...tpl, id: `tpl-${Date.now()}` }],
      }));
      showToast('Шаблон сохранён', { tone: 'success' });
    },
    [showToast]
  );

  const addProject = useCallback(
    (name: string, color = '#5545CF') => {
      const clean = name.trim();
      if (!clean) return;
      const proj: Project = {
        id: `proj-${Date.now()}`,
        name: clean,
        color,
        pinned: false,
        archived: false,
        spaceId: state.settings.activeSpace === 'all' ? 'personal' : state.settings.activeSpace,
      };
      setState((prev) => ({ ...prev, projects: [...prev.projects, proj] }));
      showToast('Проект создан', { tone: 'success' });
    },
    [state.settings.activeSpace, showToast]
  );

  const toggleProjectPin = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      projects: prev.projects.map((p) => (p.id === id ? { ...p, pinned: !p.pinned } : p)),
    }));
  }, []);

  const mergeProjects = useCallback(
    (sourceId: string, targetId: string) => {
      if (!sourceId || !targetId || sourceId === targetId) return;
      setState((prev) => ({
        ...prev,
        tasks: prev.tasks.map((t) =>
          t.projectId === sourceId ? { ...t, projectId: targetId } : t
        ),
        goals: prev.goals.map((g) =>
          g.projectId === sourceId ? { ...g, projectId: targetId } : g
        ),
        projects: prev.projects.filter((p) => p.id !== sourceId),
      }));
      showToast('Проекты объединены, задачи перенесены', { tone: 'success' });
    },
    [showToast]
  );

  const toggleShoppingItem = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      shoppingItems: prev.shoppingItems.map((item) =>
        item.id === id ? { ...item, done: !item.done } : item
      ),
    }));
  }, []);

  const addShoppingItem = useCallback((title: string, quantity?: string) => {
    const clean = title.trim();
    if (!clean) return;
    setState((prev) => ({
      ...prev,
      shoppingItems: [
        ...prev.shoppingItems,
        { id: `shop-${Date.now()}`, title: clean, quantity: quantity?.trim() || undefined, done: false },
      ],
    }));
  }, []);

  const clearCompletedShopping = useCallback(() => {
    setState((prev) => ({
      ...prev,
      shoppingItems: prev.shoppingItems.filter((i) => !i.done),
    }));
  }, []);

  // --- Habits ---
  const incrementHabit = useCallback((habitId: string, date = todayIsoDate()) => {
    setState((prev) => ({
      ...prev,
      habits: prev.habits.map((h) => {
        if (h.id !== habitId) return h;
        const cur = h.completions[date] ?? 0;
        const step = h.unit === 'minutes' && h.targetCount >= 10 ? 5 : 1;
        const next = h.targetCount === 1 ? (cur >= 1 ? 0 : 1) : cur + step;
        return { ...h, completions: { ...h.completions, [date]: next } };
      }),
    }));
  }, []);

  const decrementHabit = useCallback((habitId: string, date = todayIsoDate()) => {
    setState((prev) => ({
      ...prev,
      habits: prev.habits.map((h) => {
        if (h.id !== habitId) return h;
        const cur = h.completions[date] ?? 0;
        const step = h.unit === 'minutes' && h.targetCount >= 10 ? 5 : 1;
        const next = Math.max(0, cur - step);
        return { ...h, completions: { ...h.completions, [date]: next } };
      }),
    }));
  }, []);

  const addHabit = useCallback(
    (habit: Omit<Habit, 'id' | 'archived' | 'completions'>) => {
      setState((prev) => ({
        ...prev,
        habits: [
          ...prev.habits,
          { ...habit, id: `hab-${Date.now()}`, archived: false, completions: {} },
        ],
      }));
      showToast('Привычка добавлена', { tone: 'success' });
    },
    [showToast]
  );

  const updateHabitWeekdays = useCallback((habitId: string, weekdays: number[]) => {
    setState((prev) => ({
      ...prev,
      habits: prev.habits.map((h) =>
        h.id === habitId ? { ...h, fixedWeekdays: weekdays } : h
      ),
    }));
  }, []);

  const toggleArchiveHabit = useCallback(
    (habitId: string) => {
      setState((prev) => ({
        ...prev,
        habits: prev.habits.map((h) =>
          h.id === habitId ? { ...h, archived: !h.archived } : h
        ),
      }));
      showToast('Статус привычки обновлён');
    },
    [showToast]
  );

  // --- Finance ---
  const addTransaction = useCallback(
    (txDraft: Omit<Transaction, 'id' | 'createdAt'>): { ok: boolean; error?: string } => {
      if (txDraft.amountMinor <= 0) {
        return { ok: false, error: 'Сумма должна быть больше нуля' };
      }
      if (txDraft.type === 'transfer') {
        if (!txDraft.toAccountId || txDraft.toAccountId === txDraft.accountId) {
          return { ok: false, error: 'Выберите два разных счёта для перевода' };
        }
        const fromAcc = state.accounts.find((a) => a.id === txDraft.accountId);
        const toAcc = state.accounts.find((a) => a.id === txDraft.toAccountId);
        if (
          fromAcc &&
          toAcc &&
          fromAcc.currency !== toAcc.currency &&
          (!txDraft.toAmountMinor || txDraft.toAmountMinor <= 0)
        ) {
          return {
            ok: false,
            error: `Укажите сумму зачисления в ${toAcc.currency} для мультивалютного перевода`,
          };
        }
      }

      const newId = `tx-${Date.now()}`;
      const tx: Transaction = { ...txDraft, id: newId, createdAt: todayIsoDate() };

      setState((prev) => {
        const nextAccounts = prev.accounts.map((acc) => {
          if (tx.type === 'expense' && acc.id === tx.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor - tx.amountMinor };
          }
          if (tx.type === 'income' && acc.id === tx.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor + tx.amountMinor };
          }
          if (tx.type === 'transfer') {
            if (acc.id === tx.accountId) {
              return { ...acc, balanceMinor: acc.balanceMinor - tx.amountMinor };
            }
            if (acc.id === tx.toAccountId) {
              return {
                ...acc,
                balanceMinor: acc.balanceMinor + (tx.toAmountMinor ?? tx.amountMinor),
              };
            }
          }
          return acc;
        });

        const recentPairs = [
          { accountId: tx.accountId, category: tx.category, type: tx.type },
          ...prev.settings.recentQuickPairs.filter(
            (p) =>
              !(p.accountId === tx.accountId && p.category === tx.category && p.type === tx.type)
          ),
        ].slice(0, 4);

        return {
          ...prev,
          accounts: nextAccounts,
          transactions: [tx, ...prev.transactions],
          settings: { ...prev.settings, recentQuickPairs: recentPairs },
        };
      });

      showToast('Операция записана', {
        tone: 'success',
        undo: () => {
          setState((prev) => {
            const target = prev.transactions.find((t) => t.id === newId);
            if (!target) return prev;
            return {
              ...prev,
              accounts: prev.accounts.map((acc) => {
                if (target.type === 'expense' && acc.id === target.accountId) {
                  return { ...acc, balanceMinor: acc.balanceMinor + target.amountMinor };
                }
                if (target.type === 'income' && acc.id === target.accountId) {
                  return { ...acc, balanceMinor: acc.balanceMinor - target.amountMinor };
                }
                if (target.type === 'transfer') {
                  if (acc.id === target.accountId) {
                    return { ...acc, balanceMinor: acc.balanceMinor + target.amountMinor };
                  }
                  if (acc.id === target.toAccountId) {
                    return {
                      ...acc,
                      balanceMinor:
                        acc.balanceMinor - (target.toAmountMinor ?? target.amountMinor),
                    };
                  }
                }
                return acc;
              }),
              transactions: prev.transactions.filter((t) => t.id !== newId),
            };
          });
        },
      });

      return { ok: true };
    },
    [state.accounts, showToast]
  );

  const editTransaction = useCallback(
    (
      txId: string,
      patch: { title: string; category: string; amountMinor: number; date: string; note?: string }
    ): { ok: boolean; error?: string } => {
      if (patch.amountMinor <= 0) {
        return { ok: false, error: 'Сумма должна быть больше нуля' };
      }
      const existing = state.transactions.find((t) => t.id === txId);
      if (!existing) return { ok: false, error: 'Операция не найдена' };

      const delta = patch.amountMinor - existing.amountMinor;
      setState((prev) => ({
        ...prev,
        accounts: prev.accounts.map((acc) => {
          if (existing.type === 'expense' && acc.id === existing.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor - delta };
          }
          if (existing.type === 'income' && acc.id === existing.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor + delta };
          }
          return acc;
        }),
        transactions: prev.transactions.map((t) =>
          t.id === txId ? { ...t, ...patch, splits: undefined } : t
        ),
      }));
      showToast('Операция обновлена, остаток пересчитан', { tone: 'success' });
      return { ok: true };
    },
    [state.transactions, showToast]
  );

  const deleteTransaction = useCallback(
    (txId: string) => {
      const snapshot = state.transactions.find((t) => t.id === txId);
      if (!snapshot) return;

      setState((prev) => {
        const restoredAccounts = prev.accounts.map((acc) => {
          if (snapshot.type === 'expense' && acc.id === snapshot.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor + snapshot.amountMinor };
          }
          if (snapshot.type === 'income' && acc.id === snapshot.accountId) {
            return { ...acc, balanceMinor: acc.balanceMinor - snapshot.amountMinor };
          }
          if (snapshot.type === 'transfer') {
            if (acc.id === snapshot.accountId) {
              return { ...acc, balanceMinor: acc.balanceMinor + snapshot.amountMinor };
            }
            if (acc.id === snapshot.toAccountId) {
              return {
                ...acc,
                balanceMinor:
                  acc.balanceMinor - (snapshot.toAmountMinor ?? snapshot.amountMinor),
              };
            }
          }
          return acc;
        });

        const nextTasks = snapshot.linkedTaskId
          ? prev.tasks.map((t) =>
              t.id === snapshot.linkedTaskId ? { ...t, financialPaid: false } : t
            )
          : prev.tasks;

        return {
          ...prev,
          accounts: restoredAccounts,
          tasks: nextTasks,
          transactions: prev.transactions.filter((t) => t.id !== txId),
        };
      });

      showToast('Операция удалена, остаток пересчитан', {
        undo: () => {
          setState((prev) => ({
            ...prev,
            accounts: prev.accounts.map((acc) => {
              if (snapshot.type === 'expense' && acc.id === snapshot.accountId) {
                return { ...acc, balanceMinor: acc.balanceMinor - snapshot.amountMinor };
              }
              if (snapshot.type === 'income' && acc.id === snapshot.accountId) {
                return { ...acc, balanceMinor: acc.balanceMinor + snapshot.amountMinor };
              }
              if (snapshot.type === 'transfer') {
                if (acc.id === snapshot.accountId) {
                  return { ...acc, balanceMinor: acc.balanceMinor - snapshot.amountMinor };
                }
                if (acc.id === snapshot.toAccountId) {
                  return {
                    ...acc,
                    balanceMinor:
                      acc.balanceMinor + (snapshot.toAmountMinor ?? snapshot.amountMinor),
                  };
                }
              }
              return acc;
            }),
            transactions: [snapshot, ...prev.transactions],
          }));
        },
      });
    },
    [state.transactions, showToast]
  );

  const refundTransaction = useCallback(
    (
      originalTxId: string,
      refundMinor: number,
      accountId: string
    ): { ok: boolean; error?: string } => {
      const orig = state.transactions.find((t) => t.id === originalTxId);
      if (!orig || orig.type !== 'expense') {
        return { ok: false, error: 'Возврат возможен только по расходной операции' };
      }
      const alreadyRefunded = state.transactions
        .filter((t) => t.refundOfTxId === originalTxId)
        .reduce((s, t) => s + t.amountMinor, 0);
      const maxAvailable = orig.amountMinor - alreadyRefunded;
      if (refundMinor <= 0 || refundMinor > maxAvailable) {
        return { ok: false, error: 'Сумма возврата превышает невозвращённый остаток' };
      }

      const refundTx: Transaction = {
        id: `tx-ref-${Date.now()}`,
        type: 'income',
        title: `Возврат: ${orig.title}`,
        category: orig.category,
        amountMinor: refundMinor,
        accountId,
        date: todayIsoDate(),
        note: `Возврат по операции от ${orig.date}`,
        tags: ['возврат'],
        refundOfTxId: orig.id,
        spaceId: orig.spaceId,
        createdAt: todayIsoDate(),
      };

      setState((prev) => ({
        ...prev,
        accounts: prev.accounts.map((a) =>
          a.id === accountId ? { ...a, balanceMinor: a.balanceMinor + refundMinor } : a
        ),
        transactions: [refundTx, ...prev.transactions],
      }));
      showToast('Возврат оформлен и учтён в категории', { tone: 'success' });
      return { ok: true };
    },
    [state.transactions, showToast]
  );

  const splitTransaction = useCallback(
    (txId: string, splits: TransactionSplit[]): { ok: boolean; error?: string } => {
      const orig = state.transactions.find((t) => t.id === txId);
      if (!orig || orig.type !== 'expense') {
        return { ok: false, error: 'Разделить можно только расходную операцию' };
      }
      const sum = splits.reduce((s, sp) => s + sp.amountMinor, 0);
      if (sum !== orig.amountMinor || splits.some((sp) => sp.amountMinor <= 0)) {
        return { ok: false, error: 'Сумма долей должна точно равняться сумме чека' };
      }
      setState((prev) => ({
        ...prev,
        transactions: prev.transactions.map((t) =>
          t.id === txId ? { ...t, splits } : t
        ),
      }));
      showToast('Чек разделён по категориям без двойного списания', { tone: 'success' });
      return { ok: true };
    },
    [state.transactions, showToast]
  );

  const addAccount = useCallback(
    (acc: Omit<Account, 'id' | 'isArchived' | 'reconciledAt'>) => {
      const id = `acc-${Date.now()}`;
      setState((prev) => ({
        ...prev,
        accounts: [...prev.accounts, { ...acc, id, isArchived: false, reconciledAt: todayIsoDate() }],
      }));
      setSelectedAccountId(id);
      showToast('Счёт добавлен', { tone: 'success' });
    },
    [showToast]
  );

  const updateAccountName = useCallback((id: string, name: string) => {
    const clean = name.trim();
    if (!clean) return;
    setState((prev) => ({
      ...prev,
      accounts: prev.accounts.map((a) => (a.id === id ? { ...a, name: clean } : a)),
    }));
  }, []);

  const reconcileAccount = useCallback(
    (accountId: string, actualBalanceMinor: number) => {
      const acc = state.accounts.find((a) => a.id === accountId);
      if (!acc) return;
      const diff = actualBalanceMinor - acc.balanceMinor;
      if (diff === 0) {
        setState((prev) => ({
          ...prev,
          accounts: prev.accounts.map((a) =>
            a.id === accountId ? { ...a, reconciledAt: todayIsoDate() } : a
          ),
        }));
        showToast('Остаток подтверждён без расхождений', { tone: 'success' });
        return;
      }

      const tx: Transaction = {
        id: `tx-rec-${Date.now()}`,
        type: diff > 0 ? 'income' : 'expense',
        title: `Сверка счёта: ${acc.name}`,
        category: 'Корректировка',
        amountMinor: Math.abs(diff),
        accountId,
        date: todayIsoDate(),
        note: 'Автоматическая корректировка при сверке остатка',
        tags: ['сверка'],
        spaceId: acc.spaceId,
        createdAt: todayIsoDate(),
      };

      setState((prev) => ({
        ...prev,
        accounts: prev.accounts.map((a) =>
          a.id === accountId
            ? { ...a, balanceMinor: actualBalanceMinor, reconciledAt: todayIsoDate() }
            : a
        ),
        transactions: [tx, ...prev.transactions],
      }));
      showToast('Сверка выполнена, создана корректирующая операция', { tone: 'success' });
    },
    [state.accounts, showToast]
  );

  const updateBudgetLimit = useCallback(
    (budgetId: string, limitMinor: number) => {
      if (limitMinor <= 0) return;
      setState((prev) => ({
        ...prev,
        budgets: prev.budgets.map((b) => (b.id === budgetId ? { ...b, limitMinor } : b)),
      }));
      showToast('Лимит бюджета обновлён', { tone: 'success' });
    },
    [showToast]
  );

  const addBudget = useCallback(
    (category: string, limitMinor: number) => {
      const clean = category.trim();
      if (!clean || limitMinor <= 0) return;
      setState((prev) => ({
        ...prev,
        budgets: [...prev.budgets, { id: `b-${Date.now()}`, category: clean, limitMinor, period: 'month' }],
      }));
      showToast('Бюджет добавлен', { tone: 'success' });
    },
    [showToast]
  );

  const addCategory = useCallback(
    (name: string, type: 'expense' | 'income', keywords: string[]) => {
      const clean = name.trim();
      if (!clean) return;
      setState((prev) => ({
        ...prev,
        categories: [
          ...prev.categories,
          { id: `cat-${Date.now()}`, name: clean, type, keywords },
        ],
      }));
      showToast('Категория добавлена', { tone: 'success' });
    },
    [showToast]
  );

  const addEnvelope = useCallback(
    (name: string, reservedMinor: number, targetMinor: number | null, note?: string) => {
      const clean = name.trim();
      if (!clean || reservedMinor < 0) return;
      setState((prev) => ({
        ...prev,
        envelopes: [
          ...prev.envelopes,
          { id: `env-${Date.now()}`, name: clean, reservedMinor, targetMinor, note },
        ],
      }));
      showToast('Конверт создан', { tone: 'success' });
    },
    [showToast]
  );

  const reallocateEnvelope = useCallback(
    (fromId: string, toId: string, amountMinor: number): { ok: boolean; error?: string } => {
      if (fromId === toId || amountMinor <= 0) {
        return { ok: false, error: 'Укажите разные конверты и сумму больше нуля' };
      }
      const fromEnv = state.envelopes.find((e) => e.id === fromId);
      if (!fromEnv || fromEnv.reservedMinor < amountMinor) {
        return { ok: false, error: 'Недостаточно средств в исходном конверте' };
      }
      setState((prev) => ({
        ...prev,
        envelopes: prev.envelopes.map((e) => {
          if (e.id === fromId) return { ...e, reservedMinor: e.reservedMinor - amountMinor };
          if (e.id === toId) return { ...e, reservedMinor: e.reservedMinor + amountMinor };
          return e;
        }),
      }));
      showToast('Средства перераспределены между конвертами', { tone: 'success' });
      return { ok: true };
    },
    [state.envelopes, showToast]
  );

  const setEnvelopeReserved = useCallback(
    (id: string, reservedMinor: number) => {
      if (reservedMinor < 0) return;
      setState((prev) => ({
        ...prev,
        envelopes: prev.envelopes.map((e) => (e.id === id ? { ...e, reservedMinor } : e)),
      }));
      showToast('Резерв конверта обновлён');
    },
    [showToast]
  );

  const addPlanItem = useCallback(
    (item: Omit<PlanItem, 'id'>) => {
      setState((prev) => ({
        ...prev,
        planItems: [...prev.planItems, { ...item, id: `pl-${Date.now()}` }],
      }));
      showToast('Пункт плана добавлен', { tone: 'success' });
    },
    [showToast]
  );

  const togglePlanItemDone = useCallback((id: string) => {
    setState((prev) => ({
      ...prev,
      planItems: prev.planItems.map((p) => (p.id === id ? { ...p, done: !p.done } : p)),
    }));
  }, []);

  const advanceCadenceDate = (date: string, cadence: RecurringPayment['cadence']) => {
    if (cadence === 'weekly') return addDaysIsoDate(date, 7);
    const [y, m, d] = date.split('-').map(Number);
    const next = cadence === 'yearly' ? new Date(y + 1, m - 1, d) : new Date(y, m, d);
    return `${next.getFullYear()}-${String(next.getMonth() + 1).padStart(2, '0')}-${String(
      next.getDate()
    ).padStart(2, '0')}`;
  };

  const payRecurringPayment = useCallback(
    (id: string) => {
      setState((prev) => {
        const rec = prev.recurringPayments.find((r) => r.id === id);
        if (!rec) return prev;
        const tx: Transaction = {
          id: `tx-recp-${Date.now()}`,
          type: rec.type,
          title: rec.title,
          category: rec.category,
          amountMinor: rec.amountMinor,
          accountId: rec.accountId,
          date: todayIsoDate(),
          note: 'Регулярный платёж',
          tags: ['регулярный'],
          linkedRecurringId: rec.id,
          spaceId: 'personal',
          createdAt: todayIsoDate(),
        };
        return {
          ...prev,
          accounts: prev.accounts.map((a) =>
            a.id === rec.accountId
              ? {
                  ...a,
                  balanceMinor:
                    rec.type === 'income'
                      ? a.balanceMinor + rec.amountMinor
                      : a.balanceMinor - rec.amountMinor,
                }
              : a
          ),
          transactions: [tx, ...prev.transactions],
          recurringPayments: prev.recurringPayments.map((r) =>
            r.id === id ? { ...r, nextDate: advanceCadenceDate(r.nextDate, r.cadence) } : r
          ),
        };
      });
      showToast('Платёж проведён, дата сдвинута', { tone: 'success' });
    },
    [showToast]
  );

  const skipRecurringPayment = useCallback(
    (id: string) => {
      setState((prev) => ({
        ...prev,
        recurringPayments: prev.recurringPayments.map((r) =>
          r.id === id ? { ...r, nextDate: advanceCadenceDate(r.nextDate, r.cadence) } : r
        ),
      }));
      showToast('Платёж пропущен без списания средств');
    },
    [showToast]
  );

  const addRecurringPayment = useCallback(
    (rec: Omit<RecurringPayment, 'id'>) => {
      setState((prev) => ({
        ...prev,
        recurringPayments: [...prev.recurringPayments, { ...rec, id: `rec-${Date.now()}` }],
      }));
      showToast('Регулярный платёж создан', { tone: 'success' });
    },
    [showToast]
  );

  const addDebtPayment = useCallback(
    (debtId: string, paymentMinor: number) => {
      if (paymentMinor <= 0) return;
      setState((prev) => ({
        ...prev,
        debts: prev.debts.map((d) => {
          if (d.id !== debtId) return d;
          const nextPaid = Math.min(d.amountMinor, d.paidMinor + paymentMinor);
          return { ...d, paidMinor: nextPaid, closed: nextPaid >= d.amountMinor };
        }),
      }));
      showToast('Платёж по долгу учтён', { tone: 'success' });
    },
    [showToast]
  );

  const addDebt = useCallback(
    (debt: Omit<Debt, 'id' | 'paidMinor' | 'closed'>) => {
      setState((prev) => ({
        ...prev,
        debts: [...prev.debts, { ...debt, id: `debt-${Date.now()}`, paidMinor: 0, closed: false }],
      }));
      showToast('Долг добавлен', { tone: 'success' });
    },
    [showToast]
  );

  const addLoan = useCallback(
    (loan: Omit<Loan, 'id'>) => {
      setState((prev) => ({
        ...prev,
        loans: [...prev.loans, { ...loan, id: `loan-${Date.now()}` }],
      }));
      showToast('Кредит добавлен', { tone: 'success' });
    },
    [showToast]
  );

  const addSpendingRequest = useCallback(
    (req: { title: string; category: string; amountMinor: number; accountId: string }) => {
      setState((prev) => ({
        ...prev,
        spendingRequests: [
          {
            id: `req-${Date.now()}`,
            ...req,
            requestedByMemberId: prev.settings.currentMemberId,
            status: 'pending',
            createdAt: todayIsoDate(),
          },
          ...prev.spendingRequests,
        ],
      }));
      showToast('Запрос расхода отправлен на согласование', { tone: 'success' });
    },
    [showToast]
  );

  const resolveSpendingRequest = useCallback(
    (reqId: string, approved: boolean): { ok: boolean; error?: string } => {
      const currentMember = state.members.find((m) => m.id === state.settings.currentMemberId);
      if (currentMember?.role === 'member') {
        return { ok: false, error: 'Недостаточно прав: согласование доступно владельцу или администратору' };
      }
      const req = state.spendingRequests.find((r) => r.id === reqId);
      if (!req || req.status !== 'pending') return { ok: false, error: 'Запрос уже обработан' };

      setState((prev) => {
        let nextAccounts = prev.accounts;
        let nextTx = prev.transactions;
        if (approved) {
          nextAccounts = prev.accounts.map((a) =>
            a.id === req.accountId ? { ...a, balanceMinor: a.balanceMinor - req.amountMinor } : a
          );
          nextTx = [
            {
              id: `tx-req-${Date.now()}`,
              type: 'expense',
              title: req.title,
              category: req.category,
              amountMinor: req.amountMinor,
              accountId: req.accountId,
              date: todayIsoDate(),
              note: 'Одобрено по семейному запросу',
              tags: ['запрос'],
              spaceId: 'family',
              createdAt: todayIsoDate(),
            },
            ...prev.transactions,
          ];
        }
        return {
          ...prev,
          accounts: nextAccounts,
          transactions: nextTx,
          spendingRequests: prev.spendingRequests.map((r) =>
            r.id === reqId ? { ...r, status: approved ? 'approved' : 'rejected' } : r
          ),
        };
      });
      showToast(approved ? 'Запрос одобрен, операция записана' : 'Запрос отклонён');
      return { ok: true };
    },
    [state.members, state.settings.currentMemberId, state.spendingRequests, showToast]
  );

  const closeMonthSnapshot = useCallback(
    (monthKey: string) => {
      const incomeMinor = state.transactions
        .filter((t) => t.type === 'income' && t.date.startsWith(monthKey))
        .reduce((s, t) => s + t.amountMinor, 0);
      const expenseMinor = state.transactions
        .filter((t) => t.type === 'expense' && t.date.startsWith(monthKey))
        .reduce((s, t) => s + t.amountMinor, 0);
      const totalBalanceMinor = state.accounts
        .filter((a) => !a.isArchived && a.currency === 'RUB')
        .reduce((s, a) => s + a.balanceMinor, 0);

      setState((prev) => ({
        ...prev,
        closedMonths: [
          { monthKey, closedAt: todayIsoDate(), incomeMinor, expenseMinor, totalBalanceMinor },
          ...prev.closedMonths.filter((m) => m.monthKey !== monthKey),
        ],
      }));
      showToast(`Месяц ${monthKey} закрыт и зафиксирован в отчётах`, { tone: 'success' });
    },
    [state.transactions, state.accounts, showToast]
  );

  // --- Goals ---
  const contributeGoal = useCallback(
    (goalId: string, amountMinor: number, debitAccountId?: string | null) => {
      if (amountMinor <= 0) return;
      setState((prev) => {
        const goal = prev.goals.find((g) => g.id === goalId);
        if (!goal) return prev;
        let nextAccounts = prev.accounts;
        let nextTx = prev.transactions;
        if (debitAccountId) {
          nextAccounts = prev.accounts.map((a) =>
            a.id === debitAccountId ? { ...a, balanceMinor: a.balanceMinor - amountMinor } : a
          );
          nextTx = [
            {
              id: `tx-goal-${Date.now()}`,
              type: 'expense',
              title: `Пополнение цели: ${goal.title}`,
              category: 'Цели и резервы',
              amountMinor,
              accountId: debitAccountId,
              date: todayIsoDate(),
              tags: ['цель'],
              spaceId: goal.spaceId,
              createdAt: todayIsoDate(),
            },
            ...prev.transactions,
          ];
        }
        return {
          ...prev,
          accounts: nextAccounts,
          transactions: nextTx,
          goals: prev.goals.map((g) =>
            g.id === goalId ? { ...g, currentAmountMinor: g.currentAmountMinor + amountMinor } : g
          ),
        };
      });
      showToast('Прогресс цели обновлён', { tone: 'success' });
    },
    [showToast]
  );

  const toggleGoalMilestone = useCallback((goalId: string, milestoneId: string) => {
    setState((prev) => ({
      ...prev,
      goals: prev.goals.map((g) =>
        g.id === goalId
          ? {
              ...g,
              milestones: g.milestones.map((m) =>
                m.id === milestoneId ? { ...m, done: !m.done } : m
              ),
            }
          : g
      ),
    }));
  }, []);

  const addGoal = useCallback(
    (goal: Omit<UnifiedGoal, 'id'>) => {
      setState((prev) => ({ ...prev, goals: [...prev.goals, { ...goal, id: `goal-${Date.now()}` }] }));
      showToast('Цель создана', { tone: 'success' });
    },
    [showToast]
  );

  // --- Notifications ---
  const markNotificationRead = useCallback((id: string, read = true) => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => (n.id === id ? { ...n, read } : n)),
    }));
  }, []);

  const markAllNotificationsRead = useCallback(() => {
    setState((prev) => ({
      ...prev,
      notifications: prev.notifications.map((n) => ({ ...n, read: true })),
    }));
  }, []);

  const snoozeNotification = useCallback(
    (id: string, days: number) => {
      const until = addDaysIsoDate(todayIsoDate(), days);
      setState((prev) => ({
        ...prev,
        notifications: prev.notifications.map((n) =>
          n.id === id ? { ...n, snoozedUntil: until, read: true } : n
        ),
      }));
      showToast(`Напоминание отложено до ${until}`);
    },
    [showToast]
  );

  // --- Settings & Dashboard ---
  const setTheme = useCallback((theme: ThemeMode) => {
    setState((prev) => ({ ...prev, settings: { ...prev.settings, theme } }));
  }, []);

  const setDensity = useCallback((density: DensityMode) => {
    setState((prev) => ({ ...prev, settings: { ...prev.settings, density } }));
  }, []);

  const togglePrivacyAmounts = useCallback(() => {
    setState((prev) => ({
      ...prev,
      settings: { ...prev.settings, privacyHideAmounts: !prev.settings.privacyHideAmounts },
    }));
  }, []);

  const setActiveSpace = useCallback((activeSpace: SpaceScope) => {
    setState((prev) => ({ ...prev, settings: { ...prev.settings, activeSpace } }));
  }, []);

  const setCurrentMember = useCallback((currentMemberId: string) => {
    setState((prev) => ({ ...prev, settings: { ...prev.settings, currentMemberId } }));
  }, []);

  const toggleQuietHours = useCallback(() => {
    setState((prev) => ({
      ...prev,
      settings: { ...prev.settings, quietHoursEnabled: !prev.settings.quietHoursEnabled },
    }));
  }, []);

  const setPinCode = useCallback(
    (pinCode: string | null) => {
      setState((prev) => ({ ...prev, settings: { ...prev.settings, pinCode } }));
      if (!pinCode) setIsLocked(false);
      showToast(pinCode ? 'PIN-код установлен' : 'PIN-код отключён', { tone: 'success' });
    },
    [showToast]
  );

  const setEnabledModules = useCallback((enabledModules: EnabledModules) => {
    setState((prev) => ({ ...prev, settings: { ...prev.settings, enabledModules } }));
  }, []);

  const completeOnboarding = useCallback(() => {
    setState((prev) => ({
      ...prev,
      settings: { ...prev.settings, onboardingCompleted: true },
    }));
    setOnboardingOpen(false);
    showToast('Модули настроены', { tone: 'success' });
  }, [showToast]);

  const moveDashboardBlock = useCallback((id: DashboardBlockId, delta: -1 | 1) => {
    setState((prev) => {
      const blocks = [...prev.settings.dashboardBlocks];
      const idx = blocks.findIndex((b) => b.id === id);
      const nextIdx = idx + delta;
      if (idx < 0 || nextIdx < 0 || nextIdx >= blocks.length) return prev;
      [blocks[idx], blocks[nextIdx]] = [blocks[nextIdx], blocks[idx]];
      return { ...prev, settings: { ...prev.settings, dashboardBlocks: blocks } };
    });
  }, []);

  const toggleDashboardBlock = useCallback((id: DashboardBlockId) => {
    setState((prev) => ({
      ...prev,
      settings: {
        ...prev.settings,
        dashboardBlocks: prev.settings.dashboardBlocks.map((b) =>
          b.id === id ? { ...b, enabled: !b.enabled } : b
        ),
      },
    }));
  }, []);

  const toggleDashboardBlockDensity = useCallback((id: DashboardBlockId) => {
    setState((prev) => ({
      ...prev,
      settings: {
        ...prev.settings,
        dashboardBlocks: prev.settings.dashboardBlocks.map((b) =>
          b.id === id
            ? { ...b, density: b.density === 'expanded' ? 'compact' : 'expanded' }
            : b
        ),
      },
    }));
  }, []);

  const resetDashboardBlocks = useCallback(() => {
    setState((prev) => ({
      ...prev,
      settings: { ...prev.settings, dashboardBlocks: DEFAULT_DASHBOARD_BLOCKS },
    }));
    showToast('Порядок блоков сброшен');
  }, [showToast]);

  const exportJsonBackup = useCallback(() => {
    // Strip sensitive pinCode from exported backup file per TZ §9 ("Не хранить секреты в открытых экспортируемых файлах")
    const sanitized: MeAxisStoreState = {
      ...state,
      settings: { ...state.settings, pinCode: null },
    };
    return JSON.stringify(
      { version: '2.0', exportedAt: new Date().toISOString(), data: sanitized },
      null,
      2
    );
  }, [state]);

  const importJsonBackup = useCallback(
    (json: string): { ok: boolean; error?: string } => {
      try {
        const parsed = JSON.parse(json);
        const candidate = parsed?.data ?? parsed;
        if (!candidate || !Array.isArray(candidate.tasks) || !Array.isArray(candidate.accounts)) {
          return { ok: false, error: 'Неверная структура файла резервной копии' };
        }
        const defaults = createInitialState();
        setState({
          ...defaults,
          ...candidate,
          settings: { ...defaults.settings, ...(candidate.settings ?? {}) },
        });
        showToast('Резервная копия восстановлена', { tone: 'success' });
        return { ok: true };
      } catch {
        return { ok: false, error: 'Ошибка чтения JSON' };
      }
    },
    [showToast]
  );

  const importCsvTransactions = useCallback(
    (
      rows: Array<{
        date: string;
        title: string;
        category: string;
        amountMinor: number;
        type: TransactionType;
        accountId: string;
      }>
    ) => {
      if (rows.length === 0) return 0;
      setState((prev) => {
        let accounts = [...prev.accounts];
        const newTxs: Transaction[] = rows.map((r, i) => {
          accounts = accounts.map((a) => {
            if (a.id !== r.accountId) return a;
            const delta = r.type === 'income' ? r.amountMinor : -r.amountMinor;
            return { ...a, balanceMinor: a.balanceMinor + delta };
          });
          return {
            id: `tx-csv-${Date.now()}-${i}`,
            type: r.type,
            title: r.title,
            category: r.category,
            amountMinor: r.amountMinor,
            accountId: r.accountId,
            date: r.date,
            tags: ['csv'],
            spaceId: 'personal',
            createdAt: todayIsoDate(),
          };
        });
        return { ...prev, accounts, transactions: [...newTxs, ...prev.transactions] };
      });
      showToast(`Импортировано операций: ${rows.length}`, { tone: 'success' });
      return rows.length;
    },
    [showToast]
  );

  const resetAllDemoData = useCallback(() => {
    const fresh = createInitialState();
    setState(fresh);
    setSelectedTaskId(fresh.tasks[0]?.id ?? null);
    setSelectedAccountId(fresh.accounts[0]?.id ?? null);
    setTaskProjectFilter('all');
    setIsLocked(false);
    setRoute('today');
    showToast('Демоданные сброшены');
  }, [showToast]);

  const value: MeAxisContextValue = {
    state,
    route,
    navigate,
    selectedTaskId,
    setSelectedTaskId,
    taskProjectFilter,
    setTaskProjectFilter,
    selectedAccountId,
    setSelectedAccountId,
    createMenuOpen,
    setCreateMenuOpen,
    quickEntry,
    openQuickEntry,
    closeQuickEntry,
    taskModal,
    openTaskModal,
    closeTaskModal,
    onboardingOpen,
    setOnboardingOpen,
    isLocked,
    unlockWithPin,
    lockApp,
    toast,
    showToast,
    dismissToast,
    toggleTaskDone,
    saveTask,
    setTaskStatus,
    bulkCompleteTasks,
    archiveTask,
    softDeleteTask,
    restoreTask,
    purgeTask,
    toggleSubtask,
    addSubtask,
    payFinancialTask,
    applyTemplate,
    addTemplate,
    addProject,
    toggleProjectPin,
    mergeProjects,
    toggleShoppingItem,
    addShoppingItem,
    clearCompletedShopping,
    incrementHabit,
    decrementHabit,
    addHabit,
    updateHabitWeekdays,
    toggleArchiveHabit,
    addTransaction,
    editTransaction,
    deleteTransaction,
    refundTransaction,
    splitTransaction,
    addAccount,
    updateAccountName,
    reconcileAccount,
    updateBudgetLimit,
    addBudget,
    addCategory,
    addEnvelope,
    reallocateEnvelope,
    setEnvelopeReserved,
    addPlanItem,
    togglePlanItemDone,
    payRecurringPayment,
    skipRecurringPayment,
    addRecurringPayment,
    addDebtPayment,
    addDebt,
    addLoan,
    addSpendingRequest,
    resolveSpendingRequest,
    closeMonthSnapshot,
    contributeGoal,
    toggleGoalMilestone,
    addGoal,
    focusDisplaySeconds,
    startFocus,
    pauseFocus,
    finishFocus,
    setFocusMode,
    setFocusTask,
    toggleFocusDnd,
    addManualFocusSession,
    markNotificationRead,
    markAllNotificationsRead,
    snoozeNotification,
    setTheme,
    setDensity,
    togglePrivacyAmounts,
    setActiveSpace,
    setCurrentMember,
    toggleQuietHours,
    setPinCode,
    setEnabledModules,
    completeOnboarding,
    moveDashboardBlock,
    toggleDashboardBlock,
    toggleDashboardBlockDensity,
    resetDashboardBlocks,
    exportJsonBackup,
    importJsonBackup,
    importCsvTransactions,
    resetAllDemoData,
  };

  return <MeAxisContext.Provider value={value}>{children}</MeAxisContext.Provider>;
};

export function useMeAxis() {
  const ctx = useContext(MeAxisContext);
  if (!ctx) throw new Error('useMeAxis must be used inside MeAxisProvider');
  return ctx;
}
