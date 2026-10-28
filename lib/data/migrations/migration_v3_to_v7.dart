// Phase 1 migration scaffold - focus v3 -> meaxis v7.
//
// Focus tables are renamed to foc_* and gain sync-ready metadata.
//
Future<void> migrateFocusV3ToMeAxisV7(dynamic db) async {
  // TODO(phase1): implement transactional ALTER TABLE rename sequence.
  // - tasks            -> foc_tasks
  // - subtasks         -> foc_subtasks
  // - projects        -> foc_projects
  // - tags            -> foc_tags
  // - task_reminders   -> foc_task_reminders
  // - focus_sessions   -> foc_focus_sessions
  // - focus_goals      -> foc_focus_goals
  // - habits           -> foc_habits
  // - add sync columns (updated_at, deleted_at, device_id)
  // - normalize deadline fields to UTC-backed integers
}
