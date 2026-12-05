import React, { useMemo, useRef, useState } from 'react';
import {
  Bell,
  BellOff,
  Check,
  CheckCheck,
  Clock,
  CreditCard,
  Download,
  FileSpreadsheet,
  Folder,
  Info,
  Layers,
  ListTodo,
  Lock,
  Moon,
  RotateCcw,
  Search,
  Shield,
  Sun,
  Target,
  Unlock,
  Upload,
  Users,
  Wallet,
  X,
} from 'lucide-react';
import { formatDateRu, formatMoney, parseAmountInputToMinor, todayIsoDate } from '../core/money';
import { useMeAxis } from '../state/MeAxisContext';
import type { DensityMode, SpaceScope, ThemeMode, TransactionType } from '../types/meaxis';

export const SearchView: React.FC = () => {
  const {
    state,
    navigate,
    setSelectedTaskId,
    setSelectedAccountId,
    setTaskProjectFilter,
  } = useMeAxis();
  const [query, setQuery] = useState('');
  const hidden = state.settings.privacyHideAmounts;
  const q = query.trim().toLowerCase();

  const matches = useMemo(() => {
    if (!q) return null;
    const tasks = state.tasks.filter(
      (t) =>
        !t.archived &&
        !t.deletedAt &&
        (t.title.toLowerCase().includes(q) ||
          t.tags.some((tag) => tag.toLowerCase().includes(q)))
    );
    const transactions = state.transactions.filter(
      (tx) =>
        tx.title.toLowerCase().includes(q) || tx.category.toLowerCase().includes(q)
    );
    const accounts = state.accounts.filter(
      (a) => !a.isArchived && a.name.toLowerCase().includes(q)
    );
    const goals = state.goals.filter((g) => g.title.toLowerCase().includes(q));
    const projects = state.projects.filter(
      (p) => !p.archived && p.name.toLowerCase().includes(q)
    );

    return { tasks, transactions, accounts, goals, projects };
  }, [q, state.tasks, state.transactions, state.accounts, state.goals, state.projects]);

  return (
    <div className="space-y-4">
      <div className="relative">
        <Search className="w-5 h-5 text-[var(--muted)] absolute left-3.5 top-1/2 -translate-y-1/2" />
        <input
          type="text"
          autoFocus
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder="Задачи, операции, счета, проекты, цели…"
          className="w-full h-12 pl-11 pr-4 rounded-2xl border border-[var(--line)] bg-[var(--surface)] text-sm focus:outline-2 focus:outline-[var(--accent)]"
        />
      </div>

      {!matches ? (
        <div className="py-12 text-center text-sm text-[var(--muted)]">
          Введите запрос для поиска по локальным данным (удалённые и архивные записи скрыты)
        </div>
      ) : matches.tasks.length +
          matches.transactions.length +
          matches.accounts.length +
          matches.goals.length +
          matches.projects.length ===
        0 ? (
        <div className="py-12 text-center text-sm text-[var(--muted)]">
          По запросу «{query}» ничего не найдено
        </div>
      ) : (
        <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
          {matches.tasks.map((t) => (
            <button
              key={t.id}
              onClick={() => {
                setSelectedTaskId(t.id);
                navigate('tasks', { taskId: t.id });
              }}
              className="w-full px-4 py-3 flex items-center gap-3 text-left hover:bg-[var(--raised)]"
            >
              <ListTodo className="w-4 h-4 text-[var(--accent)] shrink-0" />
              <div className="min-w-0 flex-1">
                <div className="text-sm font-semibold truncate">{t.title}</div>
                <div className="text-xs text-[var(--muted)]">Задача</div>
              </div>
            </button>
          ))}

          {matches.transactions.map((tx) => (
            <button
              key={tx.id}
              onClick={() => navigate('transactions')}
              className="w-full px-4 py-3 flex items-center justify-between gap-3 text-left hover:bg-[var(--raised)]"
            >
              <div className="flex items-center gap-3 min-w-0">
                <Wallet className="w-4 h-4 text-[var(--accent)] shrink-0" />
                <div className="min-w-0">
                  <div className="text-sm font-semibold truncate">{tx.title}</div>
                  <div className="text-xs text-[var(--muted)]">
                    {tx.category} · {formatDateRu(tx.date)}
                  </div>
                </div>
              </div>
              <span className="font-mono-num text-sm font-bold shrink-0">
                {formatMoney(tx.amountMinor, 'RUB', hidden)}
              </span>
            </button>
          ))}

          {matches.accounts.map((acc) => (
            <button
              key={acc.id}
              onClick={() => {
                setSelectedAccountId(acc.id);
                navigate('accounts');
              }}
              className="w-full px-4 py-3 flex items-center justify-between gap-3 text-left hover:bg-[var(--raised)]"
            >
              <div className="flex items-center gap-3 min-w-0">
                <CreditCard className="w-4 h-4 text-[var(--accent)] shrink-0" />
                <div className="min-w-0">
                  <div className="text-sm font-semibold truncate">{acc.name}</div>
                  <div className="text-xs text-[var(--muted)]">Счёт</div>
                </div>
              </div>
              <span className="font-mono-num text-sm font-bold shrink-0">
                {formatMoney(acc.balanceMinor, acc.currency, hidden)}
              </span>
            </button>
          ))}

          {matches.goals.map((g) => (
            <button
              key={g.id}
              onClick={() => navigate('goals')}
              className="w-full px-4 py-3 flex items-center gap-3 text-left hover:bg-[var(--raised)]"
            >
              <Target className="w-4 h-4 text-[var(--accent)] shrink-0" />
              <div className="min-w-0">
                <div className="text-sm font-semibold truncate">{g.title}</div>
                <div className="text-xs text-[var(--muted)]">Цель</div>
              </div>
            </button>
          ))}

          {matches.projects.map((p) => (
            <button
              key={p.id}
              onClick={() => {
                setTaskProjectFilter(p.id);
                navigate('tasks', { projectFilter: p.id });
              }}
              className="w-full px-4 py-3 flex items-center gap-3 text-left hover:bg-[var(--raised)]"
            >
              <Folder className="w-4 h-4 text-[var(--accent)] shrink-0" />
              <div className="min-w-0">
                <div className="text-sm font-semibold truncate">{p.name}</div>
                <div className="text-xs text-[var(--muted)]">Проект</div>
              </div>
            </button>
          ))}
        </div>
      )}
    </div>
  );
};

