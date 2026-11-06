/// Logical sync table name -> physical SQLite table.
///
/// Logical names are what the sync server stores, so they stay stable even if
/// the local schema is renamed again.
const Map<String, String> financeSyncTables = <String, String>{
  'accounts': 'fin_accounts',
  'categories': 'fin_categories',
  'transactions': 'fin_transactions',
  'budgets': 'fin_budgets',
  'recurring_payments': 'fin_recurring_payments',
  'plan_items': 'fin_plan_items',
  'members': 'fin_members',
  'loans': 'fin_loans',
  'loan_payments': 'fin_loan_payments',
  'debts': 'fin_debts',
  'goals': 'fin_goals',
  // Cross-module links. Without them a financial task or a unified goal would
  // never reach the second device.
  'financial_tasks': 'financial_task',
  'unified_goals': 'unified_goal',
  'spending_requests': 'fin_spending_requests',
};

const Map<String, String> focusSyncTables = <String, String>{
  'projects': 'foc_projects',
  'tasks': 'foc_tasks',
  'subtasks': 'foc_subtasks',
  'tags': 'foc_tags',
  'task_tags': 'foc_task_tags',
  'task_reminders': 'foc_task_reminders',
  'sessions': 'foc_sessions',
  'focus_goals': 'foc_focus_goals',
  'habits': 'foc_habits',
  'habit_checkins': 'foc_habit_checkins',
  'lists': 'foc_lists',
  'list_items': 'foc_list_items',
  'task_members': 'foc_task_members',
};

/// Tables that keep tombstones instead of deleting rows outright.
///
/// Without a tombstone a delete would never reach the other devices: the row
/// simply disappears locally and the server keeps serving it back.
const Set<String> softDeleteSyncTables = <String>{
  'fin_members',
  'fin_loans',
  'fin_goals',
  'fin_spending_requests',
  'financial_task',
  'unified_goal',
  'foc_projects',
  'foc_subtasks',
  'foc_tags',
  'foc_task_tags',
  'foc_task_reminders',
  'foc_sessions',
  'foc_habits',
  'foc_habit_checkins',
  'foc_focus_goals',
  'foc_lists',
  'foc_list_items',
  'foc_task_members',
};

/// Tables whose primary key is not a single `id` column.
///
/// Composite-key rows are addressed by a synthetic `id` built from their key
/// columns so they can travel through the same `(table, id)` sync protocol.
const Map<String, List<String>> compositeSyncKeys = <String, List<String>>{
  'foc_task_tags': <String>['task_id', 'tag_id'],
  'foc_habit_checkins': <String>['habit_id', 'day'],
  'foc_focus_goals': <String>['period'],
  'foc_task_members': <String>['task_id', 'member_id'],
};
