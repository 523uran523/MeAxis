import React from 'react';
import { AppShell } from './components/AppShell';
import { CreateSheetModal } from './components/CreateSheetModal';
import { QuickEntryModal } from './components/QuickEntryModal';
import { TaskFormModal } from './components/TaskFormModal';
import { MeAxisProvider, useMeAxis } from './state/MeAxisContext';
import { AnalyticsView } from './views/AnalyticsView';
import { CalendarView } from './views/CalendarView';
import {
  AccountsView,
  BudgetsView,
  CategoriesView,
  DebtsAndLoansView,
  EnvelopesView,
  ForecastView,
  MonthlyPlanView,
  RecurringPaymentsView,
  ReportsAndClosingView,
  RequestsView,
  TransactionsView,
} from './views/FinanceSubViews';
import { FinanceView } from './views/FinanceView';
import { FocusView } from './views/FocusView';
import { GoalsView } from './views/GoalsView';
import { HabitsView } from './views/HabitsView';
import {
  NotificationsView,
  OnboardingModal,
  PinLockOverlay,
  SearchView,
  SettingsView,
} from './views/SystemViews';
import { ProjectsView, ShoppingListView, TemplatesView, TrashView } from './views/TasksSubViews';
import { TasksView } from './views/TasksView';
import { TodayView } from './views/TodayView';

const MeAxisRouter: React.FC = () => {
  const { route } = useMeAxis();

  switch (route) {
    case 'today':
      return <TodayView />;
    case 'tasks':
      return <TasksView />;
    case 'projects':
      return <ProjectsView />;
    case 'lists':
      return <ShoppingListView />;
    case 'templates':
      return <TemplatesView />;
    case 'trash':
      return <TrashView />;
    case 'habits':
      return <HabitsView />;
    case 'calendar':
      return <CalendarView />;
    case 'focus':
      return <FocusView />;
    case 'goals':
      return <GoalsView />;
    case 'finance':
      return <FinanceView />;
    case 'transactions':
      return <TransactionsView />;
    case 'accounts':
      return <AccountsView />;
    case 'budgets':
      return <BudgetsView />;
    case 'payments':
      return <RecurringPaymentsView />;
    case 'debts':
      return <DebtsAndLoansView mode="debts" />;
    case 'loans':
      return <DebtsAndLoansView mode="loans" />;
    case 'plan':
      return <MonthlyPlanView />;
    case 'forecast':
      return <ForecastView />;
    case 'envelopes':
      return <EnvelopesView />;
    case 'categories':
      return <CategoriesView />;
    case 'reports':
      return <ReportsAndClosingView />;
    case 'requests':
      return <RequestsView />;
    case 'analytics':
      return <AnalyticsView />;
    case 'search':
      return <SearchView />;
    case 'notifications':
      return <NotificationsView />;
    case 'settings':
      return <SettingsView />;
    default:
      return <TodayView />;
  }
};

export default function App() {
  return (
    <MeAxisProvider>
      <AppShell>
        <MeAxisRouter />
      </AppShell>
      <CreateSheetModal />
      <QuickEntryModal />
      <TaskFormModal />
      <OnboardingModal />
      <PinLockOverlay />
    </MeAxisProvider>
  );
}
