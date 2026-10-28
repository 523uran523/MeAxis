// Phase 1 migration scaffold - finance v6 -> meaxis v7.
// The actual rename sequence will be explicit during Phase 1.

Future<void> migrateFinanceV6ToMeAxisV7(dynamic db) async {
  // TODO(phase1): implement transactional ALTER TABLE rename sequence.
  // Steps (outline):
  // - accounts       -> fin_accounts
  // - transactions   -> fin_transactions
  // - categories     -> fin_categories
  // - budgets        -> fin_budgets
  // - recurring      -> fin_recurring_payments
  // - plan_items     -> fin_plan_items
  // - members        -> fin_members
  // - loans          -> fin_loans
  // - loan_payments  -> fin_loan_payments
  // - debts          -> fin_debts
  // - goals          -> fin_goals
  // - category_rules -> fin_category_rules
  // - add sync columns (updated_at, deleted_at, device_id) where missing
  // - create shared integration tables
  //
  // This function intentionally keeps signatures minimal and testable placeholder.
}
