import React from 'react';
import {
  ArrowLeft,
  BarChart3,
  Bell,
  Calendar as CalendarIcon,
  CheckCircle2,
  Eye,
  EyeOff,
  Home,
  ListTodo,
  Lock,
  Moon,
  Palette,
  Pause,
  Play,
  Plus,
  Search,
  Settings,
  Square,
  Sun,
  Target,
  Timer,
  Wallet,
  X,
} from 'lucide-react';
import { useMeAxis } from '../state/MeAxisContext';
import type { AppRoute, SpaceScope } from '../types/meaxis';

const ROUTE_TITLES: Record<AppRoute, string> = {
  today: 'Сегодня',
  tasks: 'Задачи',
  finance: 'Финансы',
  analytics: 'Аналитика',
  calendar: 'Календарь',
  focus: 'Фокус',
  goals: 'Цели',
  habits: 'Привычки',
  projects: 'Проекты и теги',
  lists: 'Списки покупок',
  templates: 'Шаблоны задач',
  trash: 'Архив и корзина',
  transactions: 'Операции',
  accounts: 'Счета',
  budgets: 'Бюджеты',
  payments: 'Регулярные платежи',
  debts: 'Долги',
  loans: 'Кредиты',
  plan: 'План месяца',
  forecast: 'Прогноз баланса',
  envelopes: 'Финансовые конверты',
  categories: 'Категории и правила',
  reports: 'Отчёты и закрытие месяца',
  requests: 'Запросы расходов',
  search: 'Поиск',
  notifications: 'Уведомления',
  settings: 'Настройки',
};

const PARENT_ROUTE: Partial<Record<AppRoute, AppRoute>> = {
  projects: 'tasks',
  lists: 'tasks',
  templates: 'tasks',
  trash: 'tasks',
  transactions: 'finance',
  accounts: 'finance',
  budgets: 'finance',
  payments: 'finance',
  debts: 'finance',
  loans: 'finance',
  plan: 'finance',
  forecast: 'finance',
  envelopes: 'finance',
  categories: 'finance',
  reports: 'finance',
  requests: 'finance',
};

const SPACE_LABELS: Record<SpaceScope, string> = {
  all: 'Все пространства',
  personal: 'Личное',
  family: 'Семья',
  work: 'Работа',
};

