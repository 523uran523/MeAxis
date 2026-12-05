export type AppRoute =
  | 'today'
  | 'tasks'
  | 'finance'
  | 'analytics'
  | 'calendar'
  | 'focus'
  | 'goals'
  | 'habits'
  | 'projects'
  | 'lists'
  | 'templates'
  | 'trash'
  | 'transactions'
  | 'accounts'
  | 'budgets'
  | 'payments'
  | 'debts'
  | 'loans'
  | 'plan'
  | 'forecast'
  | 'envelopes'
  | 'categories'
  | 'reports'
  | 'requests'
  | 'search'
  | 'notifications'
  | 'settings';

export type TaskPriority = 'low' | 'medium' | 'high' | 'urgent';
export type TaskKind = 'task' | 'event';
export type RepeatType = 'none' | 'daily' | 'weekdays' | 'weekly' | 'monthly' | 'yearly';
export type TaskStatus = 'todo' | 'in_progress' | 'done';

export interface RepeatRule {
  type: RepeatType;
  interval?: number;
  weekdays?: number[];
}

export interface TaskAttachment {
  id: string;
  name: string;
  mimeType: string;
  sizeBytes: number;
  dataUrl?: string;
}

export interface Subtask {
  id: string;
  taskId: string;
  title: string;
  done: boolean;
}

export interface Task {
  id: string;
  title: string;
  description?: string;
  status: TaskStatus;
  kind: TaskKind;
  priority: TaskPriority;
  projectId: string | null; // null => Входящие
  tags: string[];
  deadlineDate: string | null; // YYYY-MM-DD (civil date, timezone-invariant)
  deadlineTime: string | null; // HH:MM
  allDay: boolean;
  repeat: RepeatRule | null;
  durationMinutes: number | null;
  budgetMinor: number; // 0 if none
  financialAccountId?: string | null;
  financialPaid: boolean;
  attachments?: TaskAttachment[];
  pinned: boolean;
  sortOrder: number;
  archived: boolean;
  deletedAt: string | null;
  spaceId: SpaceScope;
  createdAt: string;
}

export interface TaskTemplate {
  id: string;
  name: string;
  description: string;
  items: Array<{
    title: string;
    priority: TaskPriority;
    durationMinutes?: number | null;
    tags?: string[];
  }>;
}

export interface Project {
  id: string;
  name: string;
  color: string;
  pinned: boolean;
  archived: boolean;
  spaceId: SpaceScope;
}

export interface Habit {
  id: string;
  title: string;
  targetCount: number;
  unit: 'times' | 'minutes';
  period: 'day' | 'week';
  fixedWeekdays: number[]; // 1..7 (Mon..Sun)
  archived: boolean;
  completions: Record<string, number>; // YYYY-MM-DD -> count
  spaceId: SpaceScope;
}

export type AccountType = 'card' | 'cash' | 'savings' | 'credit';

export interface Account {
  id: string;
  name: string;
  type: AccountType;
  currency: string;
  balanceMinor: number;
  visibility: 'personal' | 'shared';
  isArchived: boolean;
  reconciledAt: string | null;
  spaceId: SpaceScope;
}

export type TransactionType = 'expense' | 'income' | 'transfer';

export interface TransactionSplit {
  id: string;
  category: string;
  amountMinor: number;
  note?: string;
}

export interface Transaction {
  id: string;
  type: TransactionType;
  title: string;
  category: string;
  amountMinor: number; // Always positive integer minor units (kopeks)
  accountId: string;
  toAccountId?: string | null;
  toAmountMinor?: number | null; // For cross-currency transfers
  exchangeRate?: number | null;
  date: string; // YYYY-MM-DD
  note?: string;
  tags: string[];
  receiptName?: string | null;
  receiptDataUrl?: string | null;
  refundOfTxId?: string | null;
  splits?: TransactionSplit[];
  linkedTaskId?: string | null;
  linkedRecurringId?: string | null;
  spaceId: SpaceScope;
  createdAt: string;
}

export interface CategoryItem {
  id: string;
  name: string;
  type: 'expense' | 'income';
  keywords: string[]; // Auto-classification rules
}

export interface Envelope {
  id: string;
  name: string;
  reservedMinor: number;
  targetMinor: number | null;
  note?: string;
}

export interface Budget {
  id: string;
  category: string;
  limitMinor: number;
  period: 'month';
}

export interface PlanItem {
  id: string;
  title: string;
  kind: 'income' | 'mandatory' | 'categoryLimit' | 'saving' | 'reserve';
  monthKey: string; // YYYY-MM
  plannedMinor: number;
  actualMinor: number | null;
  done: boolean;
}