export const NotificationsView: React.FC = () => {
  const {
    state,
    markNotificationRead,
    markAllNotificationsRead,
    snoozeNotification,
    toggleQuietHours,
    navigate,
  } = useMeAxis();
  const [filter, setFilter] = useState<'all' | 'unread' | 'snoozed'>('all');
  const today = todayIsoDate();

  const list = state.notifications.filter((n) => {
    const isSnoozed = Boolean(n.snoozedUntil && n.snoozedUntil > today);
    if (filter === 'snoozed') return isSnoozed;
    if (isSnoozed) return false;
    if (filter === 'unread') return !n.read;
    return true;
  });

  return (
    <div className="space-y-4">
      <div className="rounded-2xl p-3.5 bg-[var(--surface)] border border-[var(--line)] flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-2.5 text-xs">
          <BellOff className="w-4 h-4 text-[var(--accent)]" />
          <span className="font-semibold">
            Тихие часы (22:00–08:00):{' '}
            {state.settings.quietHoursEnabled ? 'включены' : 'выключены'}
          </span>
        </div>
        <button
          onClick={toggleQuietHours}
          className={`h-9 px-3 rounded-xl text-xs font-semibold ${
            state.settings.quietHoursEnabled
              ? 'bg-[var(--tint)] text-[var(--accent)]'
              : 'bg-[var(--raised)] text-[var(--muted)]'
          }`}
        >
          {state.settings.quietHoursEnabled ? 'Выключить' : 'Включить'}
        </button>
      </div>

      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center p-1 rounded-xl bg-[var(--raised)]">
          {(
            [
              ['all', 'Все'],
              ['unread', 'Непрочитанные'],
              ['snoozed', 'Отложенные'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              onClick={() => setFilter(id)}
              className={`h-9 px-3 rounded-lg text-xs font-semibold ${
                filter === id
                  ? 'bg-[var(--surface)] text-[var(--accent)] shadow-xs'
                  : 'text-[var(--muted)]'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        <button
          onClick={markAllNotificationsRead}
          className="h-9 px-3 rounded-xl border border-[var(--line)] text-xs font-semibold flex items-center gap-1.5"
        >
          <CheckCheck className="w-4 h-4" />
          <span>Прочитать все</span>
        </button>
      </div>

      <div className="rounded-2xl bg-[var(--surface)] border border-[var(--line)] divide-y divide-[var(--line)]">
        {list.length === 0 ? (
          <div className="py-12 text-center text-sm text-[var(--muted)]">
            Уведомлений в этом разделе нет
          </div>
        ) : (
          list.map((n) => (
            <div key={n.id} className="p-4 flex items-center justify-between gap-3">
              <button
                onClick={() => {
                  markNotificationRead(n.id, true);
                  navigate(n.route, n.entityId ? { taskId: n.entityId } : undefined);
                }}
                className="flex items-center gap-3 min-w-0 flex-1 text-left"
              >
                <span
                  className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                    n.read
                      ? 'bg-[var(--raised)] text-[var(--muted)]'
                      : 'bg-[var(--tint)] text-[var(--accent)]'
                  }`}
                >
                  <Bell className="w-4 h-4" />
                </span>
                <div className="min-w-0">
                  <div className={`text-sm font-semibold ${n.read ? 'text-[var(--muted)]' : ''}`}>
                    {n.title}
                  </div>
                  <div className="text-xs text-[var(--muted)] truncate">
                    {n.subtitle}
                    {n.snoozedUntil && n.snoozedUntil > today
                      ? ` · отложено до ${formatDateRu(n.snoozedUntil)}`
                      : ''}
                  </div>
                </div>
              </button>
              <div className="flex items-center gap-1.5 shrink-0">
                <button
                  onClick={() => snoozeNotification(n.id, 1)}
                  title="Отложить на 1 день"
                  aria-label="Отложить на 1 день"
                  className="h-9 px-2.5 rounded-lg border border-[var(--line)] text-xs font-medium text-[var(--muted)] hover:bg-[var(--raised)] flex items-center gap-1"
                >
                  <Clock className="w-3.5 h-3.5" />
                  <span className="hidden sm:inline">+1 д</span>
                </button>
                <button
                  onClick={() => markNotificationRead(n.id, !n.read)}
                  aria-label={n.read ? 'Отметить непрочитанным' : 'Отметить прочитанным'}
                  className="w-9 h-9 rounded-lg border border-[var(--line)] flex items-center justify-center shrink-0"
                >
                  <Check className={`w-4 h-4 ${n.read ? 'text-[var(--green)]' : 'text-[var(--muted)]'}`} />
                </button>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};

export const SettingsView: React.FC = () => {
  const {
    state,
    setTheme,
    setDensity,
    togglePrivacyAmounts,
    setActiveSpace,
    setCurrentMember,
    setPinCode,
    lockApp,
    setOnboardingOpen,
    exportJsonBackup,
    importJsonBackup,
    importCsvTransactions,
    resetAllDemoData,
    showToast,
  } = useMeAxis();

  const jsonInputRef = useRef<HTMLInputElement | null>(null);
  const csvInputRef = useRef<HTMLInputElement | null>(null);
  const [csvPreview, setCsvPreview] = useState<
    Array<{
      date: string;
      title: string;
      category: string;
      amountMinor: number;
      type: TransactionType;
    }>
  >([]);
  const [csvTargetAccount, setCsvTargetAccount] = useState(
    state.accounts[0]?.id ?? ''
  );
  const [confirmReset, setConfirmReset] = useState(false);
  const [newPin, setNewPin] = useState('');
  const [legalDoc, setLegalDoc] = useState<'privacy' | 'terms' | 'licenses' | null>(null);

  const handleDownloadBackup = () => {
    const json = exportJsonBackup();
    const blob = new Blob([json], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `meaxes-backup-${todayIsoDate()}.json`;
    a.click();
    URL.revokeObjectURL(url);
    showToast('Резервная копия JSON сохранена', { tone: 'success' });
  };

  const handleRestoreBackup = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      const res = importJsonBackup(String(reader.result ?? ''));
      if (!res.ok) showToast(res.error ?? 'Ошибка восстановления', { tone: 'error' });
    };
    reader.readAsText(file);
    e.target.value = '';
  };

  const handleExportCsv = () => {
    const header = 'date,type,category,title,amount_rub\n';
    const rows = state.transactions
      .map(
        (tx) =>
          `${tx.date},${tx.type},"${tx.category.replace(/"/g, '""')}","${tx.title.replace(
            /"/g,
            '""'
          )}",${(tx.amountMinor / 100).toFixed(2)}`
      )
      .join('\n');
    const blob = new Blob([header + rows], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `meaxes-transactions-${todayIsoDate()}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    showToast('CSV операций выгружен', { tone: 'success' });
  };

  const handleParseCsv = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      const text = String(reader.result ?? '');
      const lines = text.split(/\r?\n/).filter((l) => l.trim());
      const parsed: typeof csvPreview = [];
      for (const line of lines.slice(1)) {
        const cols = line.split(',').map((c) => c.replace(/^"|"$/g, '').trim());
        if (cols.length < 4) continue;
        const [dateRaw, typeRaw, category, title, amountRaw] = cols;
        const minor = parseAmountInputToMinor(amountRaw ?? cols[3]);
        if (!minor) continue;
        const type: TransactionType =
          typeRaw === 'income' ? 'income' : 'expense';
        parsed.push({
          date: /^\d{4}-\d{2}-\d{2}$/.test(dateRaw) ? dateRaw : todayIsoDate(),
          type,
          category: category || 'Другое',
          title: title || category || 'Операция CSV',
          amountMinor: minor,
        });
      }
      if (parsed.length === 0) {
        showToast('Не удалось распознать строки CSV', { tone: 'error' });
      } else {
        setCsvPreview(parsed);
      }
    };
    reader.readAsText(file);
    e.target.value = '';
  };

  const handleSavePin = (e: React.FormEvent) => {
    e.preventDefault();
    if (!/^\d{4}$/.test(newPin)) {
      showToast('Введите 4 цифры для PIN-кода', { tone: 'error' });
      return;
    }
    setPinCode(newPin);
    setNewPin('');
  };

  const enabledList = [
    state.settings.enabledModules.tasks && 'Задачи',
    state.settings.enabledModules.focus && 'Фокус',
    state.settings.enabledModules.finance && 'Финансы',
    state.settings.enabledModules.habits && 'Привычки',
  ].filter(Boolean);

  return (
    <div className="space-y-4">
      {/* Appearance */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4">
        <h2 className="text-base font-bold">Внешний вид и приватность</h2>

        <div className="space-y-1.5">
          <div className="text-xs text-[var(--muted)]">Тема оформления</div>
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
            {(
              [
                [
                  'brand',
                  'MeAxes',
                  <img
                    src="/meaxis-icon.png"
                    alt=""
                    className="w-4 h-4 rounded-sm object-cover shrink-0"
                  />,
                ],
                ['light', 'Светлая', <Sun className="w-4 h-4" />],
                ['dark', 'Тёмная', <Moon className="w-4 h-4" />],
                ['system', 'Системная', null],
              ] as const
            ).map(([val, label, icon]) => (
              <button
                key={val}
                onClick={() => setTheme(val as ThemeMode)}
                className={`h-11 px-2 rounded-xl border text-xs font-semibold flex items-center justify-center gap-1.5 whitespace-nowrap ${
                  state.settings.theme === val
                    ? 'bg-[var(--tint)] border-[var(--accent)] text-[var(--accent)]'
                    : 'bg-[var(--bg)] border-[var(--line)]'
                }`}
              >
                {icon}
                <span>{label}</span>
              </button>
            ))}
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <div>
            <label htmlFor="settings-density" className="block text-xs text-[var(--muted)] mb-1">
              Плотность интерфейса
            </label>
            <select
              id="settings-density"
              value={state.settings.density}
              onChange={(e) => setDensity(e.target.value as DensityMode)}
              className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            >
              <option value="balanced">Сбалансированная</option>
              <option value="compact">Компактная</option>
              <option value="spacious">Просторная</option>
            </select>
          </div>
          <div>
            <label htmlFor="settings-space" className="block text-xs text-[var(--muted)] mb-1">
              Активное пространство
            </label>
            <select
              id="settings-space"
              value={state.settings.activeSpace}
              onChange={(e) => setActiveSpace(e.target.value as SpaceScope)}
              className="w-full h-11 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm"
            >
              <option value="all">Все пространства</option>
              <option value="personal">Личное</option>
              <option value="family">Семья</option>
              <option value="work">Работа</option>
            </select>
          </div>
        </div>

        <div className="flex items-center justify-between pt-2 border-t border-[var(--line)]">
          <div>
            <div className="text-sm font-semibold">Скрывать суммы на экранах</div>
            <div className="text-xs text-[var(--muted)]">
              Маскирует денежные значения на всех карточках и в графиках
            </div>
          </div>
          <button
            onClick={togglePrivacyAmounts}
            className={`h-10 px-4 rounded-xl text-xs font-semibold ${
              state.settings.privacyHideAmounts
                ? 'bg-[var(--accent)] text-[var(--onaccent)]'
                : 'bg-[var(--raised)] text-[var(--ink)]'
            }`}
          >
            {state.settings.privacyHideAmounts ? 'Включено' : 'Выключено'}
          </button>
        </div>
      </section>

      {/* Modules & Onboarding */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] flex items-center justify-between gap-3">
        <div>
          <h2 className="text-base font-bold flex items-center gap-2">
            <Layers className="w-4 h-4 text-[var(--accent)]" />
            Активные модули
          </h2>
          <p className="text-xs text-[var(--muted)] mt-1">
            Подключены: {enabledList.join(' · ') || 'Базовые'}
          </p>
        </div>
        <button
          onClick={() => setOnboardingOpen(true)}
          className="h-10 px-4 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold whitespace-nowrap"
        >
          Настроить модули
        </button>
      </section>

      {/* Security / PIN */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold flex items-center gap-2">
          <Shield className="w-4 h-4 text-[var(--accent)]" />
          Безопасность и блокировка
        </h2>
        {state.settings.pinCode ? (
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="text-xs text-[var(--muted)]">
              PIN-код установлен. Файлы резервного экспорта очищаются от PIN автоматически.
            </div>
            <div className="flex items-center gap-2">
              <button
                onClick={lockApp}
                className="h-10 px-3.5 rounded-xl bg-[var(--tint)] text-[var(--accent)] text-xs font-semibold flex items-center gap-1.5"
              >
                <Lock className="w-3.5 h-3.5" />
                <span>Заблокировать</span>
              </button>
              <button
                onClick={() => setPinCode(null)}
                className="h-10 px-3.5 rounded-xl border border-[var(--line)] text-xs font-semibold text-[var(--red)] flex items-center gap-1.5"
              >
                <Unlock className="w-3.5 h-3.5" />
                <span>Отключить PIN</span>
              </button>
            </div>
          </div>
        ) : (
          <form onSubmit={handleSavePin} className="flex flex-wrap items-center gap-2">
            <input
              type="password"
              inputMode="numeric"
              maxLength={4}
              value={newPin}
              onChange={(e) => setNewPin(e.target.value.replace(/\D/g, ''))}
              placeholder="4-значный PIN"
              className="w-40 h-10 px-3 rounded-xl border border-[var(--line)] bg-[var(--bg)] text-sm font-mono-num"
            />
            <button
              type="submit"
              className="h-10 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
            >
              Установить PIN
            </button>
          </form>
        )}
      </section>

      {/* Members */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold flex items-center gap-2">
          <Users className="w-4 h-4 text-[var(--accent)]" />
          Участники и роли (активный профиль)
        </h2>
        <div className="divide-y divide-[var(--line)]">
          {state.members.map((m) => {
            const isCurrent = state.settings.currentMemberId === m.id;
            return (
              <button
                key={m.id}
                onClick={() => setCurrentMember(m.id)}
                className="w-full py-2.5 flex items-center justify-between text-sm text-left hover:bg-[var(--raised)] px-2 rounded-lg"
              >
                <span className="font-medium flex items-center gap-2">
                  <span>{m.name}</span>
                  {isCurrent && (
                    <span className="text-xs font-semibold text-[var(--accent)]">· Активен</span>
                  )}
                </span>
                <span className="text-xs text-[var(--muted)]">
                  {m.role === 'owner'
                    ? 'Владелец'
                    : m.role === 'admin'
                    ? 'Администратор'
                    : 'Участник'}
                </span>
              </button>
            );
          })}
        </div>
      </section>

      {/* Backup & CSV Import/Export */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-4">
        <h2 className="text-base font-bold">Локальные данные, резервные копии и CSV</h2>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
          <button
            onClick={handleDownloadBackup}
            className="h-11 px-4 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center justify-center gap-2"
          >
            <Download className="w-4 h-4" />
            <span>Скачать JSON-копию</span>
          </button>
          <button
            onClick={() => jsonInputRef.current?.click()}
            className="h-11 px-4 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center justify-center gap-2"
          >
            <Upload className="w-4 h-4" />
            <span>Восстановить из JSON</span>
          </button>
          <input
            ref={jsonInputRef}
            type="file"
            accept="application/json,.json"
            onChange={handleRestoreBackup}
            className="hidden"
          />

          <button
            onClick={handleExportCsv}
            className="h-11 px-4 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center justify-center gap-2"
          >
            <FileSpreadsheet className="w-4 h-4" />
            <span>Экспорт операций (CSV)</span>
          </button>
          <button
            onClick={() => csvInputRef.current?.click()}
            className="h-11 px-4 rounded-xl border border-[var(--line)] bg-[var(--bg)] hover:bg-[var(--raised)] text-xs font-semibold flex items-center justify-center gap-2"
          >
            <Upload className="w-4 h-4" />
            <span>Импорт операций (CSV)</span>
          </button>
          <input
            ref={csvInputRef}
            type="file"
            accept=".csv,text/csv"
            onChange={handleParseCsv}
            className="hidden"
          />
        </div>

        {/* CSV Import Preview */}
        {csvPreview.length > 0 && (
          <div className="p-4 rounded-xl bg-[var(--bg)] border border-[var(--line)] space-y-3">
            <div className="flex items-center justify-between">
              <div className="text-sm font-bold">
                Предпросмотр CSV ({csvPreview.length} строк)
              </div>
              <select
                value={csvTargetAccount}
                onChange={(e) => setCsvTargetAccount(e.target.value)}
                className="h-9 px-2.5 rounded-lg border border-[var(--line)] bg-[var(--surface)] text-xs"
              >
                {state.accounts.map((a) => (
                  <option key={a.id} value={a.id}>
                    Счёт: {a.name}
                  </option>
                ))}
              </select>
            </div>
            <div className="max-h-40 overflow-y-auto divide-y divide-[var(--line)] text-xs">
              {csvPreview.slice(0, 10).map((r, i) => (
                <div key={i} className="py-1.5 flex justify-between gap-2">
                  <span className="truncate">
                    {r.date} · {r.title} ({r.category})
                  </span>
                  <span className="font-mono-num font-semibold shrink-0">
                    {formatMoney(r.amountMinor)}
                  </span>
                </div>
              ))}
            </div>
            <div className="flex gap-2">
              <button
                onClick={() => {
                  importCsvTransactions(
                    csvPreview.map((r) => ({ ...r, accountId: csvTargetAccount }))
                  );
                  setCsvPreview([]);
                }}
                className="h-10 px-4 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-xs font-semibold"
              >
                Подтвердить импорт
              </button>
              <button
                onClick={() => setCsvPreview([])}
                className="h-10 px-4 rounded-xl border border-[var(--line)] text-xs"
              >
                Отмена
              </button>
            </div>
          </div>
        )}

        {/* Reset Demo Data */}
        <div className="pt-3 border-t border-[var(--line)] flex items-center justify-between gap-3">
          <div>
            <div className="text-sm font-semibold">Сброс данных</div>
            <div className="text-xs text-[var(--muted)]">
              Возвращает начальное демонстрационное состояние
            </div>
          </div>
          {confirmReset ? (
            <div className="flex items-center gap-2">
              <button
                onClick={() => {
                  resetAllDemoData();
                  setConfirmReset(false);
                }}
                className="h-10 px-3.5 rounded-xl bg-[var(--red)] text-white text-xs font-semibold"
              >
                Подтвердить
              </button>
              <button
                onClick={() => setConfirmReset(false)}
                className="h-10 px-3 rounded-xl border border-[var(--line)] text-xs"
              >
                Отмена
              </button>
            </div>
          ) : (
            <button
              onClick={() => setConfirmReset(true)}
              className="h-10 px-3.5 rounded-xl border border-[var(--line)] hover:bg-[var(--red-tint)] hover:text-[var(--red)] text-xs font-semibold flex items-center gap-1.5"
            >
              <RotateCcw className="w-4 h-4" />
              <span>Сбросить</span>
            </button>
          )}
        </div>
      </section>

      {/* Diagnostics & Legal Info */}
      <section className="rounded-2xl p-5 bg-[var(--surface)] border border-[var(--line)] space-y-3">
        <h2 className="text-base font-bold flex items-center gap-2">
          <Info className="w-4 h-4 text-[var(--accent)]" />
          О приложении и диагностика
        </h2>
        <div className="text-xs text-[var(--muted)] space-y-1 tabular-nums">
          <div>
            Хранилище: Local-first (v2.0) · Задач: {state.tasks.length} · Операций:{' '}
            {state.transactions.length} · Закрытых месяцев: {state.closedMonths.length}
          </div>
          <div>Телеметрия и внешние трекеры отключены · Все вычисления выполняются локально</div>
        </div>
        <div className="flex flex-wrap gap-2 pt-1">
          <button
            onClick={() => setLegalDoc('privacy')}
            className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-medium hover:bg-[var(--raised)]"
          >
            Политика приватности
          </button>
          <button
            onClick={() => setLegalDoc('terms')}
            className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-medium hover:bg-[var(--raised)]"
          >
            Условия использования
          </button>
          <button
            onClick={() => setLegalDoc('licenses')}
            className="h-9 px-3 rounded-lg border border-[var(--line)] text-xs font-medium hover:bg-[var(--raised)]"
          >
            Лицензии
          </button>
        </div>
      </section>

      {legalDoc && (
        <div
          className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-center justify-center p-4"
          onClick={() => setLegalDoc(null)}
        >
          <div
            role="dialog"
            aria-modal="true"
            onClick={(e) => e.stopPropagation()}
            className="w-full max-w-md rounded-2xl bg-[var(--surface)] border border-[var(--line)] p-5 space-y-3 shadow-2xl"
          >
            <div className="flex items-center justify-between">
              <h3 className="text-base font-bold">
                {legalDoc === 'privacy'
                  ? 'Политика приватности MeAxes'
                  : legalDoc === 'terms'
                  ? 'Условия использования MeAxes'
                  : 'Открытые лицензии'}
              </h3>
              <button
                onClick={() => setLegalDoc(null)}
                className="w-9 h-9 rounded-lg hover:bg-[var(--raised)] flex items-center justify-center"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <div className="text-xs text-[var(--muted)] leading-relaxed space-y-2">
              {legalDoc === 'privacy' && (
                <>
                  <p>
                    MeAxes работает по принципу local-first: задачи, финансовые счета, операции и
                    заметки хранятся исключительно в локальном хранилище вашего устройства.
                  </p>
                  <p>
                    Приложение не отправляет персональные данные на внешние серверы, не содержит
                    рекламной аналитики и исключает PIN-код из файлов экспорта.
                  </p>
                </>
              )}
              {legalDoc === 'terms' && (
                <>
                  <p>
                    Прогнозы остатков, графики кредитов и отчёты рассчитываются автоматически по
                    введённым пользователем данным и носят информационный характер.
                  </p>
                  <p>
                    Рекомендуется периодически сохранять резервную копию JSON перед переносом данных
                    на другое устройство.
                  </p>
                </>
              )}
              {legalDoc === 'licenses' && (
                <p>
                  MeAxes использует открытые библиотеки React, TypeScript, Tailwind CSS и иконки
                  Lucide (лицензия ISC / MIT).
                </p>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export const PinLockOverlay: React.FC = () => {
  const { isLocked, unlockWithPin } = useMeAxis();
  const [pin, setPin] = useState('');
  const [error, setError] = useState(false);

  if (!isLocked) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!unlockWithPin(pin)) {
      setError(true);
      setPin('');
    } else {
      setError(false);
      setPin('');
    }
  };

  return (
    <div className="fixed inset-0 z-50 bg-[var(--bg)] flex items-center justify-center p-4">
      <form
        onSubmit={handleSubmit}
        className="w-full max-w-xs rounded-2xl bg-[var(--surface)] border border-[var(--line)] p-6 space-y-4 text-center shadow-xl"
      >
        <div className="flex items-center justify-center gap-2">
          <img src="/meaxis-icon.png" alt="MeAxes" className="w-8 h-8 rounded-lg" />
          <span className="text-xl font-extrabold">MeAxes</span>
        </div>
        <div className="text-sm text-[var(--muted)]">Введите 4-значный PIN-код</div>
        <input
          type="password"
          inputMode="numeric"
          maxLength={4}
          autoFocus
          value={pin}
          onChange={(e) => {
            setPin(e.target.value.replace(/\D/g, ''));
            setError(false);
          }}
          className="w-full h-12 px-4 text-center text-2xl font-mono-num tracking-[0.4em] rounded-xl border border-[var(--line)] bg-[var(--bg)]"
        />
        {error && <div className="text-xs text-[var(--red)] font-medium">Неверный PIN-код</div>}
        <button
          type="submit"
          className="w-full h-11 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
        >
          Разблокировать
        </button>
      </form>
    </div>
  );
};

export const OnboardingModal: React.FC = () => {
  const { state, onboardingOpen, setOnboardingOpen, setEnabledModules, completeOnboarding } =
    useMeAxis();

  if (!onboardingOpen) return null;

  const modules = state.settings.enabledModules;
  const toggleModule = (key: keyof typeof modules) => {
    setEnabledModules({ ...modules, [key]: !modules[key] });
  };

  return (
    <div
      className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-center justify-center p-4"
      onClick={() => setOnboardingOpen(false)}
    >
      <div
        role="dialog"
        aria-modal="true"
        onClick={(e) => e.stopPropagation()}
        className="w-full max-w-md rounded-2xl bg-[var(--surface)] border border-[var(--line)] p-5 space-y-4 shadow-2xl"
      >
        <div className="flex items-center justify-between">
          <h2 className="text-lg font-bold">Настройка модулей MeAxes</h2>
          <button
            onClick={() => setOnboardingOpen(false)}
            className="w-9 h-9 rounded-lg hover:bg-[var(--raised)] flex items-center justify-center"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
        <p className="text-xs text-[var(--muted)]">
          Выберите разделы, которые будут отображаться в навигации и на экране «Сегодня».
        </p>
        <div className="space-y-2">
          {(
            [
              ['tasks', 'Задачи, проекты и шаблоны'],
              ['focus', 'Фокус-таймер и учёт времени'],
              ['finance', 'Счета, бюджеты, операции и конверты'],
              ['habits', 'Трекер привычек'],
            ] as const
          ).map(([key, label]) => (
            <button
              key={key}
              onClick={() => toggleModule(key)}
              className={`w-full p-3 rounded-xl border text-left flex items-center justify-between ${
                modules[key]
                  ? 'bg-[var(--tint)] border-[var(--accent)]'
                  : 'bg-[var(--bg)] border-[var(--line)]'
              }`}
            >
              <span className="text-sm font-medium">{label}</span>
              <span className="text-xs font-semibold text-[var(--accent)]">
                {modules[key] ? 'Включён' : 'Скрыт'}
              </span>
            </button>
          ))}
        </div>
        <button
          onClick={completeOnboarding}
          className="w-full h-11 rounded-xl bg-[var(--accent)] text-[var(--onaccent)] text-sm font-semibold"
        >
          Сохранить выбор
        </button>
      </div>
    </div>
  );
};