function formatClock(totalSeconds: number): string {
  const m = Math.floor(totalSeconds / 60);
  const s = totalSeconds % 60;
  return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

export const AppShell: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const {
    state,
    route,
    navigate,
    setCreateMenuOpen,
    toast,
    dismissToast,
    focusDisplaySeconds,
    startFocus,
    pauseFocus,
    finishFocus,
    togglePrivacyAmounts,
    setTheme,
    setActiveSpace,
    lockApp,
  } = useMeAxis();

  const unreadCount = state.notifications.filter((n) => !n.read).length;
  const isDark =
    state.settings.theme === 'dark' ||
    (state.settings.theme === 'system' &&
      typeof window !== 'undefined' &&
      window.matchMedia('(prefers-color-scheme: dark)').matches);

  const cycleTheme = () => {
    if (state.settings.theme === 'brand') setTheme('light');
    else if (state.settings.theme === 'light' || (!isDark && state.settings.theme === 'system'))
      setTheme('dark');
    else setTheme('brand');
  };

  const parentRoute = PARENT_ROUTE[route];
  const activeFocusTask = state.tasks.find((t) => t.id === state.activeFocus.taskId);
  const showMiniPlayer = state.activeFocus.status !== 'idle' && route !== 'focus';
  const modules = state.settings.enabledModules;

  const primaryNav: Array<{ id: AppRoute; label: string; icon: React.ReactNode; visible: boolean }> = [
    { id: 'today', label: 'Сегодня', icon: <Home className="w-5 h-5" />, visible: true },
    { id: 'tasks', label: 'Задачи', icon: <ListTodo className="w-5 h-5" />, visible: modules.tasks },
    { id: 'finance', label: 'Финансы', icon: <Wallet className="w-5 h-5" />, visible: modules.finance },
    { id: 'analytics', label: 'Аналитика', icon: <BarChart3 className="w-5 h-5" />, visible: true },
  ];

  const secondaryNav: Array<{ id: AppRoute; label: string; icon: React.ReactNode; visible: boolean }> = [
    { id: 'calendar', label: 'Календарь', icon: <CalendarIcon className="w-5 h-5" />, visible: true },
    { id: 'focus', label: 'Фокус', icon: <Timer className="w-5 h-5" />, visible: modules.focus },
    { id: 'goals', label: 'Цели', icon: <Target className="w-5 h-5" />, visible: true },
    { id: 'habits', label: 'Привычки', icon: <CheckCircle2 className="w-5 h-5" />, visible: modules.habits },
  ];

  return (
    <div className="min-h-dvh flex bg-[var(--bg)] text-[var(--ink)]">
      {/* Desktop Sidebar (>= 768px) */}
      <aside className="hidden md:flex md:w-[252px] shrink-0 flex-col border-r border-[var(--line)] bg-[var(--surface)] sticky top-0 h-dvh">
        <div className="px-4 pt-5 pb-4 flex items-center justify-between gap-2">
          <button
            onClick={() => navigate('today')}
            className="flex items-center gap-2.5 text-[21px] font-extrabold tracking-tight text-left whitespace-nowrap shrink-0 focus-visible:outline-2 focus-visible:outline-[var(--accent)] rounded-lg"
          >
            <img
              src="/meaxis-icon.png"
              alt="MeAxes"
              className="w-8 h-8 rounded-lg object-cover shrink-0"
            />
            <span>MeAxes</span>
          </button>
          <div className="flex items-center gap-0.5">
            {state.settings.pinCode && (
              <button
                onClick={lockApp}
                aria-label="Заблокировать экран"
                title="Заблокировать"
                className="w-9 h-9 flex items-center justify-center rounded-xl text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)] transition-colors"
              >
                <Lock className="w-4 h-4" />
              </button>
            )}
            <button
              onClick={togglePrivacyAmounts}
              aria-label={state.settings.privacyHideAmounts ? 'Показать суммы' : 'Скрыть суммы'}
              title={state.settings.privacyHideAmounts ? 'Показать суммы' : 'Скрыть суммы'}
              className="w-9 h-9 flex items-center justify-center rounded-xl text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)] transition-colors"
            >
              {state.settings.privacyHideAmounts ? (
                <EyeOff className="w-[18px] h-[18px]" />
              ) : (
                <Eye className="w-[18px] h-[18px]" />
              )}
            </button>
            <button
              onClick={cycleTheme}
              aria-label="Переключить тему оформления"
              title={
                state.settings.theme === 'brand'
                  ? 'Тема MeAxes → Светлая'
                  : isDark
                  ? 'Тёмная → Тема MeAxes'
                  : 'Светлая → Тёмная'
              }
              className="w-9 h-9 flex items-center justify-center rounded-xl text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)] transition-colors"
            >
              {state.settings.theme === 'brand' ? (
                <Palette className="w-[18px] h-[18px] text-[var(--accent)]" />
              ) : isDark ? (
                <Sun className="w-[18px] h-[18px]" />
              ) : (
                <Moon className="w-[18px] h-[18px]" />
              )}
            </button>
          </div>
        </div>

        {/* Space Switcher */}
        <div className="px-4 pb-3">
          <label className="sr-only" htmlFor="desktop-space-select">
            Пространство
          </label>
          <select
            id="desktop-space-select"
            value={state.settings.activeSpace}
            onChange={(e) => setActiveSpace(e.target.value as SpaceScope)}
            className="w-full h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-medium text-[var(--ink)]"
          >
            {(Object.keys(SPACE_LABELS) as SpaceScope[]).map((sp) => (
              <option key={sp} value={sp}>
                {SPACE_LABELS[sp]}
              </option>
            ))}
          </select>
        </div>

        {/* Global Create Button */}
        <div className="px-4 pb-4">
          <button
            onClick={() => setCreateMenuOpen(true)}
            className="w-full h-11 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] font-semibold text-sm flex items-center justify-center gap-2 hover:opacity-95 transition-opacity whitespace-nowrap shrink-0"
          >
            <Plus className="w-4 h-4" />
            Создать
          </button>
        </div>

        {/* Navigation Links */}
        <nav className="flex-1 overflow-y-auto px-3 space-y-5" aria-label="Боковая навигация">
          <div className="space-y-1">
            {primaryNav
              .filter((item) => item.visible)
              .map((item) => {
                const active = route === item.id || parentRoute === item.id;
                return (
                  <button
                    key={item.id}
                    onClick={() => navigate(item.id)}
                    aria-current={active ? 'page' : undefined}
                    className={`w-full h-11 px-3 rounded-xl flex items-center gap-3 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
                      active
                        ? 'bg-[var(--tint)] text-[var(--accent)] font-semibold'
                        : 'text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)]'
                    }`}
                  >
                    {item.icon}
                    <span>{item.label}</span>
                  </button>
                );
              })}
          </div>

          <div className="pt-3 border-t border-[var(--line)] space-y-1">
            <div className="px-3 pb-1 text-xs font-medium text-[var(--muted)]">Инструменты</div>
            {secondaryNav
              .filter((item) => item.visible)
              .map((item) => {
                const active = route === item.id;
                return (
                  <button
                    key={item.id}
                    onClick={() => navigate(item.id)}
                    aria-current={active ? 'page' : undefined}
                    className={`w-full h-10 px-3 rounded-xl flex items-center gap-3 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
                      active
                        ? 'bg-[var(--tint)] text-[var(--accent)] font-semibold'
                        : 'text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)]'
                    }`}
                  >
                    {item.icon}
                    <span>{item.label}</span>
                  </button>
                );
              })}
          </div>
        </nav>

        {/* Desktop Focus Mini-Player */}
        {showMiniPlayer && (
          <div className="mx-3 mb-2 p-3 rounded-xl bg-[var(--tint)] border border-[var(--line)]">
            <div className="flex items-center justify-between gap-2">
              <button onClick={() => navigate('focus')} className="text-left min-w-0 flex-1">
                <div className="text-xs font-medium text-[var(--accent)] truncate">
                  {activeFocusTask?.title ?? 'Свободный фокус'}
                </div>
                <div className="font-mono-num text-lg font-bold text-[var(--ink)]">
                  {formatClock(focusDisplaySeconds)}
                </div>
              </button>
              <div className="flex items-center gap-1 shrink-0">
                <button
                  onClick={state.activeFocus.status === 'running' ? pauseFocus : startFocus}
                  aria-label={state.activeFocus.status === 'running' ? 'Пауза' : 'Продолжить'}
                  className="w-9 h-9 rounded-lg bg-[var(--surface)] text-[var(--ink)] flex items-center justify-center"
                >
                  {state.activeFocus.status === 'running' ? (
                    <Pause className="w-4 h-4" />
                  ) : (
                    <Play className="w-4 h-4" />
                  )}
                </button>
                <button
                  onClick={() => finishFocus(true)}
                  aria-label="Завершить фокус"
                  className="w-9 h-9 rounded-lg bg-[var(--surface)] text-[var(--ink)] flex items-center justify-center"
                >
                  <Square className="w-4 h-4" />
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Bottom System Actions */}
        <div className="p-3 border-t border-[var(--line)] space-y-1">
          <button
            onClick={() => navigate('search')}
            className={`w-full h-10 px-3 rounded-xl flex items-center gap-3 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
              route === 'search'
                ? 'bg-[var(--tint)] text-[var(--accent)] font-semibold'
                : 'text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)]'
            }`}
          >
            <Search className="w-4 h-4" />
            <span>Поиск</span>
          </button>
          <button
            onClick={() => navigate('notifications')}
            className={`w-full h-10 px-3 rounded-xl flex items-center justify-between text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
              route === 'notifications'
                ? 'bg-[var(--tint)] text-[var(--accent)] font-semibold'
                : 'text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)]'
            }`}
          >
            <span className="flex items-center gap-3">
              <Bell className="w-4 h-4" />
              <span>Уведомления</span>
            </span>
            {unreadCount > 0 && (
              <span className="font-mono-num text-xs font-semibold text-[var(--accent)]">
                {unreadCount}
              </span>
            )}
          </button>
          <button
            onClick={() => navigate('settings')}
            className={`w-full h-10 px-3 rounded-xl flex items-center gap-3 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
              route === 'settings'
                ? 'bg-[var(--tint)] text-[var(--accent)] font-semibold'
                : 'text-[var(--muted)] hover:bg-[var(--raised)] hover:text-[var(--ink)]'
            }`}
          >
            <Settings className="w-4 h-4" />
            <span>Настройки</span>
          </button>
        </div>
      </aside>

      {/* Main Column */}
      <div className="flex-1 min-w-0 flex flex-col min-h-dvh">
        {/* Top Header */}
        <header className="sticky top-0 z-20 bg-[var(--bg)]/90 backdrop-blur-md border-b border-[var(--line)]">
          <div className="max-w-[1160px] mx-auto px-4 md:px-8 h-14 md:h-16 flex items-center justify-between gap-4">
            <div className="flex items-center gap-2.5 min-w-0">
              {parentRoute && (
                <button
                  onClick={() => navigate(parentRoute)}
                  aria-label="Назад"
                  className="w-11 h-11 -ml-2 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--ink)] shrink-0"
                >
                  <ArrowLeft className="w-5 h-5" />
                </button>
              )}
              {route === 'today' ? (
                <h1 className="text-lg md:text-2xl font-bold tracking-tight truncate flex items-center gap-2">
                  <span className="md:hidden inline-flex items-center gap-2">
                    <img
                      src="/meaxis-icon.png"
                      alt="MeAxes"
                      className="w-7 h-7 rounded-lg object-cover shrink-0"
                    />
                    <span>MeAxes</span>
                  </span>
                  <span className="hidden md:inline">Сегодня</span>
                </h1>
              ) : (
                <h1 className="text-lg md:text-2xl font-bold tracking-tight truncate">
                  {ROUTE_TITLES[route]}
                </h1>
              )}
            </div>

            <div className="flex items-center gap-1 shrink-0">
              {state.settings.pinCode && (
                <button
                  onClick={lockApp}
                  aria-label="Заблокировать"
                  className="md:hidden w-11 h-11 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--muted)]"
                >
                  <Lock className="w-5 h-5" />
                </button>
              )}
              <button
                onClick={togglePrivacyAmounts}
                aria-label={state.settings.privacyHideAmounts ? 'Показать суммы' : 'Скрыть суммы'}
                className="md:hidden w-11 h-11 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--muted)]"
              >
                {state.settings.privacyHideAmounts ? (
                  <EyeOff className="w-5 h-5" />
                ) : (
                  <Eye className="w-5 h-5" />
                )}
              </button>
              <button
                onClick={() => navigate('search')}
                aria-label="Поиск"
                className="w-11 h-11 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--muted)]"
              >
                <Search className="w-5 h-5" />
              </button>
              <button
                onClick={() => navigate('notifications')}
                aria-label="Уведомления"
                className="relative w-11 h-11 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--muted)]"
              >
                <Bell className="w-5 h-5" />
                {unreadCount > 0 && (
                  <span className="absolute top-2 right-2 min-w-[16px] h-4 px-1 rounded-full bg-[var(--accent)] text-[var(--onaccent)] text-[10px] font-bold flex items-center justify-center">
                    {unreadCount}
                  </span>
                )}
              </button>
              <button
                onClick={() => navigate('settings')}
                aria-label="Настройки"
                className="md:hidden w-11 h-11 flex items-center justify-center rounded-xl hover:bg-[var(--raised)] text-[var(--muted)]"
              >
                <Settings className="w-5 h-5" />
              </button>
            </div>
          </div>
        </header>

        {/* Scrollable Content */}
        <main className="flex-1 w-full max-w-[1160px] mx-auto px-4 md:px-8 py-5 pb-28 md:pb-10">
          {children}
        </main>
      </div>

      {/* Mobile Focus Mini-Player */}
      {showMiniPlayer && (
        <div className="md:hidden fixed bottom-[72px] left-3 right-3 z-30 rounded-2xl bg-[var(--ink)] text-[var(--bg)] px-3.5 py-2.5 flex items-center justify-between gap-3 shadow-lg">
          <button onClick={() => navigate('focus')} className="text-left min-w-0 flex-1">
            <div className="text-xs opacity-75 truncate">
              {activeFocusTask?.title ?? 'Свободный фокус'}
            </div>
            <div className="font-mono-num text-base font-bold">
              {formatClock(focusDisplaySeconds)}
            </div>
          </button>
          <div className="flex items-center gap-1 shrink-0">
            <button
              onClick={state.activeFocus.status === 'running' ? pauseFocus : startFocus}
              aria-label={state.activeFocus.status === 'running' ? 'Пауза' : 'Продолжить'}
              className="w-10 h-10 rounded-xl bg-white/15 flex items-center justify-center"
            >
              {state.activeFocus.status === 'running' ? (
                <Pause className="w-4 h-4" />
              ) : (
                <Play className="w-4 h-4" />
              )}
            </button>
            <button
              onClick={() => finishFocus(true)}
              aria-label="Завершить фокус"
              className="w-10 h-10 rounded-xl bg-white/15 flex items-center justify-center"
            >
              <Square className="w-4 h-4" />
            </button>
          </div>
        </div>
      )}

      {/* Mobile Bottom Navigation (< 768px) */}
      <nav
        aria-label="Основная навигация"
        className="md:hidden fixed bottom-0 left-0 right-0 z-30 bg-[var(--surface)]/95 backdrop-blur-md border-t border-[var(--line)] grid grid-cols-5 h-16 px-1"
      >
        <button
          onClick={() => navigate('today')}
          aria-current={route === 'today' ? 'page' : undefined}
          className={`flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium whitespace-nowrap ${
            route === 'today' ? 'text-[var(--accent)] font-semibold' : 'text-[var(--muted)]'
          }`}
        >
          <Home className="w-5 h-5" />
          <span>Сегодня</span>
        </button>
        <button
          onClick={() => navigate('tasks')}
          aria-current={route === 'tasks' ? 'page' : undefined}
          className={`flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium whitespace-nowrap ${
            route === 'tasks' || parentRoute === 'tasks'
              ? 'text-[var(--accent)] font-semibold'
              : 'text-[var(--muted)]'
          }`}
        >
          <ListTodo className="w-5 h-5" />
          <span>Задачи</span>
        </button>
        <div className="flex items-center justify-center">
          <button
            onClick={() => setCreateMenuOpen(true)}
            aria-label="Создать"
            className="w-12 h-11 rounded-2xl bg-[var(--accent)] text-[var(--onaccent)] flex items-center justify-center shadow-sm active:scale-95 transition-transform"
          >
            <Plus className="w-6 h-6" />
          </button>
        </div>
        <button
          onClick={() => navigate('finance')}
          aria-current={route === 'finance' ? 'page' : undefined}
          className={`flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium whitespace-nowrap ${
            route === 'finance' || parentRoute === 'finance'
              ? 'text-[var(--accent)] font-semibold'
              : 'text-[var(--muted)]'
          }`}
        >
          <Wallet className="w-5 h-5" />
          <span>Финансы</span>
        </button>
        <button
          onClick={() => navigate('analytics')}
          aria-current={route === 'analytics' ? 'page' : undefined}
          className={`flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium whitespace-nowrap ${
            route === 'analytics' ? 'text-[var(--accent)] font-semibold' : 'text-[var(--muted)]'
          }`}
        >
          <BarChart3 className="w-5 h-5" />
          <span>Аналитика</span>
        </button>
      </nav>

      {/* Undo / Feedback Toast */}
      {toast && (
        <div
          role="status"
          aria-live="polite"
          className="fixed bottom-20 md:bottom-6 right-4 left-4 md:left-auto md:w-[380px] z-50 rounded-2xl bg-[var(--toast-bg)] text-white px-4 py-3 flex items-center justify-between gap-3 shadow-xl border border-white/10"
        >
          <span className="text-sm font-medium">{toast.message}</span>
          <div className="flex items-center gap-2 shrink-0">
            {toast.undo && (
              <button
                onClick={() => {
                  toast.undo?.();
                  dismissToast();
                }}
                className="px-2.5 py-1.5 rounded-lg bg-white/15 hover:bg-white/25 text-xs font-semibold text-[var(--toast-action)] whitespace-nowrap"
              >
                Отменить
              </button>
            )}
            <button
              onClick={dismissToast}
              aria-label="Закрыть уведомление"
              className="w-8 h-8 rounded-lg hover:bg-white/10 flex items-center justify-center"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        </div>
      )}
    </div>
  );
};