export interface RecurringPayment {
  id: string;
  title: string;
  category: string;
  amountMinor: number;
  nextDate: string; // YYYY-MM-DD
  cadence: 'monthly' | 'yearly' | 'weekly';
  accountId: string;
  active: boolean;
  type: 'expense' | 'income';
}

export interface Debt {
  id: string;
  counterparty: string;
  direction: 'owed_by_me' | 'owed_to_me';
  amountMinor: number;
  paidMinor: number;
  dueDate: string | null;
  note?: string;
  closed: boolean;
}

export interface Loan {
  id: string;
  title: string;
  principalMinor: number;
  remainingMinor: number;
  annualRatePercent: number;
  termMonths: number;
  startDate: string; // YYYY-MM-DD
  scheduleType: 'annuity' | 'differentiated';
}

export interface GoalMilestone {
  id: string;
  title: string;
  done: boolean;
}

export interface UnifiedGoal {
  id: string;
  title: string;
  type: 'financial' | 'task' | 'mixed';
  targetAmountMinor: number | null;
  currentAmountMinor: number;
  projectId: string | null;
  deadline: string | null;
  milestones: GoalMilestone[];
  notes?: string;
  spaceId: SpaceScope;
}

export interface FocusSession {
  id: string;
  taskId: string | null;
  projectId: string | null;
  title: string;
  durationSeconds: number;
  mode: 'pomodoro' | 'free' | 'custom';
  completedAt: string; // ISO
  date: string; // YYYY-MM-DD
}

export interface ActiveFocusState {
  status: 'idle' | 'running' | 'paused';
  mode: 'pomodoro' | 'free' | 'custom';
  targetSeconds: number; // for pomodoro/custom
  accumulatedSeconds: number;
  startedAtMs: number | null;
  taskId: string | null;
  projectId: string | null;
  dndEnabled: boolean;
}

export interface ShoppingItem {
  id: string;
  title: string;
  done: boolean;
  quantity?: string;
}

export interface SpendingRequest {
  id: string;
  title: string;
  category: string;
  amountMinor: number;
  requestedByMemberId: string;
  accountId: string;
  status: 'pending' | 'approved' | 'rejected';
  createdAt: string;
}

export interface NotificationItem {
  id: string;
  title: string;
  subtitle: string;
  category: 'task' | 'payment' | 'budget' | 'goal' | 'system';
  route: AppRoute;
  entityId?: string;
  read: boolean;
  snoozedUntil?: string | null;
  createdAt: string;
}

export type DashboardBlockId =
  | 'balance'
  | 'quick'
  | 'attention'
  | 'tasks'
  | 'summary'
  | 'habits'
  | 'goals';

export interface DashboardBlockConfig {
  id: DashboardBlockId;
  label: string;
  enabled: boolean;
  density: 'compact' | 'expanded';
}

export type ThemeMode = 'system' | 'light' | 'dark' | 'brand';
export type DensityMode = 'compact' | 'balanced' | 'spacious';
export type SpaceScope = 'personal' | 'family' | 'work' | 'all';

export interface FamilyMember {
  id: string;
  name: string;
  role: 'owner' | 'admin' | 'member';
}

export interface ClosedMonthSnapshot {
  monthKey: string;
  closedAt: string;
  incomeMinor: number;
  expenseMinor: number;
  totalBalanceMinor: number;
}

export interface EnabledModules {
  tasks: boolean;
  focus: boolean;
  finance: boolean;
  habits: boolean;
}

export interface SettingsState {
  theme: ThemeMode;
  density: DensityMode;
  privacyHideAmounts: boolean;
  currency: string;
  language: 'ru' | 'en';
  activeSpace: SpaceScope;
  currentMemberId: string;
  dashboardBlocks: DashboardBlockConfig[];
  recentQuickPairs: Array<{ accountId: string; category: string; type: TransactionType }>;
  quietHoursEnabled: boolean;
  pinCode: string | null;
  biometricPromptEnabled: boolean;
  onboardingCompleted: boolean;
  enabledModules: EnabledModules;
}

export interface MeAxisStoreState {
  tasks: Task[];
  subtasks: Subtask[];
  templates: TaskTemplate[];
  projects: Project[];
  habits: Habit[];
  accounts: Account[];
  transactions: Transaction[];
  categories: CategoryItem[];
  envelopes: Envelope[];
  budgets: Budget[];
  planItems: PlanItem[];
  recurringPayments: RecurringPayment[];
  debts: Debt[];
  loans: Loan[];
  goals: UnifiedGoal[];
  focusSessions: FocusSession[];
  activeFocus: ActiveFocusState;
  shoppingItems: ShoppingItem[];
  spendingRequests: SpendingRequest[];
  notifications: NotificationItem[];
  members: FamilyMember[];
  closedMonths: ClosedMonthSnapshot[];
  settings: SettingsState;
}
